# Use CI-Derived Monotonic Build Numbers for Store Deployments

CI store deployments override Flutter's `--build-number` with `1000000 + GITHUB_RUN_NUMBER` instead of using the static build number in `pubspec.yaml`.

Google Play rejects any uploaded AAB whose `versionCode` is less than or equal to any previously uploaded build across all tracks, and App Store Connect requires unique `CFBundleVersion` values per marketing version. Because `cd.yml` deploys every push to `main` (Google Play `internal` and Apple TestFlight) as well as `vX.Y.Z` release tags (Google Play `production`), a static build number in `pubspec.yaml` would collide on consecutive `main` pushes and when tagging a commit already pushed to `main`. Adding the `1000000` offset guarantees headroom above historically `MMmmpp`-encoded `pubspec.yaml` build numbers (up to `99.99.99` = `999999`), while `GITHUB_RUN_NUMBER` strictly increases on every workflow run—including when a tag triggers a run on the same commit as `main`.

## Considered Options

- **Use `pubspec.yaml` build numbers directly**: Rejected because it requires manually bumping `+build` on every `main` commit and still collides when a `vX.Y.Z` tag targets the latest `main` commit.
- **Promote `internal` to `production` via custom Play API script**: Rejected because it adds custom API scripting beyond `r0adkll/upload-google-play` and assumes every tagged commit was already uploaded to `internal`.

## Consequences

- Once a build with `versionCode >= 1000001` is uploaded to Google Play, the minimum accepted `versionCode` can never be lowered back to `pubspec.yaml`'s `MMmmpp` range.
- `pubspec.yaml`'s `+build` suffix remains untouched for local development builds, while CI-published builds always carry `1000000 + GITHUB_RUN_NUMBER`.
