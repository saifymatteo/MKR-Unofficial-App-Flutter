# Pin Flutter in mise.toml, below the latest stable

Flutter is pinned in `mise.toml`, and CI reads the version from that file, so local builds and CI always match. The pin stays on the last stable release before the newest one: new Flutter stables often break things, so we upgrade only after they settle. Do not bump to the newest stable without a reason, and check packages that need it (Dependabot ignores them).
