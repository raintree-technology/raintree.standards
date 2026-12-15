# frozen_string_literal: true

require "open3"
require "set"
require "time"

require_relative "catalog_validator"
require_relative "document"
require_relative "findings"
require_relative "input_limits"
require_relative "markdown"
require_relative "paths"

module Standards
  # Compares the working tree with a git base and flags changes that a single
  # snapshot cannot show: an ID that disappeared or changed meaning, a weaker
  # level, an unusual lifecycle move, and a new verification claim.
  #
  # Three outcomes:
  # - blockers: never allowed (reuse of a retired rule ID)
  # - unexplained: needs a new CHANGELOG entry naming the ID
  # - explained: has that entry, and is still reported for a person to review
  #
  # The check reads text. It cannot prove that a named reviewer wrote a
  # `verified` event, that a changelog entry is accurate, or that reworded rule
  # text under an unchanged title and level still means the same thing.
  class RuleChanges
    class GitError < StandardError; end
    class UnknownBase < GitError; end

    RULE_HEADING = /^### ((?:[A-Z][A-Z0-9]*-)+\d{3})\s+—\s+(.+?)\s*$/
    ID_TOKEN = /(?<![A-Za-z0-9-])[A-Z][A-Z0-9]*(?:-[A-Z0-9]+)+(?![A-Za-z0-9-])/

    # Every other level change is weaker, reverses direction, or depends on
    # judgment, so it needs an explanation.
    STRONGER_LEVELS = {
      "optional" => %w[recommended contextual required],
      "recommended" => %w[required],
      "contextual" => %w[required],
      "avoid" => %w[prohibited]
    }.freeze

    # Forward, one step at a time.
    STATUS_TRANSITIONS = {
      "draft" => %w[active],
      "active" => %w[deprecated],
      "deprecated" => %w[retired]
    }.freeze

    Rule = Struct.new(:id, :title, :level, :path, keyword_init: true)

    # The rules, governed documents, and verification events in one tree.
    class Snapshot
      attr_reader :rules, :documents, :verified, :changelog_entries

      def initialize(files)
        @rules = {}
        @documents = {}
        @verified = Hash.new { |hash, key| hash[key] = [] }
        files.each { |path, content| read(path, content) }
        @changelog_entries = self.class.unreleased_entries(files["CHANGELOG.md"].to_s)
      end

      def self.unreleased_entries(content)
        section = Markdown.mask_hidden(content)[/^## Unreleased\s*$\n(.*?)(?=^## |\z)/m, 1].to_s
        section.split(/^(?=[-*] )/).map { |entry| entry.gsub(/\s+/, " ").strip }.reject(&:empty?)
      end

      private

      def read(path, content)
        # Malformed front matter is validate_catalog.rb's finding. Here it means
        # the document has no ID, which is reported as a removal.
        metadata = Document.new(path, content, Findings.new).metadata || {}
        governed = !metadata["id"].to_s.empty? && CatalogValidator::DOCUMENT_TYPES.include?(metadata["type"])
        name = governed ? metadata["id"].to_s : path
        events = metadata["verified"].is_a?(Hash) ? [metadata["verified"]] : Array(metadata["verified"])
        @verified[name].concat(events.map { |event| canonical(event) }) unless events.empty?
        return unless governed

        @documents[name] = { path: path, status: metadata["governance_status"].to_s }
        read_rules(path, Markdown.mask_hidden(content))
      end

      def read_rules(path, body)
        headings = body.to_enum(:scan, RULE_HEADING).map { Regexp.last_match }
        headings.each_with_index do |heading, index|
          block = body[heading.end(0)...(headings[index + 1]&.begin(0) || body.length)]
          level = block[/\*\*Level:\*\*\s*([^\n]+)/, 1].to_s.strip
          @rules[heading[1]] = Rule.new(id: heading[1], title: heading[2], level: level, path: path)
        end
      end

      def canonical(event)
        return event.to_s unless event.is_a?(Hash)

        event.map { |key, value| "#{key}: #{value.is_a?(Time) ? value.utc.iso8601 : value}" }.sort.join(", ")
      end
    end

    attr_reader :findings, :blockers, :unexplained, :explained, :base_commit

    def initialize(root, base:)
      @root = File.expand_path(root)
      @base = base
      @findings = Findings.new
      @blockers = Findings.new
      @unexplained = Findings.new
      @explained = Findings.new
    end

    def valid?
      [@findings, @blockers, @unexplained].all?(&:empty?)
    end

    def run
      return self unless InputLimits.validate(@root, @findings)

      # The merge base rather than the base tip, so work that landed on the base
      # after this branch started is not reported as this branch's removal.
      tip = git("rev-parse", "--verify", "--quiet", "--end-of-options", "#{@base}^{commit}", error: UnknownBase).strip
      @base_commit = git("merge-base", tip, "HEAD").strip
      @before = Snapshot.new(base_files)
      @after = Snapshot.new(working_files)
      @named = named_in_new_entries

      check_rules
      check_documents
      check_verified
      self
    end

    private

    def check_rules
      @before.rules.each do |id, old|
        new = @after.rules[id]
        if new.nil?
          flag(id, "#{old.path}: rule #{id} was removed")
          next
        end
        if new.level != old.level && !STRONGER_LEVELS.fetch(old.level, []).include?(new.level)
          flag(id, "#{new.path}: rule #{id} level was lowered or redirected from #{old.level} to #{new.level}")
        end
        next if same_title?(old.title, new.title)

        flag(id, "#{new.path}: rule #{id} was retitled from #{old.title.inspect} to #{new.title.inspect}; an ID must keep its meaning")
      end

      (@after.rules.keys - @before.rules.keys).each do |id|
        titles = history[:rules][id]
        next if titles.nil?

        new = @after.rules.fetch(id)
        if titles.any? { |title| same_title?(title, new.title) }
          flag(id, "#{new.path}: rule #{id} was restored after an earlier removal")
        else
          @blockers.add("#{new.path}: rule #{id} reuses a retired ID (last used for #{titles.first.inspect}); choose a new ID")
        end
      end
    end

    def check_documents
      @before.documents.each do |id, old|
        new = @after.documents[id]
        if new.nil?
          flag(id, "#{old[:path]}: governed document #{id} was removed")
        elsif new[:status] != old[:status] && !STATUS_TRANSITIONS.fetch(old[:status], []).include?(new[:status])
          flag(id, "#{new[:path]}: #{id} governance_status moved from #{old[:status]} to #{new[:status]}, which is not the next lifecycle step")
        end
      end

      (@after.documents.keys - @before.documents.keys).each do |id|
        next unless history[:documents].include?(id)

        flag(id, "#{@after.documents.fetch(id)[:path]}: document ID #{id} was used before and removed")
      end
    end

    def check_verified
      @after.verified.each do |name, events|
        (events - @before.verified.fetch(name, [])).each do |event|
          flag(name, "#{name}: new or changed verified event (#{event}); this check cannot confirm who recorded it, so a person must")
        end
      end
    end

    # A changelog entry explains a change. It never hides it.
    def flag(name, message)
      @named.include?(name) ? @explained.add(message) : @unexplained.add("#{message} [needs: #{name}]")
    end

    # Only entries this change adds or edits count. An entry already on the base
    # explained an earlier change, not this one.
    def named_in_new_entries
      (@after.changelog_entries - @before.changelog_entries).flat_map do |entry|
        entry.scan(ID_TOKEN) + entry.scan(/`([^`]+)`/).flatten
      end.to_set
    end

    def same_title?(left, right)
      left.downcase.gsub(/[^\p{L}\p{N}]+/, " ").strip == right.downcase.gsub(/[^\p{L}\p{N}]+/, " ").strip
    end

    # -- trees ---------------------------------------------------------------

    def compared?(path)
      path.end_with?(".md") &&
        !path.start_with?(*CatalogValidator::UNGOVERNED_PREFIXES) &&
        path.split("/").none? { |part| part.start_with?(".") }
    end

    def working_files
      Paths.glob(@root, "**/*.md").select { |path| compared?(path) }
           .to_h { |path| [path, File.read(File.join(@root, path), encoding: "UTF-8").scrub] }
    end

    def base_files
      git("ls-tree", "-r", "-z", @base_commit).split("\0").each_with_object({}) do |row, files|
        details, path = row.split("\t", 2)
        mode, type, object = details.split(" ")
        next unless type == "blob" && mode.start_with?("100") && compared?(path)

        files[path] = git("cat-file", "blob", object)
      end
    end

    # Every rule title and document ID that ever appeared on the base's history,
    # newest first. Only needed when an ID is new to this change.
    def history
      @history ||= begin
        if git("rev-parse", "--is-shallow-repository").strip == "true"
          raise GitError, "history is shallow, so reused IDs cannot be detected; fetch the full history"
        end

        excluded = CatalogValidator::UNGOVERNED_PREFIXES.map { |prefix| ":(exclude)#{prefix}" }
        log = git("log", "--format=", "--patch", "--no-ext-diff", "--no-textconv", "--no-color", "--no-renames",
                  "--unified=0", @base_commit, "--", "*.md", *excluded)
        result = { rules: Hash.new { |hash, key| hash[key] = [] }, documents: Set.new }
        log.each_line do |line|
          next unless line.start_with?("+")

          text = line[1..]
          if (match = text.match(RULE_HEADING))
            result[:rules][match[1]] |= [match[2]]
          elsif (match = text.match(/\Aid:\s*["']?([A-Z][A-Z0-9-]+)["']?\s*\z/))
            result[:documents] << match[1]
          end
        end
        result[:rules].default = nil
        result[:rules].default_proc = nil
        result
      end
    end

    def git(*arguments, error: GitError)
      output, message, status = Open3.capture3("git", "-C", @root, *arguments, binmode: true)
      unless status.success?
        detail = message.lines.first.to_s.strip
        raise error, "git #{arguments.first} failed#{": #{detail}" unless detail.empty?}"
      end

      output.force_encoding(Encoding::UTF_8).scrub
    rescue Errno::ENOENT
      raise GitError, "git is not installed"
    end
  end
end
