#!/usr/bin/env ruby
# frozen_string_literal: true

# Returns deterministic, machine-readable task-profile routes.
#
# Exit statuses: 0 valid route or completed comparison, 1 invalid library
# content, 2 invalid invocation.

require "date"
require "json"
require "open3"

require_relative "lib/standards"
require_relative "lib/standards/catalog_validator"
require_relative "lib/standards/rule_parser"

# A governed library's documents by ID. The block given to .new returns the text
# at a root-relative path, so a working tree and a git commit load the same way.
class RouteLibrary
  class Invalid < StandardError; end

  attr_reader :records

  def initialize(&read)
    findings = Standards::Findings.new
    catalog = Standards::YamlSource.load_mapping(read.call("catalog.yaml"), "catalog.yaml", findings, permitted_classes: [Date])
    entries = Standards::CatalogValidator::GOVERNED_KEYS.flat_map do |section|
      Standards::YamlSource.mapping_rows(catalog[section], "catalog.yaml: #{section}", findings)
    end
    @records = entries.sort_by { |entry| entry["id"].to_s }.to_h do |entry|
      path = entry["path"].to_s
      document = Standards::Document.new(path, read.call(path), findings, permitted_classes: [Date, Time])
      findings.add("#{path}: missing YAML front matter") unless document.metadata?
      [entry["id"], { "path" => path, "document" => document, "metadata" => document.metadata }]
    end
    raise Invalid, findings.to_a.join("; ") unless findings.empty?
  end

  def profiles
    records.values.select { |record| record.dig("metadata", "type") == "profile" }
  end

  # IDs of every document +id+ routes to, dependencies first, +id+ last.
  def ordered_ids(id, visited = {})
    return [] if visited[id]

    visited[id] = true
    record = records.fetch(id) { raise Invalid, "unknown dependency #{id}" }
    Array(record.dig("metadata", "depends_on")).sort.flat_map { |dependency| ordered_ids(dependency, visited) } << id
  end

  def rules(id)
    record = records.fetch(id)
    record["rules"] ||= Standards::RuleParser.rules(record.fetch("document").content)
  end

  def conditional_routes(id)
    Standards::RuleParser.conditional_routes(records.fetch(id).fetch("document").section("Conditional standards"))
  end

  # Path, type, and status behind a document or rule ID. A rule reports the
  # document that defines it.
  def describe(reference)
    document_id = records.key?(reference) ? reference : rule_owners.fetch(reference) { raise Invalid, "unknown governed reference #{reference}" }
    record = records.fetch(document_id)
    {
      "id" => reference,
      "type" => document_id == reference ? record.dig("metadata", "type") : "rule",
      "documentId" => document_id,
      "path" => record.fetch("path"),
      "status" => record.dig("metadata", "status")
    }
  end

  private

  def rule_owners
    @rule_owners ||= records.keys.flat_map { |id| rules(id).map { |rule| [rule.id, id] } }.to_h
  end
end

# Compares the routes of two libraries, profile by profile.
module RouteDiff
  def self.profiles(base, head)
    ids = (base.profiles + head.profiles).map { |record| record.dig("metadata", "id") }.uniq.sort
    ids.map { |id| profile(id, base, head) }
  end

  def self.profile(id, base, head)
    before_rules = routed_rules(base, id)
    after_rules = routed_rules(head, id)
    shared = after_rules.keys & before_rules.keys
    result = {
      "id" => id,
      "rulesAdded" => (after_rules.keys - before_rules.keys).map { |rule_id| summary(after_rules[rule_id]) },
      "rulesRemoved" => (before_rules.keys - after_rules.keys).map { |rule_id| summary(before_rules[rule_id]) },
      "rulesRelevelled" => shared.filter_map do |rule_id|
        before, after = [before_rules, after_rules].map { |rules| rules[rule_id].level }
        { "id" => rule_id, "before" => before, "after" => after } unless before == after
      end,
      "verificationChanged" => shared.filter_map do |rule_id|
        before, after = [before_rules, after_rules].map { |rules| rules[rule_id].verification }
        { "ruleId" => rule_id, "before" => before, "after" => after } unless before == after
      end
    }.merge(conditional(conditional_routes(base, id), conditional_routes(head, id)))
    { "id" => id, "change" => change(id, base, head, result) }.merge(result)
  end

  def self.change(id, base, head, result)
    return "added" unless base.records.key?(id)
    return "removed" unless head.records.key?(id)

    result.any? { |key, value| key != "id" && !value.empty? } ? "changed" : "unchanged"
  end

  # A route whose condition survives is a change; any other is an addition or a
  # removal.
  def self.conditional(before, after)
    added = after - before
    changed = []
    removed = (before - after).reject do |route|
      index = added.index { |candidate| candidate["condition"] == route["condition"] }
      next false if index.nil?

      changed << { "condition" => route["condition"], "before" => route.except("condition"), "after" => added.delete_at(index).except("condition") }
    end
    { "conditionalRoutesAdded" => added, "conditionalRoutesRemoved" => removed, "conditionalRoutesChanged" => changed }
  end

  def self.routed_rules(library, id)
    return {} unless library.records.key?(id)

    library.ordered_ids(id).flat_map { |document_id| library.rules(document_id) }.to_h { |rule| [rule.id, rule] }
  end

  def self.conditional_routes(library, id)
    return [] unless library.records.key?(id)

    library.conditional_routes(id).map do |route|
      { "condition" => route.condition, "resolution" => route.resolution, "ids" => route.ids }
    end
  end

  def self.summary(rule)
    { "id" => rule.id, "title" => rule.title, "level" => rule.level }
  end
