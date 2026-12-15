#!/usr/bin/env ruby
# frozen_string_literal: true

# Behaviour tests for scripts/validate_catalog.rb.
#
# Each case copies the working tree into a temporary root, mutates one thing,
# and asserts the validator's exit status and message. Mutations edit YAML and
# front matter structurally wherever possible so a case stays valid when
# document content, review dates, or provenance timestamps change.

require_relative "lib/standards"
require_relative "lib/standards/catalog_validator"
require_relative "lib/standards/test_support"

# Brings Findings, TestSupport, and the exit statuses into scope for this script.
include Standards

input_findings = Findings.new
unless InputLimits.validate(TestSupport::REPOSITORY_ROOT, input_findings)
  input_findings.report
  exit EXIT_INVALID
end

suite = TestSupport::Suite.new(
  "Catalog validator",
  validator: "validate_catalog.rb",
  root_env: "CATALOG_VALIDATION_ROOT",
  prepare: TestSupport.method(:copy_repository)
)

def catalog(root)
  File.join(root, "catalog.yaml")
end

def register(root)
  File.join(root, "source-register.yaml")
end

# A governed document that is not itself the subject of another case.
def sample_document(root)
  File.join(root, TestSupport.first_entry(root, "foundations").fetch("path"))
end

# -- accepted input ----------------------------------------------------------

suite.accepts("clean bundle", ["OKF v0.2 bundle valid", "raintree.standards catalog valid", "Governed rule structure valid"])

suite.accepts("unknown front-matter fields are preserved, not rejected") do |root|
  TestSupport.edit_front_matter(sample_document(root)) do |metadata|
    metadata["x_unregistered_field"] = "OKF requires unknown fields to survive a round trip"
  end
end

suite.accepts("installed plugin skills are outside the governed standards corpus") do |root|
  skill_dir = File.join(root, "skills", "example")
  FileUtils.mkdir_p(skill_dir)
  File.write(
    File.join(skill_dir, "SKILL.md"),
    "---\nname: example\ndescription: Example installed skill.\n---\n\n# Example\n"
  )
end

suite.accepts("a document may opt out of the current release scope") do |root|
  TestSupport.edit_front_matter(sample_document(root)) do |metadata|
    metadata["release_target"] = "v2"
  end
end

suite.rejects("oversized Markdown input", "per-file limit is #{InputLimits::MAX_FILE_BYTES} bytes") do |root|
  File.write(File.join(root, "oversized.md"), "x" * (InputLimits::MAX_FILE_BYTES + 1))
end

# -- usage -------------------------------------------------------------------

suite.rejects_usage("unknown option", "invalid option: --nonsense", ["--nonsense"])
suite.rejects_usage("misspelled release flag", "invalid option: --relase", ["--relase"])
suite.rejects_usage("unexpected positional argument", "unexpected argument", ["catalog.yaml"])

# -- catalog structure -------------------------------------------------------

suite.rejects("invalid catalog YAML", "catalog.yaml: invalid YAML") do |root|
  File.write(catalog(root), "version: [\n")
end

suite.rejects("catalog is not a mapping", "catalog.yaml: top level must be a mapping") do |root|
  File.write(catalog(root), "- one\n- two\n")
end

suite.rejects("duplicate catalog key", 'duplicate YAML mapping key "version"') do |root|
  File.write(catalog(root), "#{File.read(catalog(root))}\nversion: 1\n")
end

suite.rejects("catalog section is not a list", "catalog.yaml: patterns must be a list") do |root|
  TestSupport.edit_yaml(catalog(root)) { |document| document["patterns"] = "invalid" }
end

suite.rejects("catalog entry is not a mapping", "catalog.yaml: governance[0] must be a mapping") do |root|
  TestSupport.edit_yaml(catalog(root)) { |document| document["governance"][0] = "invalid" }
end

suite.rejects("catalog entry without a path", "requires a path") do |root|
  TestSupport.edit_yaml(catalog(root)) { |document| document["governance"][0].delete("path") }
end

suite.rejects("invalid catalog update date", "catalog.yaml: updated must be an ISO 8601 date") do |root|
  TestSupport.edit_yaml(catalog(root)) { |document| document["updated"] = "invalid" }
