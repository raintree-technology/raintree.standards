# frozen_string_literal: true

require "date"

module Standards
  # Review deadlines found while validating, kept apart from findings.
  #
  # A passed deadline says nothing about whether the files are well formed, so
  # it must not fail an unrelated pull request. A date that is missing, invalid,
  # or inconsistent is a finding instead and never reaches this list.
  class ReviewDates
    DUE_SOON_DAYS = 21

    Entry = Struct.new(:label, :due)

    def initialize(entries = [])
      @entries = entries
    end

    def add(label, due)
      @entries << Entry.new(label, due)
      self
    end

    def +(other)
      ReviewDates.new(entries + other.entries)
    end

    def length
      @entries.length
    end

    # A review is still current on its due date.
    def expired(today)
      matching { |entry| entry.due < today }.map { |entry| "#{entry.label} expired on #{entry.due}" }
    end

    def due_soon(today)
      matching { |entry| entry.due.between?(today, today + DUE_SOON_DAYS) }.map { |entry| "#{entry.label} is due on #{entry.due}" }
    end

    protected

    attr_reader :entries

    private

    def matching(&block)
      @entries.select(&block).sort_by { |entry| [entry.due, entry.label] }
    end
  end
end
