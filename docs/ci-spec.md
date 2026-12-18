# CI Specification

This file describes the checks `.github/workflows/ci.yml` runs before any change can merge into `main`.

## Workflow Defaults

- **Triggers:** Runs on `pull_request` (any branch targeting `main`) and on `push` to `main`.
- **Concurrency:** Only cancels in-progress runs for `pull_request` events, never for pushes to `main`.
- **Top-level permissions:** `contents: read` (no job asks for write permissions).
- **Supply-chain rules:**
  - Every third-party GitHub Action is pinned to a 40-character commit SHA with its release tag in a comment.
  - Every `actions/checkout` step sets `persist-credentials: false`.
  - Security CLIs (`actionlint`, `betterleaks`, `trivy`, `syft`) are downloaded at pinned versions and checked against official SHA-256 checksums.
  - Python tools (`semgrep`, `checkov`) are installed with `pip install --require-hashes` from pinned lockfiles in `security/sast/` and `security/scanning/`.
  - Upstream Miniflux is checked against a pinned commit SHA after cloning tag `2.3.6`.
  - Dependabot checks `github-actions` and `terraform` weekly so pins stay up to date.

## Jobs

```mermaid
flowchart LR
    TRIG["PR to main / Push to main"] --> LINT["Lint (actionlint + terraform fmt/validate)"]
    TRIG --> SEC["Secrets (Betterleaks full history)"]
    TRIG --> SAST["SAST (Semgrep --require-hashes)"]
    TRIG --> IAC["IaC (Trivy + Checkov --require-hashes)"]
    IAC --> IMG["Image Build & Scan (pinned SHA + Trivy + Syft SBOM)"]
    LINT --> GATE["main Branch Protection (5/5 Required)"]
    SEC --> GATE
    SAST --> GATE
    IMG --> GATE
```

| Job | Trigger / Dependency | Runs | Fails When | Permissions |
| :--- | :--- | :--- | :--- | :--- |
| `lint` | `pull_request`, `push` (`main`) | `actionlint` on `.github/workflows/`; `terraform fmt -check -recursive` and `terraform validate` on `infrastructure/` | Any workflow lint error, unformatted Terraform, or invalid Terraform config | `contents: read` |
| `secrets` | `pull_request`, `push` (`main`) | Betterleaks (`v1.10.1`) over full Git history (`fetch-depth: 0`, `--redact`) | Any hardcoded secret found anywhere in Git history | `contents: read` |
| `sast` | `pull_request`, `push` (`main`) | Hash-verified Semgrep on repo-owned code (`scripts/`, `.github/workflows/`, `kubernetes/`, `disaster-recovery/`) | Any `ERROR` finding in repo-owned code | `contents: read` |
| `iac` | `pull_request`, `push` (`main`) | `trivy config` (`HIGH`/`CRITICAL`) and hash-verified `checkov` on `infrastructure/`, `kubernetes/` (plus `testing/fixtures/` when present) | Any `HIGH` or `CRITICAL` Trivy finding, or any Checkov finding without a documented exception | `contents: read` |
| `image` | `pull_request`, `push` (`main`) — `needs: [iac]` | Clones upstream `miniflux/v2` tag `2.3.6`, verifies its commit SHA, builds the distroless image, scans with `trivy image --ignore-unfixed`, builds an SPDX JSON SBOM with Syft, and uploads it | Commit SHA mismatch or any fixable `CRITICAL` CVE in the built image | `contents: read` |
