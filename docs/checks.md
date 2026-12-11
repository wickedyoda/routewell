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
covers the Swift files a change touches, so new code is clean while the rest of
the tree is reformatted deliberately, not by attrition.

## Adding a dependency

1. Add it in `RoutewellKit/Package.swift` (or the Xcode project) and resolve, so
   `Package.resolved` is committed.
2. `osv-scanner` will scan it on the next run, and `Dependency review` will
   compare it against the base branch.
3. `.github/dependabot.yml` opens weekly update PRs for Swift packages and for
   the actions used in `.github/workflows`.
