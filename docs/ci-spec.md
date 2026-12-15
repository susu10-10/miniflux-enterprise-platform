# CI Specification

Defines the security and quality gates enforced by `.github/workflows/ci.yml` before any change can merge into `main`.

## Workflow Defaults

- **Triggers:** `pull_request` (all branches targeting `main`) and `push` to `main`.
- **Top-level permissions:** `contents: read` (no job requests write scopes).
- **Supply-chain controls:**
  - Every third-party GitHub Action is pinned to a full 40-character commit SHA with its release tag in a comment (ADR-007).
  - Security CLIs (`actionlint`, `betterleaks`, `trivy`, `syft`) are downloaded at pinned release versions and verified against official SHA-256 checksums instead of unverified third-party wrapper actions.
  - Dependabot checks `github-actions` weekly to keep pinned SHAs current.

## Jobs

| Job | Trigger / Dependency | Runs | Fails When | Permissions |
| :--- | :--- | :--- | :--- | :--- |
| `lint` | `pull_request`, `push` (`main`) | `actionlint` on `.github/workflows/`; `terraform fmt -check -recursive` and `terraform validate` on `infrastructure/` | Any workflow lint error, unformatted Terraform, or invalid Terraform config | `contents: read` |
| `secrets` | `pull_request`, `push` (`main`) | Betterleaks (`v1.10.1`) on full Git history (`fetch-depth: 0`, `--redact`) | Any hardcoded secret finding anywhere in history | `contents: read` |
| `sast` | `pull_request`, `push` (`main`) | Semgrep on repo-owned code (`scripts/`, `.github/workflows/`, `kubernetes/`, `disaster-recovery/`) | Any `ERROR`-severity finding in repo-owned code | `contents: read` |
| `iac` | `pull_request`, `push` (`main`) | `trivy config` (`HIGH`/`CRITICAL`) and `checkov` on `infrastructure/`, `kubernetes/` (plus `testing/fixtures/` when present) | Any `HIGH` or `CRITICAL` Trivy finding or non-exempt Checkov finding without a documented exception | `contents: read` |
| `image` | `pull_request`, `push` (`main`) — `needs: [iac]` | Shallow-clones upstream `miniflux/v2` at pinned tag `2.3.6`, builds distroless image, scans with `trivy image --ignore-unfixed`, generates SPDX JSON SBOM with Syft, uploads artifact | Any fixable `CRITICAL` CVE in the built image | `contents: read` |
