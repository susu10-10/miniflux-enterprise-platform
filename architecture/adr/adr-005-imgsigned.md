# ADR-005: Image Signing with Cosign and Admission Verification with Kyverno

**Status:** Proposed
**Date:** 2026-12-06

## Context

We want to ensure that only container images that are built by our trusted CI pipeline are deployed to our clusters, and they are not tampered with after the build time. At the same time avoid storing and rotating long lived private keys in CI secrets.


## Options

- Static key-pair signing (Cosign): it is simple to setup but it requires securely storing, rotating and protecting a long-lived private key.
- Keyless signing (Cosign + OIDC) with Kyverno: Using short-lived OpenID Connect Identity token from GitHub Actions to sign images via Sigstore, without storing long-lived keys, and paired with kyverno for policy enforcement of the signature and checking the identity before any deployment run on the pods.

## Decision

We will implelment keyless image signing with Cosign and GitHub Actions OIDC, and use Kyverno for policy enforcement (signature and the signer-identity).


## Consequences

- In Enforce mode, kyverno will reject the pod at admission, which prevents untrusted or any tampered images from running, which helps to prove who built the image (integrity) not that it is free from CVEs (image vulnerability scanning using Trivy is still required separately).

- No long-lived signing keys to rotate and manage. when using OIDC via Fulcio/Rekor

- Keyless signing depends on public Sigstore (Fulcio and Rekor) and OIDC being available, and an outage can block the signing step in the image build processes until resolved.

- Upstream third-party images (such as official PostgreSQL or Miniflux images) must either be mirrored and signed under our pipeline or explicitly handled in Kyverno policy rules so that valid infrastructure components are not blocked.