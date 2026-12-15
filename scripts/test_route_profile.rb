#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"
require "shellwords"
require "tmpdir"

require_relative "lib/standards"
require_relative "lib/standards/catalog_validator"
require_relative "lib/standards/rule_parser"
require_relative "lib/standards/test_support"

# Reproduce a randomized failure with ROUTE_TEST_SEED=<printed seed>.
seed = ENV.fetch("ROUTE_TEST_SEED") { Random.new_seed % 1_000_000_000 }.to_i
random = Random.new(seed)

root = File.expand_path("..", __dir__)
command = File.join(root, "scripts", "route_profile.rb")
failures = []
checks = 0

run = lambda do |*arguments|
  stdout, stderr, status = Open3.capture3(RbConfig.ruby, command, *arguments)
  [stdout, stderr, status]
end

stdout, stderr, status = run.call("--list", "--format", "json")
checks += 1
failures << "list route failed: #{stderr}" unless status.success?
list = JSON.parse(stdout)
checks += 1
failures << "profiles are not deterministically ordered" unless list.fetch("profiles").map { |row| row.fetch("id") } == list.fetch("profiles").map { |row| row.fetch("id") }.sort

# -- every profile ----------------------------------------------------------

profile_ids = list.fetch("profiles").map { |row| row.fetch("id") }
catalog = Standards::YamlSource.load_file(File.join(root, "catalog.yaml"), "catalog.yaml", Standards::Findings.new)
checks += 1
failures << "listed profiles differ from the catalog" unless profile_ids == catalog.fetch("profiles").map { |row| row.fetch("id") }.sort

outputs = profile_ids.to_h do |profile_id|
  stdout, stderr, status = run.call("--profile", profile_id, "--format", "json")
  checks += 1
  failures << "#{profile_id}: route failed: #{stderr}" unless status.success?
  [profile_id, stdout]
end

outputs.each do |profile_id, output|
  route = JSON.parse(output)
  documents = route.fetch("documents")
  ids = documents.map { |document| document.fetch("id") }
  check = lambda do |passed, message|
    checks += 1
    failures << "#{profile_id}: #{message}" unless passed
  end

  check.call(ids.uniq == ids, "a document is routed more than once")
  check.call(ids.last == profile_id, "the profile is not the last routed document")
  misplaced = documents.each_with_index.flat_map do |document, index|
    document.fetch("dependsOn") - ids.first(index)
  end
  check.call(misplaced.empty?, "dependencies missing or after their consumer: #{misplaced.join(', ')}")
  check.call(documents.all? { |document| document.key?("status") && document.key?("governanceStatus") }, "maturity or governance status omitted")
  check.call(route.fetch("verificationRequirements").all? { |item| item.fetch("status") == "unverified" }, "unverified evidence requirements omitted")

  # Read the section without the parser under test.
  lines = File.readlines(File.join(root, route.dig("selectedProfile", "path")), chomp: true)
  section = lines.drop_while { |line| line != "## Conditional standards" }.drop(1).take_while { |line| !line.start_with?("## ") }
  expected = section.join(" ").scan(/`([A-Z][A-Z0-9-]+)`/).flatten.uniq.sort
  routes = route.fetch("conditionalRoutes")
  standards = routes.flat_map { |row| row.fetch("standards") }
  emitted = standards.map { |row| row.fetch("id") }.uniq.sort
  check.call(!expected.empty? && emitted == expected, "conditional IDs differ: missing #{expected - emitted}, unexpected #{emitted - expected}")
  check.call(routes.length == section.sum { |line| line.count("→") }, "conditional routes do not match the arrows in the section")
  check.call(routes.all? { |row| row.fetch("gap") == row.fetch("standards").empty? }, "a conditional gap is not marked")
  check.call(routes.none? { |row| row.fetch("condition").empty? || row.fetch("resolution").to_s.empty? }, "a conditional route lost its text")
  check.call(standards.all? { |row| File.file?(File.join(root, row.fetch("path"))) && !row.fetch("type").to_s.empty? && !row.fetch("status").to_s.empty? }, "a conditional standard lacks a path, type, or status")
end

commercial = JSON.parse(outputs.fetch("PROFILE-COMMERCIAL-EVIDENCE-REVIEW")).fetch("conditionalRoutes")
checks += 1
failures << "the commercial evidence gap is not visible" unless commercial.any? { |row| row.fetch("gap") }

