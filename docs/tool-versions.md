# Tools used

- Betterleaks v1.10.1
- Docker 29.3.1
- pre-commit
- kubectl: v1.37.3
- Kustomize Version: v5.8.1
- helm version.BuildInfo{Version:"v4.3.3", GitCommit:"cd79a8946f4c14b5c153fe988f14d0b2fe32f11c", GitTreeState:"clean", GoVersion:"go1.27.4", KubeClientVersion:"v1.37"}
  

# Local Platform Tool Versions

Captured on: 2026-12-07T06:20:24Z
Environment: Ubuntu WSL2 (Docker Engine 29.3.1)

| Tool | Installed Version | Official Source | Digest |
|---|---|---|---|
| kubectl | v1.37.3 | https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/ |
| kind | v0.33.0 | https://kind.sigs.k8s.io/docs/user/quick-start/ |
| helm | v4.3.3+gcd79a89 | https://helm.sh/docs/intro/install/ |
| k6 | k6 v2.4.0 (commit/dd9395906d, go1.26.11, linux/amd64) | https://grafana.com/docs/k6/latest/set-up/install-k6/ |
| trivy | 0.77.0 | https://trivy.dev/docs/latest/getting-started/installation/ |sha256:1583562f8b90ed2a071b99f0e5ffff6b57e4ceb6ca3e4796577b4e6a339eb74c|
| jq | jq-1.7 | https://jqlang.org/download/ |

## Pinned Cluster Node Image
* Kubernetes minor: `1.36`
* Image: `kindest/node:v1.36.4@sha256:099e049362a1526b2db71494e1947aae99bd16290d7c895f2b7ea312e3cbfaed`
