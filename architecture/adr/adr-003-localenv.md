# ADR-003: Deploy Locally First Before Any Cloud

**Status:** Accepted
**Date:** 2026-12-06

## Context

We want to test and validate our chosen application locally before deploying to any cloud environment. Troubleshooting application bugs, database connections and environment configurations on cloud environments can be time-consuming and expensive. 


## Options

1. Deploy the application locally first, then deploy to the cloud.
this allows us to test and validate the application in a safe, isolated environment before provisioning it to the cloud. 
2. Deploy the application directly to the cloud: Build and debug directly against live cloud infrastructure, which increases troubleshooting needs and waste cloud spend on basic configuration errors.
3. Deploy a dedicated cloud staging environment first: This provides a middle ground between local development and production, allowing for more thorough testing before the final deployment. but it adds extra infrastructure costs and complexity.

## Decision

We will deploy and validate the application locally first, before rolling it out to any cloud environment. As this will help us in catching configuration, database connection issues locally which keeps our cloud deployment clean, fast and cost-effective.


## Consequences

- This gives us a fast, zero-cost feedback loop during the development process. such as we can be able to identify and fix a broken manifest, misconfigured liveness/readiness probes, network policies, and also the database backup/restores issues before they reach the cloud.

- We would not be able to test managed identity and cloud networking configurations in a safe, isolated environment before deploying to the cloud.

- The various cloud specific services needs to be tested individually, e.g., kind has no cloud loadbalancer (relying only on kubectl port-forwarding), and local node storage (rather than cloud-based storage; EBS or Azure Disk).