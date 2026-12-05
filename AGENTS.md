# AGENTS.md

MKR Unofficial: a fan-made Flutter player for MyKampus Radio on Android, web, Windows, macOS, Linux and iOS.

## Commands

- Flutter is pinned in `mise.toml`. Run Flutter through mise: `mise exec -- flutter <cmd>`.
- Check before every commit: `mise exec -- flutter analyze`, then `mise exec -- flutter test`.
- Android builds need the SDK and NDK at `$ANDROID_HOME`. A debug APK installs beside the Play app (docs/adr/0004).
- Release: follow the steps in `README.md`. Never deploy from a branch; only a pushed version tag builds (docs/adr/0005).

## Agent skills

### Issue tracker

Issues live in GitHub Issues for saifymatteo/MKR-Unofficial-App-Flutter, through the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
