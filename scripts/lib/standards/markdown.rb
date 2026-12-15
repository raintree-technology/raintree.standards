# frozen_string_literal: true

require_relative "document"

module Standards
  # The small part of Markdown structure the validators need: which lines are
  # really headings, and which anchors GitHub generates for them.
  module Markdown
    FENCE = /\A\s*(`{3,}|~{3,})(.*)\z/
    ATX_HEADING = /\A {0,3}\#{1,6}[ \t]+(.+?)(?:[ \t]+#+)?[ \t]*\z/
    SETEXT_UNDERLINE = /\A {0,3}(?:=+|-+)[ \t]*\z/
    NOT_PARAGRAPH = /\A\s*(?:\z|#|>|\||[-*+]\s|\d+[.)]\s|<)/
    EXPLICIT_ANCHOR = /<[a-z][^>]*\s(?:id|name)=["']([^"']+)["']/i

    # Blanks fenced code with spaces, so an offset into the result is the same
    # offset into +content+.
    def self.mask_fences(content)
      fence = nil
      content.each_line.map do |line|
        match = line.chomp.match(FENCE)
        if fence
          closing = match && match[1].start_with?(fence) && match[2].strip.empty?
          fence = nil if closing
          blank(line)
        elsif match && !(match[1].start_with?("`") && match[2].include?("`"))
          fence = match[1]
          blank(line)
        else
          line
        end
      end.join
    end

    # Fenced code and HTML comments do not render as document structure.
    def self.mask_hidden(content)
      mask_fences(content).gsub(/<!--.*?-->/m) { |comment| blank(comment) }
    end

    def self.headings(content)
      lines = mask_hidden(content.sub(Document::FRONT_MATTER, "")).lines.map(&:chomp)
      lines.each_with_index.filter_map do |line, index|
        if (match = line.match(ATX_HEADING))
          match[1]
        elsif !line.match?(NOT_PARAGRAPH) && lines[index + 1]&.match?(SETEXT_UNDERLINE)
          line.strip
        end
      end
    end

    # Every fragment that resolves on GitHub: generated heading slugs, with the
    # numeric suffix repeated headings receive, and explicit HTML anchors.
    def self.anchors(content)
      seen = {}
      headings(content).each do |heading|
        base = slug(heading)
        candidate = base
        while seen.key?(candidate)
          seen[base] += 1
          candidate = "#{base}-#{seen[base]}"
        end
        seen[candidate] = 0
      end
      seen.keys + mask_hidden(content).scan(EXPLICIT_ANCHOR).flatten
    end

    # GitHub's rule: take the rendered text, lowercase it, drop everything but
    # letters, marks, numbers, connectors, hyphens, and spaces, then turn each
    # space into a hyphen. Runs are not collapsed, so "A — B" is "a--b".
    def self.slug(heading)
      text = heading.gsub(/!?\[([^\]]*)\]\([^)]*\)/, '\1')
      rendered = text.split(/(`+[^`]*`+)/).map do |part|
        next part if part.start_with?("`")

        part.gsub(%r{</?[A-Za-z][^>]*>}, "")
            .gsub(/(?<![\p{L}\p{N}_])(_{1,3})(?=\S)(.+?)(?<=\S)\1(?![\p{L}\p{N}_])/, '\2')
      end.join
      rendered.strip.downcase.gsub(/[^\p{L}\p{M}\p{N}\p{Pc}\- ]/, "").tr(" ", "-")
    end

    def self.blank(text)
      text.gsub(/[^\n]/, " ")
    end
    private_class_method :blank
  end
end
