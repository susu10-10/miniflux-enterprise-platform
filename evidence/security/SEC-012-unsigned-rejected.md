# SEC-012 (Demo 1): Unsigned Private ECR Image Blocked by Kyverno

- **Experiment ID:** SEC-012 (Demo 1)
- **Objective:** To prove that an unsigned image pushed directly into our own private AWS ECR repository — even when referenced by immutable `@sha256:` digest and passing Pod Security `restricted` + resource limits + registry allowlist — is denied at admission by Kyverno `verify-ecr-cosign-signature`.
- **Hypothesis:** Kyverno's `ImageValidatingPolicy` authenticates to private ECR via EKS Pod Identity, checks Sigstore Rekor for a keyless signature from `release-image.yml@refs/heads/main`, finds none, and rejects pod creation before any container starts.
- **Environment:** EKS `miniflux-dev` (`1.36`, `us-east-1`), Kyverno `3.10.0` (`verify-ecr-cosign-signature` `policies.kyverno.io/v1`, `validationActions: [Deny]`, `failurePolicy: Fail`), private ECR repo `miniflux`, date `2026-12-29`.
- **Test:**
  1. Logged into ECR and pushed an unsigned test image (`busybox:1.37.0`) as `<AWS_ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/miniflux:unsigned-demo1`.
  2. Resolved its exact digest (`sha256:aa0fa572d0630601cc88d8f42cd617c4703cef2448bef4a1dbfdcd7c64c39e8a`) via `aws ecr describe-images`.
  3. Attempted to create a PSS-restricted, resource-bounded pod (`unsigned-demo1-test`) in `miniflux` referencing that unsigned `@sha256:` digest so only the Cosign signature rule could reject it.
  4. Immediately deleted `imageTag=unsigned-demo1` from ECR via `aws ecr batch-delete-image`.
- **Expected Result:** Kubernetes API returns an admission webhook denial from `ivpol.validate.kyverno.svc-fail` citing `verify-ecr-cosign-signature` and `no signatures found`, with non-zero exit code.
- **Actual Result (PASS — blocked at admission):**
  ```text
  UNSIGNED_DIGEST=sha256:aa0fa572d0630601cc88d8f42cd617c4703cef2448bef4a1dbfdcd7c64c39e8a
  Error from server: error when creating "STDIN": admission webhook "ivpol.validate.kyverno.svc-fail" denied the request: Policy verify-ecr-cosign-signature failed: Private ECR Miniflux images must carry a valid keyless Cosign signature from release-image.yml on refs/heads/main.; verification details: image "<AWS_ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/miniflux@sha256:aa0fa572d0630601cc88d8f42cd617c4703cef2448bef4a1dbfdcd7c64c39e8a", attestor "githubRelease": failed to verify cosign signatures: no signatures found
  APPLY_EXIT_CODE=1
  ```
  - Kyverno admission controller logs confirmed Pod Identity credentials (`AWS_CONTAINER_CREDENTIALS_FULL_URI` + `AWS_CONTAINER_AUTHORIZATION_TOKEN_FILE`) were used to query ECR, and rejected the digest with `failed to verify cosign signatures: no signatures found`.
  - Temporary tag `unsigned-demo1` was immediately deleted from ECR (`failures: []`).
- **Analysis:** Even if an attacker gained ECR push access and bypassed CI, Kyverno blocks any unverified image at admission using keyless Sigstore provenance pinned strictly to `release-image.yml@refs/heads/main`.
- **Remediation:** None required; control worked on the first attempt.
- **Retest:** 2026-12-29 — verified live on `miniflux-dev`.
