# Build once on a tag; deploy by publishing the draft release

Only a pushed version tag (`v*`) builds. `build.yml` builds web, APK, AAB and Windows once, deploys web to a Cloudflare preview, and attaches all files to a draft GitHub Release. Publishing the draft runs `deploy.yml`, which ships those same files without a rebuild: web to Cloudflare production, and the AAB straight to the Google Play production track. There is no manual run and no deploy from a branch, so a test run can never reach production. Play skips the internal track because web has no staging either.

## Consequences

- Publish the draft by hand. A release that CI creates with the default token does not start other workflows.
- To drop a bad build, delete the draft release and its tag.