end

suite.rejects("catalog version drift", "catalog.yaml: version must be 1") do |root|
  TestSupport.edit_yaml(catalog(root)) { |document| document["version"] = 2 }
end

suite.rejects("catalog okf_version drift", "catalog.yaml: okf_version must be 0.2") do |root|
  TestSupport.edit_yaml(catalog(root)) { |document| document["okf_version"] = "0.3" }
end

suite.rejects("missing catalog ID", "every governed catalog entry requires an id") do |root|
  TestSupport.edit_yaml(catalog(root)) { |document| document["foundations"][0]["id"] = "" }
end

suite.rejects("catalog path that does not exist", "catalog.yaml: missing path") do |root|
  TestSupport.edit_yaml(catalog(root)) { |document| document["foundations"][0]["path"] = "foundations/absent.md" }
end

suite.rejects("duplicate catalog path", "catalog.yaml: duplicate path") do |root|
  TestSupport.edit_yaml(catalog(root)) do |document|
    document["governance"] << TestSupport.deep_copy(document["governance"][0])
  end
end

suite.rejects("missing dependency", "unknown dependency FND-MISSING") do |root|
  TestSupport.edit_front_matter(sample_document(root)) do |metadata|
    metadata["depends_on"] = Array(metadata["depends_on"]) + ["FND-MISSING"]
  end
end

suite.rejects("dependency cycle", "dependency cycle:") do |root|
  first = TestSupport.first_entry(root, "foundations")
  catalog_document = YAML.safe_load(File.read(catalog(root)), permitted_classes: [Date], aliases: false)
  second = catalog_document.fetch("foundations").find { |entry| entry["id"] != first["id"] }
  TestSupport.edit_front_matter(File.join(root, first.fetch("path"))) do |metadata|
    metadata["depends_on"] = [second.fetch("id")]
  end
  TestSupport.edit_front_matter(File.join(root, second.fetch("path"))) do |metadata|
    metadata["depends_on"] = [first.fetch("id")]
  end
end

suite.rejects("stable document with transitive draft dependency", "depends on draft") do |root|
  catalog_document = YAML.safe_load(File.read(catalog(root)), permitted_classes: [Date], aliases: false)
  entries = Standards::CatalogValidator::GOVERNED_KEYS.flat_map { |section| catalog_document.fetch(section) }
  indexed = entries.to_h { |entry| [entry.fetch("id"), entry] }
  stable_ids = entries.filter_map do |entry|
    metadata = YAML.safe_load(
      File.read(File.join(root, entry.fetch("path")))[Standards::Document::FRONT_MATTER, 1],
      permitted_classes: [Date, Time], aliases: false
    )
    entry.fetch("id") if metadata["status"] == "stable"
  end
  draft = entries.find do |entry|
    metadata = YAML.safe_load(
      File.read(File.join(root, entry.fetch("path")))[Standards::Document::FRONT_MATTER, 1],
      permitted_classes: [Date, Time], aliases: false
    )
    metadata["status"] == "draft"
  end
  first, second = stable_ids.first(2)
  TestSupport.edit_front_matter(File.join(root, indexed.fetch(first).fetch("path"))) do |metadata|
    metadata["depends_on"] = [second]
  end
  TestSupport.edit_front_matter(File.join(root, indexed.fetch(second).fetch("path"))) do |metadata|
    metadata["depends_on"] = [draft.fetch("id")]
  end
end

# A catalog entry must stay inside the bundle. Before this check, "../" paths
# resolved against the host filesystem and were accepted whenever they existed.
suite.rejects("catalog path escaping the bundle root", "escapes the bundle root") do |root|
  TestSupport.edit_yaml(catalog(root)) { |document| document["governance"][0]["path"] = "../outside.md" }
end

# -- front matter ------------------------------------------------------------

suite.rejects("duplicate front-matter key", 'duplicate YAML mapping key "title"') do |root|
  TestSupport.append_front_matter_line(File.join(root, "CODE_OF_CONDUCT.md"), "title: Duplicate title")
end

suite.rejects("invalid governed front matter", "invalid YAML front matter") do |root|
  TestSupport.replace_front_matter(sample_document(root), "id: [")