# A conditional route can name one rule instead of a document.
legal = JSON.parse(outputs.fetch("PROFILE-LEGAL-DOCUMENT")).fetch("conditionalRoutes").flat_map { |row| row.fetch("standards") }
checks += 1
failures << "a rule reference does not resolve to its document" unless legal.any? do |row|
  row.fetch("type") == "rule" && row.fetch("id").start_with?("#{row.fetch('documentId')}-")
end

# -- catalog order and route comparison, against a copy ----------------------

Dir.mktmpdir("standards-route-") do |copy|
  Standards::TestSupport.copy_repository(copy)
  # Plumbing keeps the fixture commit independent of user hooks and signing.
  identity = %w[AUTHOR COMMITTER].flat_map { |role| [["GIT_#{role}_NAME", "test"], ["GIT_#{role}_EMAIL", "test@users.noreply.github.com"]] }.to_h
  isolated = %w[GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE].to_h { |name| [name, nil] }.merge(identity)
  git = lambda do |*arguments|
    stdout, stderr, status = Open3.capture3(isolated, "git", "-C", copy, *arguments)
    raise "git #{arguments.first} failed: #{stderr}" unless status.success?

    stdout.strip
  end
  run_copy = lambda do |*arguments|
    Open3.capture3(isolated.merge("STANDARDS_ROOT" => copy), RbConfig.ruby, command, *arguments, "--format", "json")
  end
  diff = lambda do |base|
    stdout, stderr, status = run_copy.call("--route-diff", base)
    raise "route diff failed: #{stderr}" unless status.success?

    JSON.parse(stdout).fetch("profiles").to_h { |row| [row.fetch("id"), row] }
  end

  governed = Standards::CatalogValidator::GOVERNED_KEYS.flat_map { |key| catalog.fetch(key).map { |entry| entry.fetch("path") } }
  git.call("init", "--quiet")
  git.call("add", "--", "catalog.yaml", *governed)
  base = git.call("commit-tree", "-m", "base", git.call("write-tree"))

  checks += 1
  unchanged = diff.call(base)
  failures << "route diff against the same content reports changes" unless unchanged.keys == profile_ids && unchanged.values.all? { |row| row.fetch("change") == "unchanged" }

  Standards::TestSupport.edit_yaml(File.join(copy, "catalog.yaml")) do |document|
    Standards::CatalogValidator::GOVERNED_KEYS.each { |key| document[key] = document.fetch(key).shuffle(random: random) }
  end
  outputs.each do |profile_id, output|
    stdout, _stderr, _status = run_copy.call("--profile", profile_id)
    checks += 1
    failures << "#{profile_id}: output depends on catalog order (seed #{seed})" unless stdout == output
  end

  # Edit a routed rule three ways and the profile's conditional routes three ways.
  edit = lambda do |path, &mutation|
    file = File.join(copy, path)
    File.write(file, mutation.call(File.read(file)))
  end
  subject = "PROFILE-PRODUCT-FEATURE"
  route = JSON.parse(outputs.fetch(subject))
  target = route.fetch("documents").find { |document| document.fetch("rules").length >= 3 }
  relevelled, reverified = target.fetch("rules")
  added_id = "#{target.fetch('id')}-999"
  edit.call(target.fetch("path")) do |content|
    parsed = Standards::RuleParser.rules(content).to_h { |rule| [rule.id, rule] }
    block = parsed.fetch(relevelled.fetch("id")).block
    content = content.sub(block) { block.sub(/(\*\*Level:\*\*\s*)\S+/) { "#{Regexp.last_match(1)}optional" } }
    block = parsed.fetch(reverified.fetch("id")).block
    content = content.sub(block) { block.sub(/\*\*Verify:\*\*.*?(?=\n\*\*Exceptions:)/m, "**Verify:**\n\n- Replacement check\n") }
    rule = "### #{added_id} — Added rule\n\n**Level:** required\n\n**Applies when:** x\n\n**Why:** x\n\n**Verify:** x\n\n**Exceptions:** x\n\n"
    content.sub(/^### /) { "#{rule}### " }
  end
  first_route, second_route = route.fetch("conditionalRoutes")
  edit.call(route.dig("selectedProfile", "path")) do |content|
    content
      .sub("- #{first_route.fetch('condition')} → #{first_route.fetch('resolution')}", "- A new condition → `PRIVACY-DATA`")
      .sub("- #{second_route.fetch('condition')} → #{second_route.fetch('resolution')}", "- #{second_route.fetch('condition')} → `SEO-FOUNDATIONS`")
  end

  before_status = git.call("status", "--porcelain=v2")
  forward = diff.call(base).fetch(subject)
  expectations = {
    "change" => forward.fetch("change") == "changed",
    "rulesAdded" => forward.fetch("rulesAdded") == [{ "id" => added_id, "title" => "Added rule", "level" => "required" }],
    "rulesRemoved" => forward.fetch("rulesRemoved").empty?,
    "rulesRelevelled" => forward.fetch("rulesRelevelled") == [{ "id" => relevelled.fetch("id"), "before" => relevelled.fetch("level"), "after" => "optional" }],
    "verificationChanged" => forward.fetch("verificationChanged") == [{ "ruleId" => reverified.fetch("id"), "before" => reverified.fetch("verificationRequirements"), "after" => ["Replacement check"] }],
    "conditionalRoutesAdded" => forward.fetch("conditionalRoutesAdded").map { |row| row.fetch("condition") } == ["A new condition"],
    "conditionalRoutesRemoved" => forward.fetch("conditionalRoutesRemoved").map { |row| row.fetch("condition") } == [first_route.fetch("condition")],
    "conditionalRoutesChanged" => forward.fetch("conditionalRoutesChanged").map { |row| [row.fetch("condition"), row.dig("after", "ids")] } == [[second_route.fetch("condition"), ["SEO-FOUNDATIONS"]]]
  }
  expectations.each do |field, passed|
    checks += 1
    failures << "route diff reports the wrong #{field}: #{forward[field].inspect}" unless passed
  end
  checks += 1
  failures << "route diff altered the checkout or index" unless git.call("status", "--porcelain=v2") == before_status

  # Comparing in the other direction turns the addition into a removal.
  git.call("add", "--", "catalog.yaml", *governed)
  edited = git.call("commit-tree", "-m", "edited", git.call("write-tree"))
  git.call("read-tree", "--reset", "-u", base)
  checks += 1
  backward = diff.call(edited).fetch(subject)
  failures << "route diff does not report a removed rule" unless backward.fetch("rulesRemoved").map { |row| row.fetch("id") } == [added_id] && backward.fetch("rulesAdded").empty?

  git.call("rm", "--quiet", "--cached", "catalog.yaml")
  broken = git.call("commit-tree", "-m", "broken", git.call("write-tree"))
  _stdout, stderr, status = run_copy.call("--route-diff", broken)
  checks += 1
  failures << "a base without a catalog did not exit 1" unless status.exitstatus == Standards::EXIT_INVALID && stderr.include?("invalid library at")

  ["no-such-ref", "--output=x"].each do |ref|
    _stdout, stderr, status = run_copy.call("--route-diff=#{ref}")
    checks += 1
    failures << "unresolvable ref #{ref} did not exit 2" unless status.exitstatus == Standards::EXIT_USAGE && stderr.include?("cannot resolve git ref")
  end
end

# -- rule parser -------------------------------------------------------------

# The validator counts rules with its own pattern, so a difference here means the
# two have drifted.
validator = Standards::CatalogValidator.new(root).run
parsed_rules = %w[foundations standards].flat_map { |key| catalog.fetch(key) }.flat_map do |entry|
  Standards::RuleParser.rules(File.read(File.join(root, entry.fetch("path"))))
end
checks += 1
failures << "parser found #{parsed_rules.length} rules; the validator found #{validator.rule_count}" unless parsed_rules.length == validator.rule_count
checks += 1
failures << "a governed rule parsed without every label" unless parsed_rules.all? { |rule| rule.labels == Standards::RuleParser::LABELS }

words = ["alpha", "data,", "`--flag`", "re-run", "(scope)", "API/SDK", "*emphasis*", "é", "100%", "[link](a.md)", "a:b", "don't", "#tag", "required"]
phrase = ->(minimum = 1) { Array.new(random.rand(minimum..9)) { words.sample(random: random) }.join(" ") }
# Breaks between words at random. No word can start a list item or heading.
wrap = ->(text) { text.gsub(" ") { random.rand(5).zero? ? "\n  " : " " } }
identifier = -> { Array.new(random.rand(2..4)) { Array.new(random.rand(2..6)) { [*"A".."Z"].sample(random: random) }.join }.join("-") }

200.times do |iteration|
  document_id = identifier.call
  rules = Array.new(random.rand(1..5)) do |index|
    {
      id: format("%s-%03d", document_id, index + 1),
      title: phrase.call,
      level: Standards::CatalogValidator::RULE_LEVELS.sample(random: random),
      verification: Array.new(random.rand(1..4)) { phrase.call },
      exceptions: phrase.call
    }
  end
  body = rules.map do |rule|
    single = rule[:verification].one? && random.rand(2).zero?
    verify = single ? " #{wrap.call(rule[:verification].first)}" : "\n\n#{rule[:verification].map { |item| "- #{wrap.call(item)}" }.join("\n")}"
    <<~MARKDOWN
      ### #{rule[:id]} — #{rule[:title]}

      **Level:** #{rule[:level]}

      **Applies when:** #{phrase.call}

      **Why:** #{phrase.call}

      **Verify:**#{verify}

      **Exceptions:** #{wrap.call(rule[:exceptions])}
    MARKDOWN
  end
  document = "# Title\n\n## Guidance\n\n#{body.join("\n")}\n## Examples\n\n### Weak\n\n**Level:** not a rule\n"
  parsed = Standards::RuleParser.rules(document).map { |rule| rule.to_h.slice(:id, :title, :level, :verification, :exceptions) }
  checks += 1
  failures << "rule round trip #{iteration} failed (seed #{seed}):\n#{document}" unless parsed == rules

  routes = Array.new(random.rand(1..8)) do
    ids = Array.new(random.rand(0..3)) { identifier.call }.uniq
    resolution = ids.empty? ? phrase.call : ids.map { |id| "`#{id}`" }.join(" and ")
    resolution += "; #{phrase.call}" if random.rand(3).zero?
    { condition: phrase.call, resolution: resolution, ids: ids }
  end
  section = +""
  routes.each_with_index do |row, index|
    joined = index.positive? && random.rand(3).zero?
    section << (index.zero? ? "\n- " : (joined ? "; " : "\n- ")) << wrap.call("#{row[:condition]} → #{row[:resolution]}")
  end
  checks += 1
  failures << "conditional round trip #{iteration} failed (seed #{seed}):\n#{section}" unless Standards::RuleParser.conditional_routes("#{section}\n").map(&:to_h) == routes
end

arrowless = Standards::RuleParser.conditional_routes("- Always use `PRIVACY-DATA`\n- Undecided\n").map(&:to_h)
checks += 1
failures << "a bullet without an arrow was dropped" unless arrowless == [
  { condition: "Always use `PRIVACY-DATA`", resolution: nil, ids: ["PRIVACY-DATA"] },
  { condition: "Undecided", resolution: nil, ids: [] }
]

# -- navigator skill ---------------------------------------------------------

# Follow the skill's own instructions: resolve its relative root, then run every
# router command it documents.
skill = File.join(root, "plugin", "skills", "standards-navigator", "SKILL.md")
skill_text = File.read(skill)
library_root = File.expand_path(skill_text[/library root: `([^`]+)` from the directory/, 1].to_s, File.dirname(skill))
checks += 1
failures << "navigator library root resolves to #{library_root}" unless library_root == root
commands = skill_text.scan(/`(ruby [^`]*route_profile\.rb[^`]*)`/).flatten
checks += 1
failures << "navigator does not document --list and --profile" unless %w[--list --profile].all? { |flag| commands.any? { |line| line.include?(flag) } }
commands.each do |line|
  arguments = Shellwords.split(line.sub("PROFILE-ID", profile_ids.first)).map { |word| word.sub("<library-root>", library_root) }
  _stdout, stderr, status = Open3.capture3(RbConfig.ruby, *arguments.drop(1), chdir: Dir.tmpdir)
  checks += 1
  failures << "navigator command failed: #{line}: #{stderr}" unless status.success?
end
checks += 1
failures << "navigator does not tell agents to evaluate conditionalRoutes" unless skill_text.include?("`conditionalRoutes`")

# -- invocation --------------------------------------------------------------

_stdout, stderr, status = run.call("--profile", "PROFILE-NOT-FOUND", "--format", "json")
checks += 1
failures << "invalid profile ID did not exit 2" unless status.exitstatus == Standards::EXIT_USAGE && stderr.include?("unknown profile")

_stdout, _stderr, status = run.call("--list")
checks += 1
failures << "missing format did not exit 2" unless status.exitstatus == Standards::EXIT_USAGE

_stdout, stderr, status = run.call("--list", "--route-diff", "HEAD", "--format", "json")
checks += 1
failures << "two modes at once did not exit 2" unless status.exitstatus == Standards::EXIT_USAGE && stderr.include?("exactly one")

if failures.empty?
  puts "Profile routing checks valid: #{checks} assertions"
  exit Standards::EXIT_SUCCESS
end

failures.each { |failure| warn failure }
exit Standards::EXIT_INVALID
