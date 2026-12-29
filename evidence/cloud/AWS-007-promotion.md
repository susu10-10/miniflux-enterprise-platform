# AWS-007: End-to-End GitOps Image Promotion (`dev -> staging -> prod`)

- **Experiment ID:** AWS-007
- **Objective:** To promote an identical Cosign-signed ECR image digest from `aws-dev` to `aws-staging` and then to `aws-prod` through `.github/workflows/promote.yml`, enforcing the `prod` GitHub Environment manual reviewer approval and 1-minute wait timer, with zero manual digest edits and zero auto-sync on `prod` (ADR-004).
- **Hypothesis:** Running `promote.yml` updates only the target overlay's `kustomization.yaml` digest via an automated pull request, blocks `prod` behind the required reviewer and wait timer, and converges all three AWS overlays onto the exact same immutable digest.
- **Environment:** Repository `susu10-10/miniflux-enterprise-platform` (`main`), GitHub Environments `staging` and `prod` (`wait_timer = 1` min, required reviewer `susu10-10`), signed image digest `sha256:36d2118a2e7993a9c87f3ef58105fb18061bcf3b45b7ed11a1d822cbbb698937`, date `2026-12-29`.
- **Test:**
  1. Triggered `.github/workflows/promote.yml` with `from_env=dev`, `to_env=staging` (run `52608590671`).
  2. Reviewed and merged the resulting pull request (PR #87).
  3. Triggered `.github/workflows/promote.yml` with `from_env=staging`, `to_env=prod` (run `52612071817`).
  4. Confirmed run `52612071817` entered `status: waiting` on the `prod` environment gate, approved it, waited for the 1-minute timer and PR creation, and merged PR #91.
  5. Verified digest parity across `kubernetes/overlays/aws-{dev,staging,prod}/kustomization.yaml`.
- **Expected Result:** Both promotions succeed with auditable PR history, the `prod` workflow pauses until manual approval and wait timer complete, and all three overlays pin the exact same `sha256` digest.
- **Actual Result (PASS):**
  - Timeline and lead-time table (UTC):

    | Stage | Workflow Run / PR | Started (UTC) | Completed / Merged (UTC) | Elapsed |
    | --- | --- | --- | --- | --- |
    | `dev -> staging` workflow | Run `52608590671` | `2026-12-29T20:36:10Z` | `2026-12-29T20:36:25Z` | `15s` |
    | `dev -> staging` PR merge | PR #87 | `2026-12-29T20:36:20Z` | `2026-12-29T20:55:09Z` | `18m 49s` |
    | `staging -> prod` gate + workflow | Run `52612071817` | `2026-12-29T20:56:20Z` | `2026-12-29T21:12:17Z` | `15m 57s` (paused `waiting` for reviewer + 1m timer) |
    | `staging -> prod` PR merge | PR #91 | `2026-12-29T21:12:12Z` | `2026-12-29T21:22:27Z` | `10m 15s` |
    | **End-to-end `dev -> prod` lead time** | `52608590671` -> PR #91 | `2026-12-29T20:36:10Z` | `2026-12-29T21:22:27Z` | **`46m 17s`** (mostly human review time; automation itself took `< 30s`) |

  - Final overlay digest parity check (`grep -rn "digest:" kubernetes/overlays/aws-*/kustomization.yaml`):
    ```text
    kubernetes/overlays/aws-dev/kustomization.yaml:29:    digest: sha256:36d2118a2e7993a9c87f3ef58105fb18061bcf3b45b7ed11a1d822cbbb698937
    kubernetes/overlays/aws-prod/kustomization.yaml:29:    digest: sha256:36d2118a2e7993a9c87f3ef58105fb18061bcf3b45b7ed11a1d822cbbb698937
    kubernetes/overlays/aws-staging/kustomization.yaml:29:    digest: sha256:36d2118a2e7993a9c87f3ef58105fb18061bcf3b45b7ed11a1d822cbbb698937
    ```
- **Analysis:** One artifact built and signed once in ECR moved cleanly across `dev`, `staging`, and `prod` without rebuilding or touching `latest` tags. The `prod` GitHub Environment held run `52612071817` in `waiting` until explicit reviewer approval plus the wait timer, and `kubernetes/argocd/miniflux-prod.yaml` keeps Argo CD auto-sync disabled so production sync stays manual per ADR-004. Note: PRs created with the default `GITHUB_TOKEN` do not auto-trigger `pull_request` CI workflows by GitHub security design; in a larger team setup, a GitHub App token would be used if automatic PR checks are required on promotion PRs.
- **Remediation:** None required for Phase 2.
- **Retest:** 2026-12-29 (PR #87 and PR #91 merged to `main`).
