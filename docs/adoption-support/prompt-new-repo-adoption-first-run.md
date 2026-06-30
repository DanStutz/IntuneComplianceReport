Please treat this first response as discovery and preflight only. Do not edit files, stage changes, commit, rename branches, merge/rebase/pull, change repository settings, install dependencies, run fixers/formatters, normalize line endings, build the PowerShell script(s) or module(s) into the repo, or otherwise start implementation yet.

The repository was created from `https://github.com/franklesniak/copilot-repo-template` using GitHub's **Use this template** flow. This is not an existing-repository template import.

The upstream template commit this repository was created from is `05ced0fa4600aaa0d81933ad0c508bb76c3df395` (`https://github.com/franklesniak/copilot-repo-template/commit/05ced0fa4600aaa0d81933ad0c508bb76c3df395`). Use this as the known upstream baseline SHA; you do not need to rediscover it, and you must not start an upstream sync to confirm it.

The task is to initialize and prune this template-derived repository so it can become a GitHub-hosted PowerShell module repository for the tool specified in:

`docs\spec\requirements.md`

Stop after the preflight report even if you believe no questions remain.

## Process Difficulty Log

Throughout this work, maintain a durable difficulty log in the repository root at:

`_ADOPTION-DIFFICULTIES.md`

This file is explicitly allowed even during discovery/preflight. It is the only file you may create or edit during preflight unless I separately authorize implementation. Do not stage or commit it during preflight.

Use the template's current adoption-difficulty journal guidance. Record every difficulty, friction point, uncertainty, tool limitation, validation failure, workaround, unexpected repository condition, user-decision dependency, and context-loss event.

If no difficulties occur, still create the file and state that explicitly.

If context compaction or another history transition occurs, immediately read `_ADOPTION-DIFFICULTIES.md`, `_TODO-repo-init.md` if present, `.template-sync/marker.yml` if present, and current repository state before continuing.

## Do Not Remove Prompts

Note: please do not remove any files in `docs\adoption-support`

## Template Documentation To Read

Before producing the preflight report, read the relevant current template documentation already present in this repository, including:

- `.github/copilot-instructions.md`
- `GETTING_STARTED_NEW_REPO.md`
- `TEMPLATE_UPDATE_PROCEDURE.md`
- `.template-sync/manifest.yml`
- `.template-sync/instruction-contracts.yml`
- Relevant `.github/instructions/*.instructions.md` files for files you inspect or expect to retain

Use `GETTING_STARTED_NEW_REPO.md` as the primary setup frame because this repository was created from the template. Use existing-repository guidance only where it still applies, such as structural convention assessment, protected-file handling, module pruning, and post-adoption issue drafting.

I do not believe that you should run the first-adoption materializer. This repository already contains the template files.

## Repository And Project Context

This repository should store tool specified in: `docs\spec\requirements.md`.

The spec already contains a prescriptive **Recommended Repository Layout** table (for example `src/IntuneComplianceReport/` with `IntuneComplianceReport.psd1`, `IntuneComplianceReport.psm1`, `Public/`, and `Private/`, plus Pester tests under `tests/PowerShell/`). Treat that table as the authoritative target layout. Do not re-derive, re-open, or propose alternatives to decisions the spec has already settled. During preflight, assess only the genuine open deltas the spec leaves unresolved, such as the fixture directory path and naming for mocked Microsoft Graph responses, and whether to keep, replace, or remove the template's existing PowerShell examples.

Do not embed private local paths, private planning-doc references, tenant identifiers, customer data, real device names, or credentials into committed repository files. Durable repository documentation must be self-contained using repository-local or public references.

## First-Initialization Preflight

Determine whether this repository has already recorded first-initialization state by checking for:

- `_TODO-repo-init.md`
- `_ADOPTION-DIFFICULTIES.md`
- `.template-sync/marker.yml`
- Any equivalent committed adoption or initialization note

Inspect the working tree and report tracked, untracked, and staged changes. Do not clean, revert, format, move, or normalize existing files during preflight.

Inspect the current branch, remotes, default branch evidence, existing CI, scripts, docs, issue/PR templates, security/conduct files, CODEOWNERS, agent instruction files, and retained language/tooling stacks.

Because this is a template-created repository, focus on:

- Placeholder replacement still needed
- Template-onboarding files that should probably be removed after initialization
- Optional language/tooling stacks that should be retained, pruned, or deferred
- Template sync support retention or removal
- Protected instruction-file edits that require explicit authorization
- Repository identity and durable docs for a PowerShell demo script repo

