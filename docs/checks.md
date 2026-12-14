# Checks that must pass before a build

`.github/workflows/tests.yml` runs a gate before it builds anything. `Package
tests` and `App tests` both declare `needs: [checks, dependencies]`, so a failing
check stops the run before a compiler is started.

| Job | What it proves | Fails on |
| --- | --- | --- |
| `checks` → Lint the changed Swift files | New and edited Swift matches `.swift-format` | Any swift-format finding in a file the change touches |
| `checks` → Lint the workflow files | The Actions YAML is valid | actionlint finding |
| `checks` → Scan the history for secrets | No credentials in any commit | Any gitleaks finding |
| `checks` → Scan dependencies for known vulnerabilities | Locked dependencies have no known advisory | Any OSV match in a `Package.resolved` |
| `checks` → Validate property lists and entitlements | `Info.plist` and `Routewell.entitlements` parse | `plutil -lint` failure |
| `checks` → Validate the Xcode project | `Routewell.xcodeproj` opens | `xcodebuild -list` failure |
| `dependencies` → Dependency review (PRs) | The PR adds no vulnerable dependency | advisory of moderate or worse severity |
| `build` → Build app zip | The gate and both test jobs passed, and a Release app was produced, signed, and zipped | any earlier failure, unsigned bundle, missing `.app` |

## Running them locally

```bash
# Quality — the same files CI lints (everything changed against main).
git diff --name-only --diff-filter=AMR origin/main...HEAD -- '*.swift' \
  | xargs swift format lint --strict --configuration .swift-format
swift format format -i --configuration .swift-format <files>   # write the fixes

# Workflows.
brew install actionlint && actionlint

# Secrets, whole history.
brew install gitleaks && gitleaks git --redact --no-banner

# Dependencies (nothing to scan until a Package.resolved exists).
brew install osv-scanner && osv-scanner scan source --recursive .

# Property lists and the project.
plutil -lint $(git ls-files '*.plist' '*.entitlements')
xcodebuild -list -project Routewell.xcodeproj
```

## Why the format check is scoped to changed files

The tree predates `swift-format`: linting all of it fails on code nobody is
touching, which would block every PR for unrelated reasons. The gate therefore
covers the Swift files a change touches. **A file you touch must be fully
formatted** — the rule is per file, not per line — so run

```bash
swift format format -i --configuration .swift-format <the files you changed>
```

before pushing. Formatting that arrives with an unrelated fix is expected and
reviewed as such.

## Prerequisites on the repository

`Dependency review` needs the repository's dependency graph: enable Dependabot
alerts in Settings → Code security and analysis once per fork, or the action
stops with "Dependency review is not supported on this repository".

`actionlint.yaml` lives in `.github/` — the only place actionlint reads it — and
lists `xcode-27`, the custom runner image the builds use; add any new runner
label there or the workflow lint fails.

`.gitleaks.toml` extends the default rules and allowlists two SSH test files
whose fixtures are deliberately fake key material.


## The app zip

`build` needs `[checks, dependencies, package, app]`, so the zip only exists
when every gate and both test suites have passed. It builds the `Routewell`
scheme in Release for both architectures, ad-hoc signs it with the sandbox
entitlements minus the Keychain group, verifies the signature with
`codesign --verify --deep --strict`, then writes

```
Routewell-<version>-<build>-<sha>.zip
Routewell-<version>-<build>-<sha>.zip.sha256
```

to the run's artifacts (`Routewell-app-<full sha>`, kept 30 days). `ditto -c -k`
is used rather than `zip`, because `zip` drops resource forks and the bundle's
permissions, which breaks the signature.

Pushing a `v*` tag publishes the same two files as a GitHub release, so a
download does not expire: `git tag v0.1.0 && git push origin v0.1.0`. A tag
whose name contains `beta` (for example `v0.20.6.beta`) is published as a
pre-release, so it is not offered as Latest.

The app is ad-hoc signed: it is not notarized, so a download carries the
quarantine flag. On the Mac that unzips it:

```bash
xattr -dr com.apple.quarantine Routewell.app
open Routewell.app
```

Releasing properly needs a Developer ID certificate and `notarytool`; the job
is the place to add that once the team and profile exist.

## Adding a dependency

1. Add it in `RoutewellKit/Package.swift` (or the Xcode project) and resolve, so
   `Package.resolved` is committed.
2. `osv-scanner` will scan it on the next run, and `Dependency review` will
   compare it against the base branch.
3. `.github/dependabot.yml` opens weekly update PRs for Swift packages and for
   the actions used in `.github/workflows`.
