# Platform Tool Versions

Captured on: 2026-12-07T06:20:24Z
Environment: Ubuntu WSL2 (Docker Engine 29.3.1)

| Tool | Installed Version | Official Source | Verified |
|---|---|---|---|
| kubectl | v1.37.3 | https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/ | sha256 ok
| kind | v0.33.0 | https://kind.sigs.k8s.io/docs/user/quick-start/ | sha256 ok
| helm | v4.3.3+gcd79a89 | https://helm.sh/docs/intro/install/ | apt signed
| k6 | k6 v2.4.0 (commit/dd9395906d, go1.26.11, linux/amd64) | https://grafana.com/docs/k6/latest/set-up/install-k6/ | apt signed
| trivy | 0.77.0 | https://trivy.dev/docs/latest/getting-started/installation/ |sha256:1583562f8b90ed2a071b99f0e5ffff6b57e4ceb6ca3e4796577b4e6a339eb74c|
| jq | jq-1.7 | https://jqlang.org/download/ | apt signed
| Betterleaks | v1.10.1 | https://github.com/Betterleaks/betterleaks | sha256 ok |
| pre-commit | 4.6.0 | https://pre-commit.com/#install | sha256 ok |
| kustomize | v5.8.1 | https://kubectl.docs.kubernetes.io/installation/kustomize/ | sha256 ok |
| terraform | v1.15.8 | https://developer.hashicorp.com/terraform/install | apt signed |
| aws-cli | 2.36.14 | https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html | official installer |
| postgres | 17.12-alpine | https://hub.docker.com/_/postgres | postgres@sha256:cc4e2396139bef278ab10859a6c70354cdf388d845381a01ca0aadce12f104c0 |
| miniflux | 2.3.6 | https://github.com/miniflux/miniflux | miniflux/miniflux@sha256:80e9be0525e4aa9f73af94eeead7aa95bbbde719539ca0622ff9c344c6c7e4bf |



## Pinned Cluster Node Image

(1.36 was chosen as the stable version, allowing more time for a stable version and community adoption)

* Kubernetes minor: `1.36`
* Image: `kindest/node:v1.36.4@sha256:099e049362a1526b2db71494e1947aae99bd16290d7c895f2b7ea312e3cbfaed`


## Helm tool version

| Chart name | installed version | app version |
|---| ---| ---|
| metrics-server | 3.14.0 | 0.9.0 |
| kyverno | 3.10.0 | 1.20.0 |
| falco | 9.2.2 | 0.45.2 |
| kube-prometheus-stack | 94.5.0 | 0.95.2 |
| loki | 7.7.0 | 3.6.20 |
| alloy | 1.16.0 | 1.22.0 |