## Module Selection

Derive possible modules from the current `.template-sync/manifest.yml`; do not assume a stale module list.

Evaluate retained modules for a GitHub-hosted PowerShell module repository. Consider at least:

- `baseline`
- `agent-instructions`
- `github-platform`
- `github-actions`
- `github-templates`
- `template-sync-support`
- `markdown`
- `powershell`
- `json`
- `yaml`
- `schema`
- `python`
- `terraform`
- `git-lfs`
- `template-onboarding`
- Azure DevOps modules, only if there is a clear reason to retain them

Evaluate at least 10 distinct module-retention permutations. Do not collapse them into broad archetypes. Treat `json`, `yaml`, `schema`, `template-sync-support`, `github-platform`, `github-templates`, `python`, `terraform`, `git-lfs`, `template-onboarding`, and Azure DevOps modules as separate decision points, while respecting manifest-defined path ownership, `requires_all`, `requires_any`, compatibility groups, and cross-module dependencies.

For each permutation, state:

- Included modules
- Excluded modules
- Deferred modules, if any
- Major files or path families affected
- Validation commands implied
- Protected instruction-file edits likely required
- Main trade-offs

Include a sensitivity note for any module included only because of expected fixtures, repo configuration, or development tooling rather than because the project has source code in that stack. In particular, distinguish:

- Retaining strict JSON syntax checks for repository files or Graph fixtures
- Retaining the manifest `json` module and JSON authoring guidance
- Retaining the `schema` module and worked-example schema assets

Develop a defensible rubric and scoring table. Recommend the best module set, including modules to retain, remove during initialization, defer, or explicitly exclude.

Pay special attention to whether a PowerShell-only module repo should retain:

- PowerShell CI
- PSScriptAnalyzer settings
- Pester starter tests or examples
- Markdown tooling
- YAML tooling because GitHub Actions and config files are YAML
- JSON tooling for mocked Microsoft Graph fixtures and repo configuration
- Schema examples, if they are only template examples
- Python only as a development-tool runtime versus Python project source
- Terraform, likely excluded unless a real Terraform use exists
- Template-onboarding docs, likely removed after initialization
- Template-sync support, only if future syncs from the template are desired

Surface unknown modules, unmapped paths, cross-module dependencies, and contradictions for owner decision.

## Repository Structure Assessment

Assess structure for the intended PowerShell module repository. The spec's **Recommended Repository Layout** table is authoritative for source and test placement; the assessment below is for the deltas the spec does not settle, not for re-litigating the prescribed layout.

The `src/IntuneComplianceReport/` source layout and the `tests/PowerShell/` test location are settled by the spec and are not open questions. Focus the assessment on meaningful options such as:

- Where to put Graph fixtures: `tests/PowerShell/Fixtures/` or another conventional local fixture path
- Keep template PowerShell examples temporarily, replace them, or remove them
- Keep README concise and project-focused, with detailed demo/development notes in a separate doc if needed
- Retain or remove template onboarding files
- Retain or remove schema examples and Python package examples

Classify each structural change as exactly one of:

- Required for selected template modules
- Strongly recommended during initialization
- Recommended as a post-initialization follow-up
- Intentionally not recommended

Develop a rubric and scoring table for repository reorganization options. Recommend which structural changes belong in initialization and which should become follow-up work.

For recommended post-initialization work, draft GitHub Issue descriptions sized for a sophisticated coding agent. Each issue should include scope, non-goals, acceptance criteria, validation steps, and protected-file notes.

## Protected Files

Protected instruction files require explicit path-scoped owner authorization before create/edit/delete/rename/removal. This includes at least:

- `.github/copilot-instructions.md`
- `.github/instructions/*.instructions.md`
- `.cursor/rules/*.mdc`
- `.hermes.md`
- `AGENTS.md`
- `CLAUDE.md`
- `GEMINI.md`

Treat the current template procedure and manifest as authoritative if they define additional protected files.

Do not treat general permission to initialize the repository as permission to edit protected files.

Use `minimal-preservation` as the default adoption mode: preserve upstream wording and structure, substitute placeholders, remove complete delimited sections for unadopted modules, fix broken links, and record required local overrides.

If protected files need edits or removals, list each concrete path, proposed decision, adoption mode, scope, reason, and exact authorization question.

I intend to retain all agent files unless your preflight identifies a serious reason not to.

## Maintainer Decisions Already Provided

Use these answers. Do not re-ask unless implementation details remain genuinely ambiguous.

Q: Security for this public repo: enable GitHub private vulnerability reporting, publish a security email/contact, both, or defer?

