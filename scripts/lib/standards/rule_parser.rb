# frozen_string_literal: true

require_relative "markdown"

module Standards
  # Parses the two governed Markdown structures that carry requirements: rule
  # blocks in foundations and standards, and conditional routes in profiles.
  #
  # Parsing never reports findings. A missing label is absent from Rule#labels
  # and a missing value is nil or empty, so a validator can phrase its own
  # messages and a router can work from a document that was already validated.
  module RuleParser
    LABELS = ["Level", "Applies when", "Why", "Verify", "Exceptions"].freeze
    RULE_HEADING_PATTERN = /^### ((?:[A-Z][A-Z0-9]*-)+\d{3})\s+—\s+(.+?)[ \t]*$/
    # A backticked document or rule ID.
    REFERENCE_PATTERN = /`([A-Z][A-Z0-9]+(?:-[A-Z0-9]+)+)`/
    ARROW = "→"

    # +block+ is the raw text between the rule heading and the next rule or
    # level-two heading. +labels+ lists the LABELS present in it.
    Rule = Struct.new(:id, :title, :level, :labels, :verification, :exceptions, :block, keyword_init: true)

    # +resolution+ is everything after the arrow, verbatim apart from wrapping.
    # It can qualify the IDs ("activate X when ..."), so callers must surface it
    # with +ids+. It is nil when a bullet has no arrow.
    ConditionalRoute = Struct.new(:condition, :resolution, :ids, keyword_init: true) do
      # True when the library names no governed document for the condition.
      def gap?
        ids.empty?
      end
    end

    # Every governed rule in +content+, in document order. Headings inside
    # fenced code or HTML comments are not rules, because they do not render
    # as headings. A rule ends at the next rule or the next section.
    def self.rules(content)
      structure = Markdown.mask_hidden(content)
      headings = structure.to_enum(:scan, RULE_HEADING_PATTERN).map { Regexp.last_match }
      headings.each_with_index.map do |heading, index|
        start = heading.end(0)
        finish = [headings[index + 1]&.begin(0), structure.index(/^## /, start), content.length].compact.min
        block = content[start...finish]
        Rule.new(
          id: heading[1],
          title: heading[2],
          level: block[/\*\*Level:\*\*\s*([^\n]+)/, 1]&.strip,
          labels: LABELS.select { |label| block.include?("**#{label}:**") },
          verification: verification_items(block),
          exceptions: squish(block[/\*\*Exceptions:\*\*\s*(.*?)(?=\n###\s|\z)/m, 1]),
          block: block
        )
      end
    end

    # Routes from the body of a `## Conditional standards` section.
    #
    # One bullet can hold several routes separated by semicolons. A semicolon
    # starts a new route only when the clause after it has its own arrow;
    # otherwise the clause qualifies the route before it. Nothing is dropped: a
    # bullet without an arrow or an ID still yields a route.
    def self.conditional_routes(section)
      bullets(section.to_s).flat_map do |bullet|
        clauses = bullet.split(/;\s+/).each_with_object([]) do |clause, merged|
          if merged.empty? || (clause.include?(ARROW) && merged.last.include?(ARROW))
            merged << clause
          else
            merged.last << "; " << clause
          end
        end
        clauses.map { |clause| conditional_route(clause) }
      end
    end

    # Top-level list items, with wrapped lines joined.
    def self.bullets(text)
      text.scan(/^[-*]\s+(.+?)(?=\n[-*]\s|\z)/m).flatten.map { |item| squish(item) }
    end

    def self.squish(text)
      text.to_s.gsub(/\s+/, " ").strip
    end

    def self.verification_items(block)
      text = block[/\*\*Verify:\*\*\s*(.*?)(?=\n\*\*Exceptions:\*\*|\z)/m, 1].to_s.strip
      items = bullets(text)
      items = [squish(text)] if items.empty? && !text.empty?
      items
    end
    private_class_method :verification_items

    def self.conditional_route(clause)
      condition, resolution = clause.split(ARROW, 2).map(&:strip)
      ConditionalRoute.new(
        condition: condition,
        resolution: resolution,
        ids: (resolution || condition).scan(REFERENCE_PATTERN).flatten.uniq
      )
    end
    private_class_method :conditional_route
  end
end
