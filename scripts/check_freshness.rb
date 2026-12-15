#!/usr/bin/env ruby
# frozen_string_literal: true

# Reports review deadlines for source-register entries, integration source sets,
# and documents. Ordinary validation only warns about them.
#
# Exit statuses: 0 nothing expired, 1 something expired or a date could not be
# trusted, 2 usage error.

require_relative "lib/standards"
require_relative "lib/standards/catalog_validator"
require_relative "lib/standards/integration_validator"

options = Standards::CLI.parse(
  ARGV,
  banner: "Usage: ruby scripts/check_freshness.rb [options]",
  description: "Lists expired reviews and reviews due within #{Standards::ReviewDates::DUE_SOON_DAYS} days."
) do |parser, parsed|
  parser.on("--today DATE", /\A\d{4}-\d{2}-\d{2}\z/, "Report as of this YYYY-MM-DD date instead of today") do |value|
    parsed[:today] = Date.iso8601(value)
  rescue Date::Error
    raise OptionParser::InvalidArgument, value
  end
end

today = options.fetch(:today, Date.today)
root = ENV["FRESHNESS_ROOT"].to_s.empty? ? File.expand_path("..", __dir__) : File.expand_path(ENV.fetch("FRESHNESS_ROOT"))

begin
  validators = [Standards::CatalogValidator, Standards::IntegrationValidator].map { |type| type.new(root, today: today).run }
rescue Standards::JsonSchema::UnsupportedKeyword => e
  warn "schema: #{e.message}"
  exit Standards::EXIT_INVALID
end

# A date the validators rejected is absent from the lists below, so a report
# built on an invalid library could look clean when it is not.
invalid = validators.reject(&:valid?)
unless invalid.empty?
  invalid.each { |validator| validator.findings.report }
  warn "Review dates cannot be trusted until these validation errors are fixed."
  exit Standards::EXIT_INVALID
end

reviews = validators.map(&:reviews).reduce(:+)
expired = reviews.expired(today)
due_soon = reviews.due_soon(today)

puts "Expired:", expired.map { |message| "  #{message}" } unless expired.empty?
puts "Due within #{Standards::ReviewDates::DUE_SOON_DAYS} days:", due_soon.map { |message| "  #{message}" } unless due_soon.empty?
puts "Freshness on #{today}: #{reviews.length} reviews, #{expired.length} expired, #{due_soon.length} due soon"
exit(expired.empty? ? Standards::EXIT_SUCCESS : Standards::EXIT_INVALID)
