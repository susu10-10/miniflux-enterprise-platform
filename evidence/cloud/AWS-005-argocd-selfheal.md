# AWS-005: Argo CD GitOps `selfHeal` Drift Recovery and Clean Teardown

- **Experiment ID:** AWS-005
- **Objective:** To prove Argo CD continuously reconciles `miniflux-dev` against Git (`kubernetes/overlays/aws-dev`) by automatically healing a manual replica scale-down to `0`, and cleanly tears down cluster resources (including dynamically provisioned `gp3` EBS volumes) before Terraform destroy.
- **Hypothesis:** After scaling `deployment/miniflux-web` to `0` manually with `kubectl`, Argo CD (`selfHeal: true`) detects drift against Git and restores `2/2 Ready` replicas automatically without human intervention.
- **Environment:** EKS `miniflux-dev` (`1.36`, `us-east-1`), Argo CD `10.20.12` (`ClusterIP` only), `kubernetes/argocd/miniflux-dev.yaml` (`prune: true`, `selfHeal: true`, `ServerSideApply=true`), date `2026-12-29`.
- **Test:**
  1. Confirmed `miniflux-dev` was `Synced` / `Healthy` with `miniflux-web` at `2/2 Ready`.
  2. Recorded UTC start time and ran `kubectl -n miniflux scale deployment miniflux-web --replicas=0`.
  3. Polled `deployment/miniflux-web` until `spec.replicas == 2` and `status.readyReplicas == 2`, recording UTC completion time.
  4. Ran `kubectl -n argocd delete application miniflux-dev --wait=true` (testing `resources-finalizer.argocd.argoproj.io`) and verified `0` CSI EBS volumes remained (`aws ec2 describe-volumes --filters Name=tag:ebs.csi.aws.com/cluster,Values=true`) before running GitHub Actions `Terraform AWS Apply / Destroy (dev)` (`action: destroy`, `confirm_destroy: DESTROY-DEV`).
- **Expected Result:** Argo CD reverts `miniflux-web` back to `2/2 Ready` in under 1 minute; deleting the Argo CD Application removes `miniflux` and its `gp3` PVC cleanly.
- **Actual Result (PASS):**
  - **Self-heal timing (`35s` end-to-end):**
    ```text
    Scaled miniflux-web to 0 at: 2026-12-29T17:42:25Z
    deployment.apps/miniflux-web scaled
    NAME           READY   UP-TO-DATE   AVAILABLE   AGE
    miniflux-web   0/2     2            0           38s
    Recovered to 2/2 Ready at: 2026-12-29T17:43:00Z (elapsed: 35s)
    NAME           READY   UP-TO-DATE   AVAILABLE   AGE
    miniflux-web   2/2     2            2           65s
    ```
    Argo CD reverted `spec.replicas` back to `2` almost immediately (`0/2`, `UP-TO-DATE: 2` on the very next `kubectl get deploy`), and both signed ECR pods passed Kyverno admission and readiness probes within `35s`.
  - **Pre-destroy GitOps cleanup:** `kubectl -n argocd delete application miniflux-dev --wait=true` triggered the Argo CD finalizer, deleted the `miniflux` namespace and `pvc/data-postgres-0`, and `aws ec2 describe-volumes --filters Name=tag:ebs.csi.aws.com/cluster,Values=true --query 'length(Volumes)'` returned `0` before CI `destroy` (run `52578275881`).
- **Analysis:** GitOps self-healing closed manual `kubectl` drift in `35s`, and Argo CD's finalizer prevented orphaned EBS volumes before Terraform teardown.
- **Remediation:** None required.
- **Retest:** 2026-12-29 — verified live on `miniflux-dev`.
