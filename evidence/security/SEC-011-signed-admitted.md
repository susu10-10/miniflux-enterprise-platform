# SEC-011: Signed ECR Image, SBOM Attestation, and Kyverno Admission via Argo CD

- **Experiment ID:** SEC-011
- **Objective:** To prove Miniflux is built once in CI, scanned for `CRITICAL` vulnerabilities, signed keylessly with Cosign + SPDX SBOM attestation, pinned by `@sha256:` digest in Git, verified at admission by Kyverno using EKS Pod Identity against private ECR, and synced healthy by Argo CD.
- **Hypothesis:** Only the signed ECR digest built by `release-image.yml@refs/heads/main` is admitted into `miniflux` by Kyverno `verify-ecr-cosign-signature`, and Argo CD brings `miniflux-dev` to `Synced` and `Healthy`.
- **Environment:** GitHub Actions (`release-image.yml` run `51164515219`), private AWS ECR (`miniflux`, immutable tags, scan-on-push), EKS `miniflux-dev` (`1.36`, `us-east-1`), Kyverno `3.10.0`, Argo CD `10.20.12`, date `2026-12-23` (build/sign) and `2026-12-29` (live EKS admission).
- **Test:**
  1. Ran `.github/workflows/release-image.yml` on `main` (run `51164515219`): cloned Miniflux `2.3.6` at pinned commit `a5ff7e7430ac37b1586fc1497ce640cf74ac258c`, ran Trivy (`CRITICAL`), generated SPDX-2.3 SBOM (`47` packages) with Syft `1.57.2`, pushed `<AWS_ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/miniflux:2.3.6-1fcffa3-1` via `/ci/gha-ecr-push`, signed and attested keylessly with Cosign `3.1.7`, and opened PR #65 pinning the `@sha256:` digest in `kubernetes/overlays/aws-dev/kustomization.yaml`.
  2. Manually verified the OCI signature bundle and SPDX SBOM attestation with `cosign verify` and `cosign verify-attestation`.
  3. Installed Kyverno `3.10.0` (with EKS Pod Identity role `/miniflux/miniflux-dev-kyverno-ecr-read`), applied `kubernetes/policies/kyverno`, installed Argo CD `10.20.12`, and applied `kubernetes/argocd/miniflux-dev.yaml`.
  4. Checked Argo CD `Application` status, pod readiness, PVC binding, and exact running image digests.
- **Expected Result:** Cosign verification passes against `release-image.yml@refs/heads/main`, Kyverno admits the signed ECR pods, and Argo CD reports `Synced` / `Healthy`.
- **Actual Result (PASS):**
  - **Build, sign, and attest (run `51164515219`):** Pushed digest `sha256:f9c5bd1b784cb632501f3b15d696e66fd1fbbcab7a707f970afdb9746d266c72` with Cosign Sigstore bundle (`sha256:575d5eed...`) and SPDX-2.3 SBOM attestation (`47` packages, `sha256:eb4b6f70...`). Both `cosign verify` and `cosign verify-attestation` passed cleanly; PR #65 pinned the digest in `kubernetes/overlays/aws-dev/kustomization.yaml`.
  - **Kyverno policies active on EKS (`READY: true`):**
    ```text
    imagevalidatingpolicy.policies.kyverno.io/verify-ecr-cosign-signature   true
    namespacedvalidatingpolicy.policies.kyverno.io/disallow-latest-tag      true
    namespacedvalidatingpolicy.policies.kyverno.io/require-requests-limits  true
    namespacedvalidatingpolicy.policies.kyverno.io/restrict-image-registries true
    ```
  - **Argo CD `miniflux-dev` synced & healthy with signed ECR digest:**
    ```text
    NAME           SYNC STATUS   HEALTH STATUS   REVISION
    miniflux-dev   Synced        Healthy         ff6b29a98ce1f7b2e3031b2660f9b00a0b306529

    pod/miniflux-migrate-6bgvg                0/1   Completed   10.10.23.116   ip-10-10-25-189.ec2.internal
    pod/miniflux-scheduler-6ffcf94c9b-t75j2   1/1   Running     10.10.25.93    ip-10-10-25-189.ec2.internal
    pod/miniflux-web-5d6d498d94-hcskc         1/1   Running     10.10.38.116   ip-10-10-43-164.ec2.internal
    pod/miniflux-web-5d6d498d94-vq4bg         1/1   Running     10.10.19.26    ip-10-10-25-189.ec2.internal
    pod/postgres-0                            1/1   Running     10.10.42.45    ip-10-10-43-164.ec2.internal

    persistentvolumeclaim/data-postgres-0   Bound   2Gi   RWO   gp3
    job.batch/miniflux-migrate              Complete 1/1  4s

    miniflux-migrate-6bgvg              <AWS_ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/miniflux@sha256:f9c5bd1b784cb632501f3b15d696e66fd1fbbcab7a707f970afdb9746d266c72
    miniflux-scheduler-6ffcf94c9b-t75j2 <AWS_ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/miniflux@sha256:f9c5bd1b784cb632501f3b15d696e66fd1fbbcab7a707f970afdb9746d266c72
    miniflux-web-5d6d498d94-hcskc       <AWS_ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/miniflux@sha256:f9c5bd1b784cb632501f3b15d696e66fd1fbbcab7a707f970afdb9746d266c72
    miniflux-web-5d6d498d94-vq4bg       <AWS_ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/miniflux@sha256:f9c5bd1b784cb632501f3b15d696e66fd1fbbcab7a707f970afdb9746d266c72
    ```
- **Analysis:** Live deployment caught two real-world ordering/CLI issues that static manifests didn't catch:
  1. Annotating `miniflux-migrate` as an Argo CD `PreSync` hook made it run before Wave 0 `ServiceAccount/miniflux-migrate-sa` and in-cluster `StatefulSet/postgres` existed. Switching it to a `Sync` hook on wave `1` (with `miniflux-web` and `miniflux-scheduler` on wave `3`) fixed the startup order cleanly.
  2. `miniflux -create-admin` exits with `this is not an interactive terminal, exiting` in headless Kubernetes Jobs. Moving admin bootstrap back to idempotent `CREATE_ADMIN=1` on `miniflux-scheduler` fixed admin creation cleanly.
- **Remediation:** Merged both fixes in PR #75 (`fix/argocd-sync-wave-ordering`).
- **Retest:** 2026-12-29 — `miniflux-dev` synced `Healthy` with all Miniflux pods verified by Kyverno and spread across both AZ nodes.
