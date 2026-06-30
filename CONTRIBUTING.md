# Contributing to IntuneComplianceReport

Thank you for helping improve IntuneComplianceReport. This repository is a GitHub-hosted PowerShell module project with retained repository tooling for documentation, data-file validation, GitHub Actions, and template-sync support.

## Source of Truth

Read [`docs/spec/requirements.md`](docs/spec/requirements.md) before making product changes. If a project document conflicts with the specification, the specification wins.

## Development Setup

Clone the repository:

```bash
git clone https://github.com/franklesniak/IntuneComplianceReport.git
cd IntuneComplianceReport
```

Install Node.js dependencies for Markdown tooling:

```bash
npm install
```

Install pre-commit:

```bash
pip install pre-commit
pre-commit install
```

Python is required for retained repository tooling and template-sync helper scripts. It is not product source for this module. Use the Python command available on your system, such as `python`, `python3`, or `py -3`.

## Validation

Run the full retained hook set before committing:

```bash
pre-commit run --all-files
```

Run Markdown checks when documentation changes:

```bash
npm run lint:md
npm run lint:md:links
npm run lint:md:nested
```

Run PowerShell checks when PowerShell files change:

```powershell
Invoke-ScriptAnalyzer -Path .\src -Settings .\.github\linting\PSScriptAnalyzerSettings.psd1
Invoke-Pester -Path tests/ -Output Detailed
```

Run template-sync validation when `.template-sync/`, protected instruction files, retained template schemas, or module-retention state changes:

```bash
python .template-sync/scripts/validate_downstream_adoption.py --require-marker
python .template-sync/scripts/report_excluded_module_references.py
python -m pytest -m "not upstream_template_only"
```

## Standards

- Follow `.github/copilot-instructions.md`.
- Follow the applicable files under `.github/instructions/`.
- Do not commit secrets, credentials, tenant identifiers, customer data, real device names, or production connection strings.
- Treat Microsoft Graph responses, report inputs, and fixture data as untrusted.
- Add or update Pester tests for PowerShell behavior.
- Keep documentation aligned with the specification and implementation.

## Pull Requests

Before opening a pull request:

- Confirm `pre-commit run --all-files` passes.
- Confirm relevant targeted checks pass.
- Include tests for behavior changes.
- Update documentation when user-visible behavior changes.
- Keep protected instruction-file changes within maintainer-authorized scope.

## Security Reports

Do not open a public issue for security concerns. Contact the repository maintainers privately using the contact information on their public GitHub profile pages.

## License

By contributing, you agree that your contributions are licensed under the MIT License.
