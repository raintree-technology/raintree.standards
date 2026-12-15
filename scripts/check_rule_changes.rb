#!/usr/bin/env ruby
# frozen_string_literal: true

# Compares governed rules, lifecycle states, and verification events with a git
# base. Flags what a single snapshot cannot show.
#
# Exit statuses: 0 nothing unexplained, 1 a change needs attention, 2 usage error.

require_relative "lib/standards"
require_relative "lib/standards/rule_changes"

options = Standards::CLI.parse(
  ARGV,
  banner: "Usage: ruby scripts/check_rule_changes.rb --base REF",
  description: "Flags removed, weakened, retitled, and reused IDs, lifecycle jumps, and new verified events."
) do |parser, parsed|
  parser.on("--base REF", "Git commit or branch to compare the working tree with") { |ref| parsed[:base] = ref }
end

if options[:base].to_s.empty?
  warn "--base REF is required"
  exit Standards::EXIT_USAGE
end

root = ENV["RULE_CHANGES_ROOT"].to_s.empty? ? File.expand_path("..", __dir__) : File.expand_path(ENV.fetch("RULE_CHANGES_ROOT"))

begin
  changes = Standards::RuleChanges.new(root, base: options.fetch(:base)).run
rescue Standards::RuleChanges::UnknownBase
  warn "--base #{options.fetch(:base)} is not a commit in this repository"
  exit Standards::EXIT_USAGE
rescue Standards::RuleChanges::GitError => e
  warn e.message
  exit Standards::EXIT_INVALID
end

changes.explained.each { |message| Standards::CLI.warning("review: #{message}") }

if changes.valid?
  puts "Rule changes since #{changes.base_commit[0, 12]}: #{changes.explained.length} need human review, 0 unexplained"
  exit Standards::EXIT_SUCCESS
end

changes.findings.report
changes.blockers.report
changes.unexplained.report
unless changes.unexplained.empty?
  warn "Add or edit an entry under \"## Unreleased\" in CHANGELOG.md that names each ID or path after \"needs:\" in full."
end
exit Standards::EXIT_INVALID
