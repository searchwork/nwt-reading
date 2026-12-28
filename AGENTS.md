# Project Instructions

## Context Pointers

- **Architecture**: Read `docs/architecture.md` for layer boundaries (Entities, Stories, Presentations, Repositories), dependency inversion (`IncompleteNotifier`), and code structure under `lib/src/`.
- **Flutter SDK Upgrades**: Read `docs/agents/flutter-upgrade.md` for the orphan `flutter-scaffold` branch and `git cherry-pick --no-commit` upgrade procedure.
- **Checks**: Run `./scripts/check.sh` (runs `flutter pub get`, `./scripts/gen_i10n.sh`, `dart format --set-exit-if-changed .`, `dart analyze --fatal-infos`, and `flutter test --coverage`).
- **Commits**: Use Conventional Commits (`<type>(<scope>): <subject>`). See `CONTRIBUTING.md`.
