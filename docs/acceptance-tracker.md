## Acceptance tracker: 61 items

Tick an item only when the implementation, the test result and the reasoning can all be shown. A config file alone is not a tick. Dates are due dates.

### 01. Architecture and design (6)

- [ ] AWS architecture diagram (draft 19 Dec, final 2 Jan)
- [ ] Azure architecture diagram (draft 26 Dec, final 2 Jan)
- [ ] Threat model and attack-surface analysis (draft 10 Dec, final 28 Dec)
- [ ] At least 8 ADRs (5 by 5 Dec, 8+ by 2 Jan)
- [ ] Failure-mode and dependency analysis (31 Dec)
- [ ] Network and trust-boundary diagrams (2 Jan)

### 02. Infrastructure as Code (7)

- [ ] Reusable Terraform modules (19 Dec)
- [ ] Separate dev, staging and prod environments (19 Dec)
- [ ] Remote state and state locking (14 Dec AWS, 21 Dec Azure)
- [ ] Secrets-free Terraform (18 Dec)
- [ ] Terraform plan review and approval in CI (19 Dec)
- [ ] Drift detection (19 Dec)
- [ ] Policy-as-code enforcement (11 Dec)

### 03. Kubernetes engineering (8)

- [ ] Production-conscious EKS deployment (19 Dec)
- [ ] Production-conscious AKS deployment (26 Dec)
- [ ] Namespace and RBAC isolation (10 Dec)
- [ ] Network policies (10 Dec)
- [ ] Pod security restrictions (10 Dec)
- [ ] Resource requests and limits (10 Dec)
- [ ] Probes and disruption budgets (10 Dec)
- [ ] Secure secrets integration (18 Dec AWS, 23 Dec Azure)

### 04. DevSecOps pipeline (10)

- [ ] GitHub Actions CI/CD (11 Dec)
- [ ] OIDC authentication for both clouds (14 Dec AWS, 21 Dec Azure)
- [ ] Secret scanning (11 Dec)
- [ ] SAST and dependency scanning (11 Dec)
- [ ] Terraform security scanning (11 Dec)
- [ ] Container vulnerability scanning (11 Dec)
- [ ] SBOM generation (11 Dec)
- [ ] Image signing and verification (17 Dec)
- [ ] Admission policy enforcement (17 Dec)
- [ ] Controlled release and rollback (30 Dec)

### 05. Observability and reliability (8)

- [ ] Prometheus and Grafana dashboards (12 Dec)
- [ ] Application and infrastructure metrics (12 Dec)
- [ ] Centralised logs (12 Dec)
- [ ] Distributed tracing (stretch)
- [ ] Defined SLIs and SLOs (draft 12 Dec, measured 29 Dec)
- [ ] Alerting and error-budget policy (29 Dec)
- [ ] k6 baseline and stress tests (29 Dec)
- [ ] HPA scaling evidence (29 Dec)

### 06. Database and disaster recovery (8)

- [ ] PostgreSQL persistent storage (8 Dec)
- [ ] Automated backups (18 Dec)
- [ ] Independent backup storage (9 Dec local, 18 Dec cloud)
- [ ] Point-in-time recovery where supported (30 Dec)
- [ ] Database restore demonstration (9 Dec local, 30 Dec cloud)
- [ ] Measured RTO and RPO (30 Dec)
- [ ] Data integrity verification (30 Dec)
- [ ] Documented recovery runbook (30 Dec)

### 07. Enterprise operations (8)

- [ ] Incident response runbooks (31 Dec)
- [ ] At least 3 controlled incident simulations (30 Dec)
- [ ] Post-incident reports (31 Dec)
- [ ] Cost analysis for both clouds (26 Dec)
- [ ] Compliance control mapping (31 Dec)
- [ ] Access review and offboarding procedure (31 Dec)
- [ ] Vulnerability remediation policy (31 Dec)
- [ ] Operational handover documentation (2 Jan)

### 08. Technical leadership (6)

- [ ] Engineering standards document (2 Jan)
- [ ] Pull request review examples (built throughout, collected 2 Jan)
- [ ] Security exception process (2 Jan)
- [ ] Architecture review presentation (2 Jan)
- [ ] Technical onboarding guide (2 Jan)
- [ ] Operational ownership and escalation matrix (2 Jan)