end

suite.rejects("non-mapping front matter", "YAML front matter must be a mapping") do |root|
  TestSupport.replace_front_matter(File.join(root, "CODE_OF_CONDUCT.md"), "invalid")
end

suite.rejects("invalid root index front matter", "index.md: invalid YAML front matter") do |root|
  TestSupport.replace_front_matter(File.join(root, "index.md"), "okf_version: [")
end

suite.rejects("root index without okf_version", "root index must declare okf_version 0.2") do |root|
  TestSupport.edit_front_matter(File.join(root, "index.md")) { |metadata| metadata.delete("okf_version") }
end

suite.rejects("governance status conflicting with status", "conflicts with governance_status") do |root|
  TestSupport.edit_front_matter(sample_document(root)) { |metadata| metadata["governance_status"] = "active" }
end

suite.rejects("unknown governance status", "invalid governance_status") do |root|
  TestSupport.edit_front_matter(sample_document(root)) { |metadata| metadata["governance_status"] = "provisional" }
end

suite.rejects("invalid last_reviewed date", "invalid last_reviewed date") do |root|
  TestSupport.edit_front_matter(sample_document(root)) { |metadata| metadata["last_reviewed"] = "not-a-date" }
end

suite.rejects("owners must not be empty", "owners must be a non-empty list") do |root|
  TestSupport.edit_front_matter(sample_document(root)) { |metadata| metadata["owners"] = [] }
end

suite.rejects("tags must be unique", "tags must be a unique list") do |root|
  TestSupport.edit_front_matter(sample_document(root)) do |metadata|
    metadata["tags"] = Array(metadata["tags"]).first(1) * 2
  end
end

suite.rejects("non-independent verification", "verified.by must differ from generated.by") do |root|
  path = File.join(root, "CODE_OF_CONDUCT.md")
  TestSupport.edit_front_matter(path) do |metadata|
    metadata["verified"] = { "by" => metadata.dig("generated", "by"), "at" => "2026-01-01T00:00:00Z" }
  end
end

suite.rejects("verification by an actor outside the OKF convention", "verified.by does not follow the OKF actor convention") do |root|
  TestSupport.edit_front_matter(File.join(root, "CODE_OF_CONDUCT.md")) do |metadata|
    metadata["verified"] = { "by" => "somebody", "at" => "2026-01-01T00:00:00Z" }
  end
end

suite.rejects("verification without a timestamp", "verified.at must be an ISO 8601 datetime") do |root|
  TestSupport.edit_front_matter(File.join(root, "CODE_OF_CONDUCT.md")) do |metadata|
    metadata["verified"] = { "by" => "human:reviewer", "at" => "sometime" }
  end
end

# -- schema conformance ------------------------------------------------------

# schema/standard.schema.json is applied to governed front matter, so a value
# only the schema constrains must still be rejected.
suite.rejects("front matter violating the schema ID pattern", "does not match") do |root|
  entry = TestSupport.first_entry(root, "foundations")
  TestSupport.edit_yaml(catalog(root)) do |document|
    document["foundations"].find { |row| row["path"] == entry["path"] }["id"] = "fnd_lowercase"
  end
  TestSupport.edit_front_matter(File.join(root, entry.fetch("path"))) do |metadata|
    metadata["id"] = "fnd_lowercase"
  end
end

suite.rejects("generated provenance with an unknown subfield", "unknown property") do |root|
  TestSupport.edit_front_matter(sample_document(root)) do |metadata|
    metadata["generated"] = metadata["generated"].merge("note" => "additionalProperties is false here")
  end
end

suite.rejects("owner entry that is not a string", "expected string") do |root|
  TestSupport.edit_front_matter(sample_document(root)) { |metadata| metadata["owners"] = [42] }
end

# -- source register ---------------------------------------------------------

suite.rejects("duplicate source-register ID", "duplicate document ID") do |root|
  TestSupport.edit_yaml(register(root)) do |document|
    document["documents"] << TestSupport.deep_copy(document["documents"][0])
  end
end

suite.rejects("unknown source-register ID", "unknown document ID FND-UNKNOWN") do |root|
  TestSupport.edit_yaml(register(root)) { |document| document["documents"][0]["id"] = "FND-UNKNOWN" }