end

# Reads a path as it was at +commit+ from git objects, so the checkout and the
# index are untouched.
git = lambda do |root, *arguments|
  stdout, stderr, status = Open3.capture3("git", "-C", root, *arguments)
  [stdout.force_encoding(Encoding::UTF_8), stderr.strip, status.success?]
rescue SystemCallError => e
  ["", e.message, false]
end

options = Standards::CLI.parse(
  ARGV,
  banner: "Usage: ruby scripts/route_profile.rb (--list | --profile PROFILE-ID | --route-diff BASE) --format json",
  description: "Lists profiles, resolves one profile and its dependency-ordered documents, or compares every route with a git ref."
) do |parser, parsed|
  parser.on("--list", "List available task profiles") { parsed[:list] = true }
  parser.on("--profile PROFILE-ID", "Resolve one task profile") { |value| parsed[:profile] = value }
  parser.on("--route-diff BASE", "Report route changes since a git ref") { |value| parsed[:route_diff] = value }
  parser.on("--format FORMAT", "Output format; only json is supported") { |value| parsed[:format] = value }
end

unless options[:format] == "json"
  warn "route_profile.rb: --format json is required"
  exit Standards::EXIT_USAGE
end

list_mode = options[:list] == true
profile_mode = !options[:profile].to_s.empty?
diff_mode = !options[:route_diff].to_s.empty?
unless [list_mode, profile_mode, diff_mode].one?
  warn "route_profile.rb: specify exactly one of --list, --profile PROFILE-ID, or --route-diff BASE"
  exit Standards::EXIT_USAGE
end

root = ENV["STANDARDS_ROOT"].to_s.empty? ? File.expand_path("..", __dir__) : File.expand_path(ENV.fetch("STANDARDS_ROOT"))
validator = Standards::CatalogValidator.new(root).run
unless validator.valid?
  puts JSON.pretty_generate(
    "schemaVersion" => 1,
    "routeStatus" => "invalid-library",
    "selectedProfile" => nil,
    "documents" => [],
    "ruleIdsAndTitles" => [],
    "verificationRequirements" => [],
    "missingEvidence" => [],
    "warnings" => validator.findings.to_a,
    "unresolvedReferences" => validator.findings.to_a.grep(/unknown (?:dependency|governed reference)/)
  )
  exit Standards::EXIT_INVALID
end

library = RouteLibrary.new { |path| File.read(File.join(root, path)) }
records = library.records

if diff_mode
  base = options[:route_diff]
  commit, _stderr, resolved = git.call(root, "rev-parse", "--verify", "--quiet", "--end-of-options", "#{base}^{commit}")
  unless resolved
    warn "route_profile.rb: cannot resolve git ref #{base.inspect}"
    exit Standards::EXIT_USAGE
  end
  commit = commit.strip

  begin
    base_library = RouteLibrary.new do |path|
      content, stderr, found = git.call(root, "show", "#{commit}:./#{path}")
      raise RouteLibrary::Invalid, stderr unless found

      content
    end
    differences = RouteDiff.profiles(base_library, library)
  rescue RouteLibrary::Invalid => e
    warn "route_profile.rb: invalid library at #{base}: #{e.message}"
    exit Standards::EXIT_INVALID
  end

  puts JSON.pretty_generate(
    "schemaVersion" => 1,
    "routeStatus" => "valid",
    "base" => { "ref" => base, "commit" => commit },
    "profiles" => differences
  )
  exit Standards::EXIT_SUCCESS
