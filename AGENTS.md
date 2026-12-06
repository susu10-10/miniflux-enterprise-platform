# Miniflux Platform Builder

## What this project is 

System: One application (Miniflux + PostgreSQL), two cloud implementations (AWS first, Azure second), one engineering standard in one public repo (miniflux-enterprise-platform)
Standard: Build it. Secure it. Break it. Recover it. Prove it

## Folder layout

Place files strictly in these directories (do not invent new top-level folders):

```
├── .github/
    │   └── workflows/
├── README.md
├── application/                     # Application code and resources
├── architecture/
│   ├── adr/                         # Architecture Decision Records
├── azure-devops
├── disaster-recovery/               # Disaster Recovery
│   ├── backup/
│   ├── restore/
│   └── runbooks/
├── docs/                            # Documentation
├── evidence/                        # Evidence of compliance, testing, and other activities
│   ├── cloud/
│   ├── monitoring/
│   ├── performance/
│   ├── recovery/
│   └── security/
├── incidents/                      # Incident reports and postmortems
│   └── postmortems/
├── infrastructure/                 # Infrastructure as code
│   ├── aws/
│   ├── azure/
│   ├── bootstrap/                  # Remote state backends (NEVER destroy)
│   └── modules/
├── kubernetes/                    # Kubernetes configurations
│   ├── base/
│   ├── monitoring/
│   ├── overlays/
│   │   ├── dev/
│   │   ├── local/
│   │   ├── prod/
│   │   └── staging/
│   └── policies/
├── observability/              # Monitoring and observability
│   ├── alerts/
│   ├── dashboards/
│   ├── grafana/
│   └── prometheus/
├── prompts/
├── scripts
├── security/
│   ├── compliance/
│   ├── sast/
│   ├── sbom/
│   ├── scanning/
│   └── signing/
└── testing/
    ├── failure-injection/
    ├── integration/
    └── k6/
```

- **Definition of Done:** Every item must satisfy `docs/definition-of-done.md` before it counts as complete.
- **Evidence location:** Store all redacted test, security, performance, and recovery proof in `evidence/` using the experiment template in `Plan.md`


## Rules for AI agents

- **Do not create or edit** files in `architecture/adr/`, `docs/charter.md`, `architecture/threat-model.md`, or `incidents/postmortems/`. You may review, critique, and identify missing options or weak consequences, but never rewrite them first.
- **Do not write first drafts** of human-owned documentation (`README.md` narrative, runbooks from scratch, LinkedIn posts); provide checklists, outlines, or critiques instead.
- **Do not solve** Build gates, Break gates, or Explain gates on the user's first attempt. Mark against the rubric or give targeted diagnostic hints.
- **Before generating code or multi-file changes**, list your assumptions and ask up to **5** clarifying questions (up to 6 only during deep architecture reviews) to eliminate guesses.
- **Mark factual uncertainty:** Label claims about cloud limits, pricing, CLI flags, or versions as `certain`, `likely`, or `check this`, and point to official documentation (`docs.aws.amazon.com`, `learn.microsoft.com`, `kubernetes.io`, `developer.hashicorp.com`, `docs.github.com`).
- **Write auditable diffs:** Keep changes minimal and explain non-obvious flags or security controls so the user can review every line and log accepted/rejected changes on the PR (F4).

## Never commit

Never write, stage, or commit any of the following to the repository:

- Passwords, API tokens, private keys, cloud credentials, or kubeconfigs.
- Unredacted logs, Terraform state files (`*.tfstate*`), or database dumps containing real personal data.
- Keep sensitive artefacts in local/protected storage only; publish strictly redacted outputs in `evidence/`. Use only public CVE and vendor-advisory feeds for testing.

## Never run without explicit user permission

Stop and ask before running any of the following commands:

- `terraform apply`, `terraform destroy`, or any command that creates, modifies, or deletes resources in AWS or Azure.
- Pushing directly to `main` (all changes must go through a feature branch and PR).
- `git commit --no-verify` (only allowed on the single planned Week 1 negative-test branch with explicit confirmation).
- Any teardown command touching `infrastructure/bootstrap/` or independent backup storage.
- Any command creating AWS Organizations or AWS Control Tower (immediately terminates the AWS free plan).

## Every change must follow

- Every change requires a test result or redacted proof in `evidence/` and must meet `docs/definition-of-done.md`.
- Pin every container image to an explicit version tag (never `latest`) and pin every third-party GitHub Action to a full 40-character commit SHA with the release version as a comment.
- Enforce same-day teardown on every cloud session and log actual spend in `Plan.md`

## Checks to run before a PR

Run only the checks that apply to installed tools and populated directories:

- **Active now (all PRs):** `pre-commit run --all-files` (Betterleaks secret scan)
- **Once installed (Week 1 Thu/Fri) and when target folders contain files:**
  - `trivy config kubernetes/` (when `kubernetes/` has manifests)
  - `trivy config infrastructure/` (when `infrastructure/` has `.tf` files)
  - `actionlint` (when `.github/workflows/` has workflows)
- **From Fri 11 Dec / Week 2 (once Terraform & Checkov are installed and `infrastructure/` has `.tf` files):**
  - `terraform fmt -check -recursive`
  - `terraform validate`
  - `checkov -d infrastructure/` and `checkov -d kubernetes/`

## Conventions

- **Resource tags (must match `docs/cost-policy.md`):** `Project=miniflux-platform`, `Owner=success`, `Env=dev|staging|prod`, `ExpiresOn=YYYY-MM-DD`
- **Branch names:** Short, descriptive kebab-case matching the feature (e.g., `repo-setup`, `local-cluster`, `aws-vpc`). Never work directly on `main`.
- **Commit format:** `type(scope): what` (e.g., `feat(k8s): add default-deny NetworkPolicy for miniflux`)

## Tools and routing

| Work | Tool |
| --- | --- |
| Daily coding in VS Code / WSL | GitHub Copilot (Student) first |
| Multi-file changes, debugging in the repo | Antigravity (WSL/Gemini Pro) |
| Design reviews, ADR critique, gate marking, mock interviews | Claude (deep model) |
| Second opinion, research | Gemini |
| Learning a new service from official docs | NotebookLM or learning mode in Claude |