A: The repository maintainers should be contacted privately via the contact information on their GitHub profile pages. Do not open a GitHub Issue for a security concern.

Q: What contact method should `CODE_OF_CONDUCT.md` list?

A: Contact the repository maintainers using the contact information on their public GitHub profiles.

Q: Should CODEOWNERS use `@franklesniak`, another user, or a team?

A: Use `@DanStutz` and `@franklesniak`

Q: Should adoption create a `triage` label, defer it to `_TODO-repo-init.md`, or omit it from templates?

A: Defer it to `_TODO-repo-init.md`; I will do it immediately post-implementation. Configure repository files as if this will be done.

Q: Enable GitHub Discussions, or leave disabled and keep discussion links disabled/commented?

A: I will enable GitHub Discussions. Note this as an immediate post-implementation follow-up in `_TODO-repo-init.md`. Configure repository files as if this will be done.

Q: Branch policy after CI exists: repository ruleset, classic branch protection, leave unchanged, or defer?

A: I will implement this after CI exists and the repository is fully initialized. Assume the modern GitHub repository ruleset approach unless current official GitHub documentation indicates otherwise. Include explicit web-interface instructions.

Q: Agent files: which of Copilot, Codex/AGENTS.md, Cursor, Claude, Hermes, Gemini should be retained?

A: All of them.

Q: Is github.com the correct host, with no GHES override?

A: Yes, GitHub.com.

Q: README ownership?

A: README should be locally tailored for this PowerShell module repository. Add only critical “need to know” development or adoption notes to `README.md`; place longer details in a separate document.

Q: License handling?

A: Keep MIT. Make copyright Danny Stutz and Frank Lesniak.

## GitHub Settings And Documentation

If GitHub settings are involved, verify current official GitHub documentation before recommending branch rulesets, default branch rename steps, Discussions, labels, or private vulnerability reporting configuration.

If GitHub settings cannot be safely queried or changed with available tooling, distinguish between:

- Known facts
- Unknown facts
- Decisions already provided above
- Manual follow-up actions to record in `_TODO-repo-init.md`

Do not change GitHub settings during preflight.

## Implementation Planning

Explain whether initialization should use direct pruning/customization of the template-created checkout, first-sync delta review, full reconciliation, or another mode supported by the current procedure.

Explain when and how the adoption ledger or sync-candidate report should be generated or reviewed before editing protected or template-derived governance files.

Identify validation commands that would apply to the selected modules. Include first-adoption working-tree checks if template-sync support is retained.

If newly retained validators surface existing repository debt, plan to classify each issue as:

- Template-derived cleanup
- Downstream-local script fix
- Deferred follow-up

Do not set or propose setting `template_sync.last_reviewed_template_commit` as durable completed state until the corresponding upstream commit has actually been reviewed through the selected process and initialization is finalized.

## Preflight Response Required

Your preflight response should include:

1. The template source/version evidence reviewed. The upstream baseline commit SHA is already provided above (`05ced0fa4600aaa0d81933ad0c508bb76c3df395`); confirm whether repository state is consistent with that baseline, and report any additional version evidence only if it is safely discoverable without starting an upstream sync.
2. A concise summary of this repository’s current state.
3. The module-selection options, rubric, scoring table, and recommendation.
4. Repository reorganization options, rubric, scoring table, and recommendation.
5. Structural-change classification: required, strongly recommended during initialization, post-initialization follow-up, or intentionally not recommended.
6. Draft GitHub Issue descriptions for recommended post-initialization work.
7. Protected-file candidates and exact authorization questions needed.
8. Manual GitHub settings or maintainer policy follow-ups that cannot be safely inferred.
9. Any direct questions I need to answer before implementation.
10. A proposed validation plan.
11. A proposed implementation sequence after I authorize scope.
12. A status note confirming `_ADOPTION-DIFFICULTIES.md` exists and summarizing difficulties recorded so far.

After I answer open questions and explicitly authorize implementation scope, proceed only within that authorized scope using explicit per-file decisions and preserving downstream customizations.

During implementation, continue updating `_ADOPTION-DIFFICULTIES.md` whenever a difficulty occurs. If implementation creates `_TODO-repo-init.md`, record manual follow-ups there with enough context for someone else to complete them.

Before your final implementation response, re-read `_ADOPTION-DIFFICULTIES.md`, add or update `## Final Difficulty Summary`, reconcile the log with validation results and current working tree, and summarize completed work, validation status, remaining manual follow-ups, and the location of the difficulty log.
