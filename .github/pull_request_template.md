## Description

Describe the change and why it is needed.

## Type of Change

- [ ] Bug fix
- [ ] New feature
- [ ] Breaking change
- [ ] Documentation update
- [ ] Configuration or tooling change
- [ ] Template-sync or adoption maintenance

## Checklist

- [ ] I read [`CONTRIBUTING.md`](https://github.com/franklesniak/IntuneComplianceReport/blob/HEAD/CONTRIBUTING.md).
- [ ] I followed `.github/copilot-instructions.md` and any applicable `.github/instructions/*` guidance.
- [ ] I checked `docs/spec/requirements.md` for product behavior changes.
- [ ] No secrets, credentials, tenant identifiers, customer data, real device names, or production connection strings were committed.
- [ ] I added or updated tests where appropriate.
- [ ] I updated documentation where user-visible behavior changed.
- [ ] `pre-commit run --all-files` passes locally, or the reason it could not be run is documented below.

## Targeted Validation

- [ ] PowerShell: `Invoke-Pester -Path tests/ -Output Detailed`
- [ ] Markdown: `npm run lint:md`
- [ ] Markdown links: `npm run lint:md:links`
- [ ] Nested Markdown examples: `npm run lint:md:nested`
- [ ] Template-sync: `python .template-sync/scripts/validate_downstream_adoption.py --require-marker`
- [ ] GitHub Actions: `pre-commit run actionlint --all-files`

## Additional Notes

Add reviewer notes, validation gaps, or follow-up work.

## Related Issues

Closes #
