# SEC-007 — Security CI Pipeline Red/Green Proof

- **Experiment ID:** SEC-007
- **Date (UTC):** 2026-12-15
- **Environment:** GitHub Actions (`ubuntu-24.04`), `.github/workflows/ci.yml` (`Security CI Check`), `main` branch protection requiring all 5 checks
- **Objective:** To prove the CI security pipeline turns red for the right reasons on bad input and blocks merges to `main`. It should pass green on clean changes, pin every third-party action to a verified 40-char commit SHA, and generate an SPDX JSON SBOM for Miniflux `2.3.6`.
- **Hypothesis:** A throwaway PR (`test/ci-fail`) with unformatted Terraform, a fake secret (`--no-verify`), a privileged pod with no limits, and an open port-22 AWS security group should fail `Lint`, `Secrets`, and `IaC` and block the merge. A clean PR (`ci-security-pipeline`) should pass all 5 jobs and upload `miniflux-2.3.6.spdx.json`.
- **Test:**
  1. Checked all 4 third-party action SHAs with `gh release verify` (`4/4` matched, `0` wrong).
  2. Merged clean PR #19 (`ci-security-pipeline`) after all 5 jobs went green and saved `security/sbom/miniflux-2.3.6.spdx.json`.
  3. Required all 5 status checks on `main` (`Lint`, `Secrets`, `SAST`, `IaC`, `Image Build and Scan`).
  4. Opened throwaway PR #20 (`test/ci-fail`) with bad test fixtures in `testing/fixtures/bad/` and unformatted `outputs.tf`, confirmed the right jobs failed and blocked merging, then closed PR #20 without merging and deleted the branch.
- **Expected:** Clean PR #19 passes 5/5 jobs. Bad PR #20 fails `Lint`, `Secrets`, and `IaC`, skips `Image Build and Scan`, and refuses merge.
- **Actual:** PASS — PR #19 went 5/5 green and uploaded the SPDX SBOM. PR #20 failed `Lint`, `Secrets`, and `IaC`, skipped `Image Build and Scan`, and `main` blocked the merge.
- **Analysis:** Pinning actions by commit SHA, verifying CLI downloads by SHA-256, setting `permissions: contents: read`, documenting Checkov exceptions in `docs/security-exceptions.md`, and requiring all 5 checks on `main` stops formatting mistakes, leaked secrets, and insecure manifests before merge.
- **Remediation:** Closed PR #20 without merging and deleted `test/ci-fail` so none of the bad fixtures reached `main`.
- **Retest:** N/A (passed on first red/green verification)

## Evidence

- **Green PR #19 (`ci-security-pipeline` → `main`, merged):** `https://github.com/susu10-10/miniflux-enterprise-platform/actions/runs/49645088091`
  - `Lint` (5s) ✅ | `Secrets` (12s) ✅ | `SAST` (16s) ✅ | `IaC` (39s) ✅ | `Image Build and Scan` (1m10s) ✅
  - Artifact saved: `security/sbom/miniflux-2.3.6.spdx.json`
- **Red PR #20 (`test/ci-fail` → `main`, closed unmerged & deleted):** `https://github.com/susu10-10/miniflux-enterprise-platform/actions/runs/49662708417`
  - `Lint` (12s) ❌ — caught unformatted `infrastructure/modules/tags/outputs.tf`
  - `Secrets` (9s) ❌ — Betterleaks caught planted fake secret in `testing/fixtures/bad/keys.txt`
  - `IaC` (12s) ❌ — Trivy & Checkov caught privileged pod (`test-pod.yaml`) + `0.0.0.0/0:22` SG (`open-sg.tf`)
  - `Image Build and Scan` ⏭️ — skipped because `needs: [iac]` failed
  - `SAST` (18s) ✅ — repo-owned code remained clean
  - `main` branch protection: **Required checks failing — merge blocked**

![SEC-007-ci-red](SEC-007-ci-red.png)

```text
$ grep -n 'uses:' .github/workflows/ci.yml
30:        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
49:        uses: hashicorp/setup-terraform@dfe3c3f87815947d99a8997f908cb6525fc44e9e # v4.0.1
75:        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
99:        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
119:        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
172:        uses: docker/setup-buildx-action@f87e5991a6d7451dcb8d9637bfbc97413f497069 # v4.4.1
222:        uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
```
