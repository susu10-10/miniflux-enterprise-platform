# Threat Model

## Data Flow Diagram


```mermaid
flowchart LR
    Browser([User Browser])
    Admin([Engineer / You])
    CI([CI Pipeline])
    Internet([External RSS / CVE Feeds])
    Registry[(Container Registry)]

    subgraph K8s ["Kubernetes Cluster (Namespace: miniflux)"]
        API[Kubernetes API Server]
        Web[miniflux-web Pod]
        Sched[miniflux-scheduler Pod]
        DB[(postgres StatefulSet)]
    end

    Browser -- "Flow 1: HTTP/HTTPS (UI & Auth)" --> Web
    Web -- "Flow 2: TCP 5432 (SQL Queries)" --> DB
    Sched -- "Flow 3: Egress HTTPS (Feed Fetch)" --> Internet
    Admin -- "Flow 4: HTTPS (kubectl / Kustomize)" --> API
    CI -- "Flow 5: HTTPS (Image Push)" --> Registry
```


## Stride

| Data Flow | Boundary Crossed | Stride Threats | Threat Description |
| --- | --- | --- | --- |
| Browser → Miniflux-Web | Yes (External User to Cluster Service) | Spoofing, Tampering, Repudiation, Information Disclosure and Denial of Service | User input is not properly validated, leading to potential security vulnerabilities. such as credentials being exposed. session hijacking, and Http traffic interception (if TLS is not used) |
| Miniflux-Web/Scheduler/migrate → Postgres DB | Yes (App to Database) | Spoofing, Tampering, Information Disclosure, Elevation of Privilege | SQL injection attacks can occur if user input is not properly sanitized. Unauthorized pods connecting to the database. sniffing unencrypted DB traffic. or compromised web pod making calls to the database. |
| Miniflux-scheduler → Internet | Yes (Cluster Egress to Internet) | Spoofing, Tampering, Information Disclosure, Denial of Service | External feeds may be compromised or contain malicious data. DNS spoofing/malicious feed servers that returns crafted XML/HTML payload, unauthorized egress exfiltration of data. oversized feeds exhausting memory. |
| Admin → API | Yes (Admin to Kubernetes API) | Spoofing, Tampering, Repudiation and Elevation of Privilege | Stolen kubeconfig credentials, applying insecure/unpinned manifest, over-privilege RBAC bindings granting cluster-admin access. |
| CI → Registry | Yes (Build Runner to container registry) | Spoofing, Tampering, Information Disclosure, Elevation of Privilege | Container images pushed to the registry may be tampered with or contain malicious code. tag overwriting, or leaking registry secrets in build logs.|


## Top 5

| Rank | Threat | Control | Evidence file |
|--- | --- | --- | --- |
| 1 | unrestricted east-west/egress traffic (lateral movement & data exfiltration) | Network Policies, default deny all, and then allow only necessary traffic | SEC-002-netpol-matrix.md |
| 2 | Privilege Escalation | rbac polices | SEC-003-rbac-can-i.md |
| 3 | Insecure Image Management | kyverno policies; helps to prevent memory creep, immutable tags | SEC-004-kyverno-deny.md |
| 4 | API Key Exposure | pre-commit hooks to prevent leaked api keys | SEC-000-pre-commit-blocks.md |
| 5 | Vulnerable Configurations  | Trivy to prevent vulnerabilities in configurations  | SEC-005-trivy-config.txt |


## Known Gaps

- miniflux-scheduler does not have any http liveness/readiness probe
- local sslmode=disable is a security bypass to test the working application but will be enable in RDS/Azure
- image signing
- Trivy image scanning
- Centralized audit & runtime log retention (Repudiation — planned with Loki / CloudTrail / Activity Log).