end

suite.rejects("source-register documents is not a list", "source-register.yaml: documents must be a list") do |root|
  TestSupport.edit_yaml(register(root)) { |document| document["documents"] = "invalid" }
end

suite.rejects("source-register record is not a mapping", "source-register.yaml: documents[0] must be a mapping") do |root|
  TestSupport.edit_yaml(register(root)) { |document| document["documents"][0] = "invalid" }
end

suite.rejects("source record without document sources", "has no front-matter sources") do |root|
  # Any governed document that carries no front-matter sources will do.
  catalog_document = YAML.safe_load(File.read(catalog(root)), permitted_classes: [Date], aliases: false)
  unsourced = catalog_document.fetch("profiles").find do |entry|
    metadata = YAML.safe_load(
      File.read(File.join(root, entry.fetch("path")))[Standards::Document::FRONT_MATTER, 1],
      permitted_classes: [Date, Time], aliases: false
    )
    !metadata.key?("sources")
  end
  raise TestSupport::FixtureError, "every profile declares sources" if unsourced.nil?

  TestSupport.edit_yaml(register(root)) { |document| document["documents"][0]["id"] = unsourced.fetch("id") }
end

suite.rejects("invalid source owner", "owner must be a non-empty string") do |root|
  TestSupport.edit_yaml(register(root)) { |document| document["documents"][0]["owner"] = [] }
end

suite.rejects("invalid source review order", "next_review must be after reviewed_on") do |root|
  TestSupport.edit_yaml(register(root)) do |document|
    record = document["documents"][0]
    record["next_review"] = record["reviewed_on"] - 1
  end
end

# Dated relative to today rather than to a literal in the register, so the cases
# keep testing expiry after the register is next reviewed. An expired review is a
# warning for ordinary runs and a blocker for a release.
expired_on = Date.today - 1
expire_source_review = lambda do |root|
  TestSupport.edit_yaml(register(root)) do |document|
    record = document["documents"][0]
    record["reviewed_on"] = expired_on - 30
    record["next_review"] = expired_on
  end
end
suite.accepts("expired source review only warns", "WARNING: source-register.yaml:", &expire_source_review)
suite.accepts("expired source review is named", "source review expired on #{expired_on}", &expire_source_review)
suite.rejects("expired source review blocks a release", "source review expired on #{expired_on}", argv: ["--release"], &expire_source_review)

suite.accepts("expired document review only warns", "WARNING: #{'foundations'}") do |root|
  TestSupport.edit_front_matter(sample_document(root)) do |metadata|
    metadata["review_by"] = expired_on
    metadata["stale_after"] = expired_on + 0
  end
end

suite.rejects("expired document review blocks a release", "document review expired on #{expired_on}", argv: ["--release"]) do |root|
  TestSupport.edit_front_matter(sample_document(root)) do |metadata|
    metadata["review_by"] = expired_on
    metadata["stale_after"] = expired_on + 0
  end
end

suite.rejects("expired integration review blocks a release", "official-source review expired on #{expired_on}", argv: ["--release"]) do |root|
  TestSupport.edit_yaml(File.join(root, "integrations", "stripe", "sources.yaml")) do |document|
    document["reviewed_on"] = expired_on - 30
    document["freshness"]["next_review"] = expired_on
  end
end

suite.rejects("invalid review_by date", "review_by must be an ISO 8601 date") do |root|
  File.write(File.join(root, "orphan.md"), "---\ntype: Guide\ndescription: A dated guide.\nreview_by: soon\ngenerated: { by: process:test, at: \"2026-01-01T00:00:00Z\" }\n---\n\n# Orphan\n")
end

suite.rejects("review_by and stale_after disagree", "stale_after must match review_by") do |root|
  TestSupport.edit_front_matter(sample_document(root)) do |metadata|
    metadata["review_by"] = Date.today + 30
    metadata["stale_after"] = Date.today + 31
  end
end

suite.rejects("invalid volatility", "invalid volatility") do |root|
  TestSupport.edit_yaml(register(root)) { |document| document["documents"][0]["volatility"] = "extreme" }
