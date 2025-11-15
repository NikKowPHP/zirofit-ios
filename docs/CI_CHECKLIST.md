# CI / Deployment Checklist

This repository ships with two key GitHub Actions workflows (`ci.yml` and `testflight.yml`) plus the Fastlane lanes defined in `fastlane/Fastfile`. Use the following checklist before merging or shipping a build:

## Local smoke tests
1. `bundle install` (first run only).
2. `bundle exec fastlane test` – runs unit + UI tests and SwiftLint. Fails quickly if the simulator or code signing is misconfigured.
3. `xcodebuild -scheme ZiroFit -destination 'platform=iOS Simulator,name=iPhone 15' test` – optional manual invocation for local debugging.

## GitHub Actions
1. **Pull Requests**: `ci.yml` automatically runs on pushes/PRs. It lints, builds, and runs the same Fastlane `test` lane. Ensure the badge is green before merging.
2. **Beta Builds**: `testflight.yml` consumes Fastlane’s `beta` lane. Trigger it manually (Actions tab → *Run workflow*) or push a tag matching `beta/*`.
3. Secrets required:
   - `APP_STORE_CONNECT_API_KEY`
   - `MATCH_PASSWORD`
   - `FASTLANE_SESSION` (if using manual two-factor auth)
   - `SUPABASE_URL` / `SUPABASE_ANON_KEY` for end-to-end smoke tests

## Fastlane Lanes
- `fastlane test` – executes unit & UI tests plus SwiftLint formatting checks.
- `fastlane beta` – builds, signs and uploads to TestFlight. Requires the above secrets.
- `fastlane release` – App Store submission, screenshots (via `snapshot`) and metadata upload.

## Post-build QA
1. Install the TestFlight build on at least two devices (small + large screen).
2. Run through the `docs/TESTING_GUIDE.md` manual scenarios (auth, offline client creation, workout logging, sync indicator).
3. Capture screenshots with `fastlane snapshot` for App Store assets; confirm they match the latest UI polish.

Keeping this checklist up-to-date ensures we can exercise the CI/CD pipeline quickly and reliably ahead of every release.

