# SEC-007 — Security CI Pipeline Red/Green Proof

- **Experiment ID:** SEC-007
- **Date (UTC):** 2026-12-15
- **Environment:** GitHub Actions (`ubuntu-24.04`), `.github/workflows/ci.yml` (`Security CI Check`), `main` branch protection requiring all 5 checks
- **Objective:** Prove the CI security pipeline turns red for the exact planted reasons on bad input (blocking merge to `main`), passes green on clean changes, pins every third-party action to a verified 40-char commit SHA, and produces an SPDX JSON SBOM for Miniflux `2.3.6`.
- **Hypothesis:** A throwaway PR (`test/ci-fail`) containing an unformatted Terraform file, a fake high-entropy password (`--no-verify`), a privileged pod with no limits, and an open port-22 AWS security group causes `Lint`, `Secrets`, and `IaC` to fail and blocks merge; a clean PR (`ci-security-pipeline`) passes all 5 jobs and uploads `miniflux-2.3.6.spdx.json`.
- **Test:**
  1. Verified all 4 third-party action SHAs with `gh release verify` (`4/4` exact, `0` mismatches — F5).
  2. Merged clean PR #19 (`ci-security-pipeline`) after all 5 jobs passed green and saved `security/sbom/miniflux-2.3.6.spdx.json`.
  3. Enabled required status checks on `main` (`Lint`, `Secrets`, `SAST`, `IaC`, `Image Build and Scan`).
  4. Opened throwaway PR #20 (`test/ci-fail`) with planted bad fixtures in `testing/fixtures/bad/` + unformatted `outputs.tf`, verified failures and blocked merge, then closed PR #20 without merging and deleted the branch.
- **Expected:** Clean PR #19 = 5/5 green; Bad PR #20 = 3+ required jobs red (`Lint`, `Secrets`, `IaC`), `Image Build and Scan` skipped, merge refused.
- **Actual:** PASS — PR #19 passed 5/5 jobs and uploaded SPDX SBOM; PR #20 failed 3 required jobs (`Lint`, `Secrets`, `IaC`), skipped `Image Build and Scan`, and `main` refused merge.
- **Analysis:** Combining SHA-pinned GitHub Actions, checksum-verified security CLIs, `permissions: contents: read`, documented Checkov exceptions (`docs/security-exceptions.md`), and required status checks on `main` catches formatting drift, leaked secrets, and IaC/Kubernetes misconfigurations before code ever reaches production.
- **Remediation:** Closed PR #20 unmerged and deleted `test/ci-fail` so planted fixtures never reached `main`.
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