end

# -- bundle structure --------------------------------------------------------

suite.rejects("broken Markdown link", "Broken Markdown link") do |root|
  File.write(File.join(root, "coverage.md"), "#{File.read(File.join(root, 'coverage.md'))}\n[gone](./absent-target.md)\n")
end

# A link resolving outside the bundle used to be accepted whenever the target
# happened to exist on the host filesystem.
suite.rejects("Markdown link escaping the bundle", "escapes the bundle") do |root|
  File.write(File.join(root, "coverage.md"), "#{File.read(File.join(root, 'coverage.md'))}\n[out](../escape.md)\n")
end

suite.rejects("stale directory index", "missing entries for") do |root|
  File.write(File.join(root, "profiles", "unlisted-profile.md"), <<~MARKDOWN)
    ---
    type: Profile
    description: A profile that the directory index does not list.
    generated: { by: process:test, at: "2026-01-01T00:00:00Z" }
    ---

    # Unlisted profile
  MARKDOWN
end

suite.rejects("nested reserved file carrying front matter", "reserved nested files must not contain front matter") do |root|
  File.write(File.join(root, "profiles", "log.md"), "---\ntype: Log\n---\n\n# Log\n")
end

suite.rejects("Markdown file without front matter", "missing OKF YAML front matter") do |root|
  File.write(File.join(root, "orphan.md"), "# No front matter here\n")
end

# -- rule content, catalog membership, and anchors ----------------------------

def edit_body(path)
  content = File.read(path)
  edited = yield(content.dup)
  raise TestSupport::FixtureError, "#{path}: mutation changed nothing" if edited == content

  File.write(path, edited)
end

