# Jarsight APK scan action

Scan an Android app in your GitHub Actions workflow with
[Jarsight](https://jarsight.dev), the open source APK scanner. It reports:

- the libraries and versions inside the app, and their known vulnerabilities;
- insecure manifest settings;
- hard-coded secrets;
- tracking SDKs.

The results show up in the repository's **Security → Code scanning** tab.
Optionally, the build fails when findings reach a chosen severity, and the
action writes a CycloneDX SBOM.

> [!WARNING]
> Jarsight is in **alpha**: expect false positives and missed libraries.
> Please [report them](https://github.com/jarsight/jarsight/issues/new/choose).

## Usage

```yaml
name: jarsight

on:
  push:
    branches: [main]
  pull_request:

permissions:
  contents: read

jobs:
  scan:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      security-events: write # upload to code scanning
    steps:
      - uses: actions/checkout@v7

      # ... build your app, for example:
      # - run: ./gradlew assembleRelease

      - uses: jarsight/action@v1
        with:
          app: app/build/outputs/apk/release/app-release.apk
          fail-on: high
          sbom-file: jarsight.cdx.json
```

Code scanning is free for public repositories. Private repositories need
GitHub Advanced Security; without it, set `upload-sarif: "false"` and keep
the report as a build artifact instead:

```yaml
      - uses: jarsight/action@v1
        with:
          app: app-release.apk
          upload-sarif: "false"
      - uses: actions/upload-artifact@v7
        with:
          name: jarsight
          path: jarsight.sarif
```

## App bundles and obfuscated builds

Scan the Android App Bundle you upload to Google Play, or the release APK
with the R8 mapping of the same build, so that classes renamed by
obfuscation are recognized (app bundles carry their mapping):

```yaml
      # - run: ./gradlew bundleRelease
      - uses: jarsight/action@v1
        with:
          app: app/build/outputs/bundle/release/app-release.aab

      # or, for an APK:
      # - run: ./gradlew assembleRelease
      - uses: jarsight/action@v1
        with:
          app: app/build/outputs/apk/release/app-release.apk
          mapping: app/build/outputs/mapping/release/mapping.txt
```

## Inputs

| Input | Default | Description |
|---|---|---|
| `app` | (required) | Path to the APK or Android App Bundle (`.aab`) to scan. |
| `version` | the latest version tested with this action | Jarsight version to install, such as `0.1.0-alpha.1`. |
| `severity` | `unknown` | Minimum severity written to the reports: `unknown`, `low`, `medium`, `high`, `critical`. |
| `fail-on` | (empty) | Fail the step when findings at or above this severity are found. Empty never fails. |
| `offline` | `false` | Skip the online vulnerability lookup. Nothing leaves the runner; JavaScript libraries are still checked with built-in data. |
| `ignore-rule` | (empty) | Rule or vulnerability IDs to leave out, separated by commas or new lines (e.g. `JRS-MANIFEST-002, GHSA-xxxx-xxxx-xxxx`). |
| `mapping` | (empty) | The build's R8/ProGuard mapping file, such as `app/build/outputs/mapping/release/mapping.txt`, to recognize classes renamed by obfuscation. It must belong to the same build: Jarsight checks the R8 map ID and fails otherwise. App bundles carry their own mapping. Needs Jarsight 0.1.0-alpha.4 or later. |
| `sarif-file` | `jarsight.sarif` | Where to write the SARIF report. |
| `upload-sarif` | `true` | Upload the SARIF report to code scanning. Needs `security-events: write`. |
| `sarif-category` | `jarsight` | Code scanning category. Use one per app when scanning several apps in one repository. |
| `sbom-file` | (empty) | If set, also write a CycloneDX 1.6 SBOM there (for OWASP Dependency-Track and similar tools). |
| `verify-attestation` | `true` | Verify the build provenance of the downloaded binary with the GitHub CLI. |
| `token` | `github.token` | Token used to verify the attestation. |

## Outputs

| Output | Description |
|---|---|
| `sarif-file` | Path of the SARIF report. |
| `sbom-file` | Path of the CycloneDX SBOM, if requested. |
| `failed` | `true` if findings reached the `fail-on` severity. |

## How it works

1. Downloads the Jarsight release for the runner (Linux, macOS or Windows; x64
   or ARM64) from [GitHub Releases](https://github.com/jarsight/jarsight/releases).
2. Checks the archive against the published SHA-256 checksums and verifies
   its [build provenance attestation](https://docs.github.com/actions/security-for-github-actions/using-artifact-attestations),
   which proves it was built by Jarsight's release workflow.
3. Scans the app. The table goes to the job log; the SARIF report and the
   SBOM are written to files.
4. Uploads the SARIF report to code scanning, then fails the step if
   `fail-on` was reached, so the findings are visible either way.

The app never leaves the runner. Unless `offline` is set, the only network
request sends the names and versions of the open source libraries found to
[OSV.dev](https://osv.dev).

For the strongest supply-chain guarantees, pin the action to a full commit
SHA instead of `@v1`; Dependabot can keep it up to date.

## License

Apache License 2.0. Jarsight's reports include data from third parties under
their own licenses; see the
[Jarsight README](https://github.com/jarsight/jarsight#data-sources-and-attribution).
