# ADR-004: GitOps with Argo CD

**Status:** Proposed
**Date:** 2026-12-06

## Context

We need a reliable, and auditable way for our new application changes and manifest updates to safely reach our clusters in various environments (dev → staging → prod). 
Giving external CI credentials to deploy changes into our cluster, poses as a security risk. and might lead to unauthorized access or data breaches and configuration drift.


## Options

- Pull-based GitOps with ArgoCD: ArgoCD is an in-cluster controller that continuously watches our git repository and automatically applies changes to the cluster, by ensuring the desired state is always in sync with the git repository and it provides a web UI for easy viewing.
- Pull-based GitOps with Flux: This is a lightweight GitOps workflow, similar to ArgoCD, but it does not have a built-in web Ui for viewing.
- Push-based approach: The CI/CD pipeline authenticates directly to each cluster and pushes changes on every build.

## Decision

We will adopt the pull-based GitOps workflow with ArgoCD. ArgoCD runs inside the cluster and watches git and pulls changes in. The changes are then applied automatically to the cluster, and the pipeline never holds the cluster key or secrets. and the cluster is never directly modified by the pipeline, and choosing it over Flux, was the ability to inspect sync, pod health status and configuration drift with it built-in web UI.

## Consequences

- CI does not hold cluster config or secrets, and ArgoCD only requires read-only access to Git, which reduces the risk of unauthorized access or data breaches.

- dev and staging uses automated sync flow when changes are merged, while prod has the auto-sync feature disabled. and a change reaches prod only through a PR that edits the prod overlay, which requires explicit approval (with optional sync windows to block changes outside maintenance hours).

- ArgoCD has a broad permissions to manage cluster resources, hence it must be carefully configured via resources/namespace restrictions, using RBAC (Role-Based Access Control), disabling admin credentials and network policies.

- Database credentials and Keys must be stored externally away from Git (either in a secrets manager or a dedicated vault) and injected safely into the application at runtime.