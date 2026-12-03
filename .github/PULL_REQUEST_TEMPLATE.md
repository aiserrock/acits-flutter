## Description

<!-- Describe what this PR does and why. -->

## Related Issue

Closes #

## Type of change

- [ ] Bug fix
- [ ] New feature
- [ ] Breaking change
- [ ] Documentation
- [ ] Refactor
- [ ] Chore

## Checklist

- [ ] Branched from and targeting `develop` (not `main`)
- [ ] `fvm dart run melos run format` run (line length 120, generated files excluded)
- [ ] `fvm dart run melos run check-all` passes (format check, strict analysis, package graph, tests of the app and every package)
- [ ] Regenerated code via `fvm dart run build_runner build --delete-conflicting-outputs` if I changed injectable/JsonSerializable annotations; `melos genapi` if the OpenAPI spec changed
- [ ] Added/updated l10n strings in **both** `assets/translations/en.json` and `assets/translations/ru.json` and regenerated `LocaleKeys` via `fvm dart run melos run l10n` (no hardcoded UI strings)
- [ ] No secrets committed (Firebase configs, keystore/key.properties, Charles `.pem` certs stay gitignored; only `*.example` templates are tracked)
- [ ] Self-reviewed my code

## Screenshots (if UI)

<!-- Add before/after screenshots or screen recordings for UI changes. -->