Standards::CatalogValidator::RULE_LABELS.each do |label|
  # Emptied up to the next label, so the case covers one-line and multi-line values.
  suite.rejects("empty #{label}", label == "Level" ? "invalid level" : "has empty #{label}") do |root|
    edit_body(sample_document(root)) do |content|
      content.sub(/(\*\*#{Regexp.escape(label)}:\*\*).*?(?=\n\*\*[A-Z][a-z ]+:\*\*|\n\#{2,3} )/m, "\\1\n")
    end
  end
end

suite.rejects("Verify holding only an empty bullet and a comment", "has empty Verify") do |root|
  edit_body(sample_document(root)) do |content|
    content.sub(/(\*\*Verify:\*\*).*?(?=\n\*\*Exceptions:\*\*)/m, "\\1\n\n- <!-- later -->\n")
  end
end

suite.rejects("governed document missing from the catalog", "is missing from catalog.yaml") do |root|
  entry = TestSupport.first_entry(root, "patterns")
  TestSupport.edit_yaml(catalog(root)) { |document| document["patterns"].reject! { |row| row["id"] == entry["id"] } }
end

suite.rejects("governed document listed only under governance", "is missing from catalog.yaml") do |root|
  entry = TestSupport.first_entry(root, "patterns")
  TestSupport.edit_yaml(catalog(root)) do |document|
    document["patterns"].reject! { |row| row["id"] == entry["id"] }
    document["governance"] << entry
  end
end

suite.rejects("anchor that no heading produces", "Broken Markdown anchor in coverage.md: governance/authority.md#absent") do |root|
  edit_body(File.join(root, "coverage.md")) { |content| "#{content}\n[gone](governance/authority.md#absent)\n" }
end

suite.rejects("same-page anchor that no heading produces", "Broken Markdown anchor in coverage.md: #absent") do |root|
  edit_body(File.join(root, "coverage.md")) { |content| "#{content}\n[gone](#absent)\n" }
end

suite.rejects("anchor past the last repeated heading", "Broken Markdown anchor in coverage.md: #twice-2") do |root|
  edit_body(File.join(root, "coverage.md")) { |content| "#{content}\n## Twice\n\n## Twice\n\n[gone](#twice-2)\n" }
end

suite.accepts("anchors that resolve, including a repeated heading") do |root|
  edit_body(File.join(root, "coverage.md")) do |content|
    "#{content}\n## Twice\n\n## Twice\n\n[one](#twice) [two](#twice-1) [levels](governance/authority.md#requirement-levels)\n"
  end
end

# -- comparison with a git base ------------------------------------------------

# A small repository with real history: X-ONE-003 was retired before the base.
module RuleHistory
  DOCUMENT = "engineering/one.md"
  ENVIRONMENT = {
    "GIT_CONFIG_GLOBAL" => File::NULL, "GIT_CONFIG_NOSYSTEM" => "1",
    "GIT_AUTHOR_NAME" => "Fixture", "GIT_AUTHOR_EMAIL" => "fixture@example.invalid",
    "GIT_COMMITTER_NAME" => "Fixture", "GIT_COMMITTER_EMAIL" => "fixture@example.invalid"
  }.freeze

  def self.rule(number, title, level)
    "### X-ONE-#{number} — #{title}\n\n**Level:** #{level}\n\n**Verify:** Look.\n\n"
  end

  def self.prepare(root)
    FileUtils.mkdir_p(File.join(root, "engineering"))
    File.write(File.join(root, "CHANGELOG.md"), "# Changelog\n\n## Unreleased\n\n- Earlier work on `X-ONE-002`.\n\n## 1.0.0\n\n- `X-ONE-001` arrived.\n")
    write(root, rule("001", "First", "required") + rule("002", "Second", "recommended") + rule("003", "Third", "required"))
    git(root, "init", "--quiet", "--initial-branch=main")
    commit(root)
    write(root, rule("001", "First", "required") + rule("002", "Second", "recommended"))
    commit(root)
  end

  def self.write(root, rules)
    File.write(File.join(root, DOCUMENT), "---\nid: X-ONE\ntype: standard\ngovernance_status: draft\n---\n\n# One\n\n#{rules}")
  end

  def self.commit(root)
    git(root, "add", "--all")
    git(root, "commit", "--quiet", "--message", "fixture")
  end

  def self.git(root, *arguments)
    output, status = Open3.capture2e(ENVIRONMENT, "git", "-C", root, *arguments)
    raise TestSupport::FixtureError, "git #{arguments.first}: #{output}" unless status.success?
  end

  def self.edit(root, from, to)
    path = File.join(root, DOCUMENT)
    content = File.read(path)
    raise TestSupport::FixtureError, "#{from.inspect} is not in the fixture" unless content.include?(from)

    File.write(path, content.sub(from, to))
  end

  def self.explain(root, text)
    path = File.join(root, "CHANGELOG.md")
    File.write(path, File.read(path).sub("## Unreleased\n\n", "## Unreleased\n\n- #{text}\n\n"))
  end
end

rule_changes = TestSupport::Suite.new(
  "Rule changes",
  validator: "check_rule_changes.rb",
  root_env: "RULE_CHANGES_ROOT",
  prepare: RuleHistory.method(:prepare)
)
base = %w[--base HEAD]

rule_changes.accepts("no change", "0 need human review", argv: base)
rule_changes.rejects_usage("missing base", "--base REF is required", [])
rule_changes.rejects_usage("unknown base", "is not a commit", %w[--base absent])
rule_changes.rejects_usage("base that looks like an option", "is not a commit", ["--base=--all"])

rule_changes.accepts("stronger level and new rule", "0 need human review", argv: base) do |root|
  RuleHistory.edit(root, "**Level:** recommended", "**Level:** required")
  File.write(File.join(root, RuleHistory::DOCUMENT), RuleHistory.rule("004", "Fourth", "required"), mode: "a")
end

rule_changes.rejects("lowered level", "X-ONE-001 level was lowered or redirected from required to optional", argv: base) do |root|
  RuleHistory.edit(root, "**Level:** required", "**Level:** optional")
end

rule_changes.accepts("lowered level with a changelog entry is still shown", "X-ONE-001 level was lowered", argv: base) do |root|
  RuleHistory.edit(root, "**Level:** required", "**Level:** optional")
  RuleHistory.explain(root, "Lowered `X-ONE-001` to optional.")
end

rule_changes.rejects("lowered level named only by an entry already on the base", "X-ONE-002 level was lowered", argv: base) do |root|
  RuleHistory.edit(root, "**Level:** recommended", "**Level:** optional")
end

rule_changes.rejects("changelog entry that names a longer ID", "X-ONE-001 level was lowered", argv: base) do |root|
  RuleHistory.edit(root, "**Level:** required", "**Level:** optional")
  RuleHistory.explain(root, "Changed `X-ONE-0011` and X-ONE.")
end

rule_changes.rejects("removed rule", "rule X-ONE-002 was removed", argv: base) do |root|
  RuleHistory.write(root, RuleHistory.rule("001", "First", "required"))
end

rule_changes.rejects("rule hidden in a code fence", "rule X-ONE-002 was removed", argv: base) do |root|
  RuleHistory.write(root, "#{RuleHistory.rule('001', 'First', 'required')}```\n#{RuleHistory.rule('002', 'Second', 'recommended')}```\n")
end

rule_changes.rejects("removed document", "governed document X-ONE was removed", argv: base) do |root|
  FileUtils.rm(File.join(root, RuleHistory::DOCUMENT))
end

rule_changes.rejects("ID kept for a different rule", "X-ONE-002 was retitled", argv: base) do |root|
  RuleHistory.edit(root, "— Second", "— Something else")
end

rule_changes.rejects("retired ID reused, even with a changelog entry", "X-ONE-003 reuses a retired ID", argv: base) do |root|
  File.write(File.join(root, RuleHistory::DOCUMENT), RuleHistory.rule("003", "Unrelated", "required"), mode: "a")
  RuleHistory.explain(root, "Added `X-ONE-003`.")
end

rule_changes.accepts("removed rule restored with a changelog entry", "X-ONE-003 was restored", argv: base) do |root|
  File.write(File.join(root, RuleHistory::DOCUMENT), RuleHistory.rule("003", "Third", "required"), mode: "a")
  RuleHistory.explain(root, "Restored `X-ONE-003`.")
end

rule_changes.accepts("next lifecycle step", "0 need human review", argv: base) do |root|
  RuleHistory.edit(root, "governance_status: draft", "governance_status: active")
end

rule_changes.rejects("lifecycle jump", "governance_status moved from draft to retired", argv: base) do |root|
  RuleHistory.edit(root, "governance_status: draft", "governance_status: retired")
end

verified = "type: standard\nverified: { by: \"human:someone\", at: \"2026-01-01T00:00:00Z\" }"
rule_changes.rejects("added human verification", "cannot confirm who recorded it", argv: base) do |root|
  RuleHistory.edit(root, "type: standard", verified)
end

rule_changes.accepts("added human verification stays visible once explained", "cannot confirm who recorded it", argv: base) do |root|
  RuleHistory.edit(root, "type: standard", verified)
  RuleHistory.explain(root, "Recorded review of `X-ONE`.")
end

rule_changes.rejects("changed verification time", "2026-02-02", argv: base) do |root|
  RuleHistory.edit(root, "type: standard", verified)
  RuleHistory.commit(root)
  RuleHistory.edit(root, "2026-01-01", "2026-02-02")
end

rule_changes.accepts("unchanged verification", "0 need human review", argv: base) do |root|
  RuleHistory.edit(root, "type: standard", verified)
  RuleHistory.commit(root)
end

# Work that lands on the base after a branch starts is not the branch's removal.
rule_changes.accepts("base that moved ahead", "0 need human review", argv: %w[--base main]) do |root|
  RuleHistory.git(root, "checkout", "--quiet", "-b", "topic")
  RuleHistory.git(root, "checkout", "--quiet", "main")
  File.write(File.join(root, RuleHistory::DOCUMENT), RuleHistory.rule("005", "Fifth", "required"), mode: "a")
  RuleHistory.commit(root)
  RuleHistory.git(root, "checkout", "--quiet", "topic")
end

# -- release gate ------------------------------------------------------------

# A clean release on the real catalog depends on the date, so
# test_standards_lib.rb covers it with an injected date.
suite.rejects("release gate requires a ready catalog", "release_status must be ready", argv: ["--release"]) do |root|
  TestSupport.edit_yaml(catalog(root)) { |document| document["release_status"] = "in-progress" }
end

exit([suite, rule_changes].map(&:run).all? ? Standards::EXIT_SUCCESS : Standards::EXIT_INVALID)
