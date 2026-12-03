<div align="center">
  <a href="https://acits.ru/">
    <img src="assets/image/logo_native.png" alt="ACITS" width="360">
  </a>

  <p><strong>Read this in other languages</strong></p>
  <p>
    <a href="docs/zh/README.md">🇨🇳 中文</a> ·
    <a href="docs/hi/README.md">🇮🇳 हिन्दी</a> ·
    <a href="docs/es/README.md">🇪🇸 Español</a> ·
    <a href="docs/fr/README.md">🇫🇷 Français</a> ·
    <a href="docs/ar/README.md">🇸🇦 العربية</a> ·
    <a href="docs/ru/README.md">🇷🇺 Русский</a>
  </p>

  [![CI](https://github.com/aiserrock/acits-flutter/actions/workflows/ci.yml/badge.svg?event=pull_request)](https://github.com/aiserrock/acits-flutter/actions/workflows/ci.yml)
  [![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
  [![Dart](https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white)](https://dart.dev)
  [![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
  [![Telegram](https://img.shields.io/badge/Telegram-build_notifications-26A5E4?logo=telegram&logoColor=white)](https://t.me/acitsFlutterBuildNotifications)
</div>

# acits_flutter

Flutter mobile client for [acits.ru](https://acits.ru/) — free and open-source software for tracking animals inside an animal shelter.

Shelter staff and curators keep a live registry of the animals in their care: medical prescriptions, schedules, adoption applicants, documents and photos. The app ships in `dev` and `prod` flavors and talks to the ACITS backend over a single dio client behind a swappable OpenAPI generator.

## Tech stack

`flutter_bloc` (Cubit/Bloc) · `go_router` · `easy_localization` · `get_it` + `injectable` · **dio** with a `swagger_parser` ports-and-adapters API layer (no chopper) · `Result`/`Failure` domain boundary · Firebase · Patrol for e2e. Pinned to Flutter 3.50 / Dart 3.14 via [FVM](https://fvm.app). A [melos](https://melos.invertase.dev) workspace binds the root app to its packages and modules.

## Architecture

The codebase is a layered melos **workspace**: a thin root app plus versioned packages and feature modules. Dependencies point strictly downward; features never import each other.

```
acits_flutter/           # root app: entrypoints, AppTask startup, DI wiring, MaterialApp.router
├── packages/            # reserved for forks of external libs + truly generic reusable libs (currently empty)
└── modules/             # all project code
    ├── base/            #   foundation packages, one folder each:
    │   ├── util/        #     Result/Failure, AppTask, logging, platform ports
    │   ├── network/     #     dio client + interceptors
    │   ├── core/        #     domain/ (shared entities, repo ifaces) + api/ (ports, OUR DTOs, adapter)
    │   ├── navigation/  #     route constants (no feature imports)
    │   ├── localization/#     generated LocaleKeys
    │   ├── observability/ #   error reporting, analytics, data scrubbing
    │   └── di/          #     the getIt instance
    ├── ui_kit/          #   Material 3 tokens, breakpoints, AdaptiveScaffold, components
    ├── animals/ · …     #   feature packages (data / domain / presentation); animals is the reference slice
    ├── app_services/    #   services that bridge features: session, storage, DI registers
    └── shell/           #   screens that compose features, the router tree
```

The generated HTTP client lives **only** inside `core/lib/api/adapters/`, behind stable ports speaking our own DTOs — so swapping the generator (retrofit, openapi-generator, …) touches one package, not the app. See **[ARCHITECTURE.md](ARCHITECTURE.md)** for the full package DAG, the ports-and-adapters boundary, and the request flow.

## Quick start

```bash
git clone https://github.com/aiserrock/acits-flutter.git
cd acits-flutter
tool/bootstrap.sh                       # pinned SDK, Firebase config templates, pub get
fvm dart run build_runner build --delete-conflicting-outputs   # app DI / json / assets
melos genapi                            # API client (swagger_parser, isolated in modules/base/core)
fvm flutter run -t test/dev/main.dart --flavor dev
```

`melos genapi` is only needed when the OpenAPI spec changes — the generated client is committed. Common melos scripts: `genapi` (regenerate the API client), `gen` / `genone` (build_runner for the app or one package), `check-all` (format → strict analyze → test). Firebase config files are gitignored — copy the `*.example` templates first (see [CONTRIBUTING.md](CONTRIBUTING.md#project-setup)).

## Builds

CI runs on pull requests (lint, analyse, test with coverage, signed Android and iOS builds). A merge into `develop` does not repeat those checks, the pull request already passed them; it only rebuilds and redeploys the dev web app to GitHub Pages.

Store releases are built once and promoted: pushing a `release/*` branch uploads signed builds to the internal channels (Google Play internal track, TestFlight, RuStore moderation, Firebase App Distribution), and pushing a `v*` tag on that commit promotes them to production and publishes a [GitHub Release](https://github.com/aiserrock/acits-flutter/releases). See [doc/release.md](doc/release.md). A push to `develop` deploys the dev web build to **[GitHub Pages](https://aiserrock.github.io/acits-flutter/)**, and every CI run posts a build notification to the **[build notifications channel](https://t.me/acitsFlutterBuildNotifications)** on Telegram.

**[Live PWA](https://aiserrock.github.io/acits-flutter/)** — the `dev` web build, installable as a Progressive Web App.

## Documentation

- [Architecture](ARCHITECTURE.md) — package DAG, ports & adapters, request flow, Result/Failure, cross-platform strategy.
- [Contributing guide](CONTRIBUTING.md) — setup, project structure, codegen and add-a-feature / add-an-endpoint rituals, localization, testing, build and PR workflow.
- [Releasing](doc/release.md) — release branches, tags, the shared build number and every CI secret.
- [Gotchas](docs/GOTCHAS.md) — symptoms of skipping `genapi`/`build_runner` and other workspace pitfalls.
- [Security policy](SECURITY.md) — supported versions and how to report a vulnerability.
- [Code of conduct](CODE_OF_CONDUCT.md)

## Community

- [Discussions](https://github.com/aiserrock/acits-flutter/discussions) — questions, ideas, and general chat.
- [Issues](https://github.com/aiserrock/acits-flutter/issues) — bug reports and feature requests.
- [Build notifications](https://t.me/acitsFlutterBuildNotifications) on Telegram.

Contributions are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request.

## License

Released under the [MIT License](LICENSE).