end

date_value = lambda { |value| value.respond_to?(:iso8601) ? value.iso8601 : value }
profile_metadata = lambda do |record|
  metadata = record.fetch("metadata")
  {
    "id" => metadata["id"],
    "title" => metadata["title"],
    "description" => metadata["description"],
    "path" => record.fetch("path"),
    "status" => metadata["status"],
    "governanceStatus" => metadata["governance_status"],
    "lastReviewed" => date_value.call(metadata["last_reviewed"]),
    "reviewBy" => date_value.call(metadata["review_by"]),
    "staleAfter" => date_value.call(metadata["stale_after"]),
    "dependsOn" => Array(metadata["depends_on"]).sort,
    "completionEvidence" => Standards::RuleParser.bullets(record.fetch("document").section("Completion evidence").to_s)
  }
end

if options[:list]
  puts JSON.pretty_generate(
    "schemaVersion" => 1,
    "routeStatus" => "valid",
    "selectedProfile" => nil,
    "profiles" => library.profiles.map { |record| profile_metadata.call(record) },
    "documents" => [],
    "ruleIdsAndTitles" => [],
    "verificationRequirements" => [],
    "missingEvidence" => [],
    "warnings" => [],
    "unresolvedReferences" => []
  )
  exit Standards::EXIT_SUCCESS
end

selected = records[options[:profile]]
unless selected&.dig("metadata", "type") == "profile"
  warn "route_profile.rb: unknown profile #{options[:profile].inspect}"
  exit Standards::EXIT_USAGE
end

warnings = []
rules = []
verification = []
missing_evidence = []
documents = library.ordered_ids(options[:profile]).map do |id|
  record = records.fetch(id)
  metadata = record.fetch("metadata")
  review_by = metadata["review_by"]
  warnings << "#{id} is draft and requires qualified review before stability" if metadata["status"] == "draft"
  warnings << "#{id} review date passed on #{date_value.call(review_by)}" if review_by && Date.today > Date.parse(review_by.to_s)

  document_rules = library.rules(id).map do |parsed|
    rules << { "id" => parsed.id, "title" => parsed.title }
    parsed.verification.each do |requirement|
      item = { "ruleId" => parsed.id, "requirement" => requirement, "status" => "unverified" }
      verification << item
      missing_evidence << item
    end
    {
      "id" => parsed.id,
      "title" => parsed.title,
      "level" => parsed.level,
      "verificationRequirements" => parsed.verification,
      "exceptions" => parsed.exceptions
    }
  end

  {
    "id" => id,
    "title" => metadata["title"],
    "path" => record.fetch("path"),
    "type" => metadata["type"],
    "status" => metadata["status"],
    "governanceStatus" => metadata["governance_status"],
    "lastReviewed" => date_value.call(metadata["last_reviewed"]),
    "reviewBy" => date_value.call(review_by),
    "staleAfter" => date_value.call(metadata["stale_after"]),
    "dependsOn" => Array(metadata["depends_on"]).sort,
    "verificationEvents" => metadata["verified"],
    "rules" => document_rules
  }
end

# Conditional documents stay out of "documents": whether a condition holds is the
# caller's judgement, so each one is offered with its condition instead.
conditional_routes = library.conditional_routes(options[:profile]).map do |route|
  {
    "condition" => route.condition,
    "resolution" => route.resolution,
    "gap" => route.gap?,
    "standards" => route.ids.map { |reference| library.describe(reference) }
  }
end

puts JSON.pretty_generate(
  "schemaVersion" => 1,
  "routeStatus" => "valid",
  "selectedProfile" => profile_metadata.call(selected),
  "documents" => documents,
  "conditionalRoutes" => conditional_routes,
  "ruleIdsAndTitles" => rules,
  "verificationRequirements" => verification,
  "missingEvidence" => missing_evidence,
  "warnings" => warnings.uniq,
  "unresolvedReferences" => []
)
exit Standards::EXIT_SUCCESS
