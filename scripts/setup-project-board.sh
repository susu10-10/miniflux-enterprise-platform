#!/usr/bin/env bash
set -euo pipefail

# -----------------------------------------------------------------------------
# setup-project-board.sh — Idempotent GitHub Project #6 board & issue sync.
#
# What it does:
#   1. Ensures custom PM fields exist on Project #6 (Sprint, Priority, Est. Cloud Cost)
#      alongside existing Status, Start Date, and Target date fields.
#   2. Verifies Week 1 issues (#1, #3-#7) & Milestone 1 are closed and backfills
#      their Project #6 fields (Status=Done, Sprint=Week 1: Local, dates, cost).
#   3. Upgrades Issue #8 (Mon 14 Dec) with full checklist, labels, and In Progress.
#   4. Idempotently creates the remaining 22 issues (17 build days + Gates 2-6)
#      by exact title match, adds them to Project #6, and sets all PM fields.
#
# Usage:
#   ./scripts/setup-project-board.sh --dry-run   # preview changes without mutating
#   ./scripts/setup-project-board.sh             # apply changes idempotently
# -----------------------------------------------------------------------------

OWNER="${OWNER:-susu10-10}"
REPO="${REPO:-${OWNER}/miniflux-enterprise-platform}"
PROJECT_NUMBER="${PROJECT_NUMBER:-6}"
DRY_RUN=false

for arg in "$@"; do
  case "${arg}" in
    --dry-run)
      DRY_RUN=true
      ;;
    -h|--help)
      sed -n '4,18p' "$0"
      exit 0
      ;;
    *)
      echo "ERROR: Unknown argument: ${arg}" >&2
      echo "Usage: $0 [--dry-run]" >&2
      exit 1
      ;;
  esac
done

log() {
  printf '==> %s\n' "$*"
}

run_or_dry() {
  if [[ "${DRY_RUN}" == "true" ]]; then
    printf '[dry-run] %q ' "$@"
    printf '\n'
  else
    "$@"
  fi
}

# --- 1. Preflight checks -----------------------------------------------------
for bin in gh jq; do
  if ! command -v "${bin}" >/dev/null 2>&1; then
    echo "ERROR: Required tool '${bin}' is not installed." >&2
    exit 1
  fi
done

log "Checking GitHub CLI authentication and scopes..."
AUTH_OUT="$(gh auth status 2>&1 || true)"
if ! grep -q "Logged in to github.com" <<<"${AUTH_OUT}"; then
  echo "ERROR: gh is not authenticated. Run 'gh auth login -s project,repo'." >&2
  exit 1
fi
if ! grep -q "'project'" <<<"${AUTH_OUT}"; then
  echo "ERROR: gh token lacks 'project' scope. Run 'gh auth refresh -s project'." >&2
  exit 1
fi

log "Loading Project #${PROJECT_NUMBER} metadata for ${OWNER}..."
PROJECT_ID="$(gh project view "${PROJECT_NUMBER}" --owner "${OWNER}" --format json --jq '.id')"
if [[ -z "${PROJECT_ID}" ]]; then
  echo "ERROR: Could not resolve Project #${PROJECT_NUMBER} for owner ${OWNER}." >&2
  exit 1
fi
log "Project ID: ${PROJECT_ID} (dry-run=${DRY_RUN})"

FIELDS_JSON=""
refresh_fields() {
  FIELDS_JSON="$(gh project field-list "${PROJECT_NUMBER}" --owner "${OWNER}" --format json)"
}

field_id_by_name() {
  local name="$1"
  jq -r --arg name "${name}" '.fields[] | select(.name == $name) | .id' <<<"${FIELDS_JSON}" | head -n1
}

option_id_by_name() {
  local field_name="$1"
  local opt_name="$2"
  jq -r --arg fname "${field_name}" --arg oname "${opt_name}" \
    '.fields[] | select(.name == $fname) | .options[]? | select(.name == $oname) | .id' \
    <<<"${FIELDS_JSON}" | head -n1
}

ensure_single_select_field() {
  local name="$1"
  local options="$2"
  local existing_id
  existing_id="$(field_id_by_name "${name}")"
  if [[ -n "${existing_id}" ]]; then
    log "Field '${name}' already exists (${existing_id})."
  else
    log "Creating SINGLE_SELECT field '${name}' (${options})..."
    run_or_dry gh project field-create "${PROJECT_NUMBER}" \
      --owner "${OWNER}" \
      --name "${name}" \
      --data-type "SINGLE_SELECT" \
      --single-select-options "${options}" >/dev/null
  fi
}

ensure_text_field() {
  local name="$1"
  local existing_id
  existing_id="$(field_id_by_name "${name}")"
  if [[ -n "${existing_id}" ]]; then
    log "Field '${name}' already exists (${existing_id})."
  else
    log "Creating TEXT field '${name}'..."
    run_or_dry gh project field-create "${PROJECT_NUMBER}" \
      --owner "${OWNER}" \
      --name "${name}" \
      --data-type "TEXT" >/dev/null
  fi
}

# --- 2. Ensure custom PM fields exist ----------------------------------------
refresh_fields
ensure_single_select_field "Sprint" "Week 1: Local,Week 2: AWS,Week 3: Azure,Week 4: Prove & Release"
ensure_single_select_field "Priority" "P0 Gate,P1 Must,P2 Stretch"
ensure_text_field "Est. Cloud Cost"

if [[ "${DRY_RUN}" == "false" ]]; then
  refresh_fields
fi

STATUS_FIELD_ID="$(field_id_by_name "Status")"
START_DATE_FIELD_ID="$(field_id_by_name "Start Date")"
TARGET_DATE_FIELD_ID="$(field_id_by_name "Target date")"
SPRINT_FIELD_ID="$(field_id_by_name "Sprint")"
PRIORITY_FIELD_ID="$(field_id_by_name "Priority")"
COST_FIELD_ID="$(field_id_by_name "Est. Cloud Cost")"

# Cache existing issues and project items once to keep execution fast & idempotent.
log "Caching existing issues and Project #${PROJECT_NUMBER} items..."
ISSUES_JSON="$(gh issue list --repo "${REPO}" --state all --limit 200 --json number,title,url,state)"
ITEMS_JSON="$(gh project item-list "${PROJECT_NUMBER}" --owner "${OWNER}" --limit 200 --format json)"

item_id_for_issue_url() {
  local url="$1"
  jq -r --arg url "${url}" '.items[] | select(.content.url == $url) | .id' <<<"${ITEMS_JSON}" | head -n1
}

ensure_issue_on_project() {
  local issue_url="$1"
  local item_id
  item_id="$(item_id_for_issue_url "${issue_url}")"
  if [[ -n "${item_id}" ]]; then
    printf '%s' "${item_id}"
    return 0
  fi

  if [[ "${DRY_RUN}" == "true" ]]; then
    printf '[dry-run] gh project item-add %s --owner %s --url %s\n' "${PROJECT_NUMBER}" "${OWNER}" "${issue_url}" >&2
    printf 'DRY_RUN_ITEM_ID'
    return 0
  fi

  item_id="$(gh project item-add "${PROJECT_NUMBER}" --owner "${OWNER}" --url "${issue_url}" --format json --jq '.id')"
  printf '%s' "${item_id}"
}

set_single_select() {
  local item_id="$1"
  local field_name="$2"
  local field_id="$3"
  local opt_name="$4"

  if [[ "${DRY_RUN}" == "true" ]]; then
    printf '[dry-run] set %s -> %s = "%s"\n' "${item_id}" "${field_name}" "${opt_name}"
    return 0
  fi

  local opt_id
  opt_id="$(option_id_by_name "${field_name}" "${opt_name}")"
  if [[ -z "${field_id}" || -z "${opt_id}" ]]; then
    echo "WARN: Skipping ${field_name}='${opt_name}' (field or option ID missing)." >&2
    return 0
  fi

  gh project item-edit \
    --project-id "${PROJECT_ID}" \
    --id "${item_id}" \
    --field-id "${field_id}" \
    --single-select-option-id "${opt_id}" >/dev/null
}

set_date_field() {
  local item_id="$1"
  local field_name="$2"
  local field_id="$3"
  local date_val="$4"

  if [[ "${DRY_RUN}" == "true" ]]; then
    printf '[dry-run] set %s -> %s = %s\n' "${item_id}" "${field_name}" "${date_val}"
    return 0
  fi

  if [[ -z "${field_id}" || -z "${date_val}" ]]; then
    return 0
  fi

  gh project item-edit \
    --project-id "${PROJECT_ID}" \
    --id "${item_id}" \
    --field-id "${field_id}" \
    --date "${date_val}" >/dev/null
}

set_text_field() {
  local item_id="$1"
  local field_name="$2"
  local field_id="$3"
  local text_val="$4"

  if [[ "${DRY_RUN}" == "true" ]]; then
    printf '[dry-run] set %s -> %s = "%s"\n' "${item_id}" "${field_name}" "${text_val}"
    return 0
  fi

  if [[ -z "${field_id}" || -z "${text_val}" ]]; then
    return 0
  fi

  gh project item-edit \
    --project-id "${PROJECT_ID}" \
    --id "${item_id}" \
    --field-id "${field_id}" \
    --text "${text_val}" >/dev/null
}

apply_project_fields() {
  local item_id="$1"
  local status_val="$2"
  local sprint_val="$3"
  local priority_val="$4"
  local cost_val="$5"
  local start_date="$6"
  local target_date="$7"

  set_single_select "${item_id}" "Status" "${STATUS_FIELD_ID}" "${status_val}"
  set_single_select "${item_id}" "Sprint" "${SPRINT_FIELD_ID}" "${sprint_val}"
  set_single_select "${item_id}" "Priority" "${PRIORITY_FIELD_ID}" "${priority_val}"
  set_text_field "${item_id}" "Est. Cloud Cost" "${COST_FIELD_ID}" "${cost_val}"
  set_date_field "${item_id}" "Start Date" "${START_DATE_FIELD_ID}" "${start_date}"
  set_date_field "${item_id}" "Target date" "${TARGET_DATE_FIELD_ID}" "${target_date}"
}

# --- 3. Close & backfill Week 1 issues (#1, #3-#7) and Milestone 1 -----------
log "Verifying Milestone 1 (Phase 1: Local Platform) is closed..."
M1_STATE="$(gh api "repos/${REPO}/milestones/1" --jq '.state')"
if [[ "${M1_STATE}" != "closed" ]]; then
  run_or_dry gh api -X PATCH "repos/${REPO}/milestones/1" -f state=closed >/dev/null
else
  log "Milestone 1 is already closed."
fi

backfill_week1_issue() {
  local num="$1"
  local priority_val="$2"
  local date_val="$3"
  local state
  local url
  state="$(jq -r --argjson n "${num}" '.[] | select(.number == $n) | .state' <<<"${ISSUES_JSON}")"
  url="$(jq -r --argjson n "${num}" '.[] | select(.number == $n) | .url' <<<"${ISSUES_JSON}")"
  if [[ -z "${url}" ]]; then
    echo "WARN: Week 1 issue #${num} not found; skipping." >&2
    return 0
  fi
  if [[ "${state}" != "CLOSED" ]]; then
    log "Closing Week 1 issue #${num}..."
    run_or_dry gh issue close "${num}" --repo "${REPO}" --comment "Closed with Gate 1 PASS (evidence/week1-report.md)."
  fi
  local item_id
  item_id="$(ensure_issue_on_project "${url}")"
  log "Backfilling Project #${PROJECT_NUMBER} fields for Week 1 issue #${num}..."
  apply_project_fields "${item_id}" "Done" "Week 1: Local" "${priority_val}" "\$0" "${date_val}" "${date_val}"
}

backfill_week1_issue 1 "P1 Must" "2026-12-07"
backfill_week1_issue 3 "P1 Must" "2026-12-08"
backfill_week1_issue 4 "P1 Must" "2026-12-09"
backfill_week1_issue 5 "P1 Must" "2026-12-10"
backfill_week1_issue 6 "P1 Must" "2026-12-11"
backfill_week1_issue 7 "P0 Gate" "2026-12-12"

# --- 4. Upgrade Issue #8 (Mon 14 Dec: AWS Bootstrap) -------------------------
log "Upgrading Issue #8 (Mon 14 Dec) with checklist, labels, and In Progress..."
ISSUE8_BODY="$(cat <<'EOF'
## Goal
AWS billing visibility + budgets active, Terraform S3 state backend bootstrapped separately (versioned, encrypted, TLS-only, native `.tflock`), and GitHub Actions OIDC keyless roles (`gha-plan`, `gha-apply`) verified with positive and negative tests.

## Checklist
- [ ] Root MFA enabled + IAM User and Role Access to Billing Information enabled (then sign out of root)
- [ ] Local IAM admin CLI credentials verified (`aws sts get-caller-identity`)
- [ ] Monthly AWS Budget (`$100`, alerts at `50%` actual, `80%` actual, `100%` forecast, excluding credits) + `Project` Cost Allocation Tag activated
- [ ] `infrastructure/bootstrap/aws/` applied & migrated to S3 backend (`use_lockfile = true`, no DynamoDB)
- [ ] Both OIDC trust policies (`gha-plan`, `gha-apply`) authored AI-off and red-teamed
- [ ] GitHub `dev` environment created (required reviewer + `AWS_APPLY_ROLE_ARN`, `AWS_REGION` vars)
- [ ] `.github/workflows/aws-whoami.yml` positive (`environment: dev`) & negative (`Not authorized`) runs verified
- [ ] `docs/security-exceptions.md`, `docs/tool-versions.md`, `docs/cost-ledger.md`, and `evidence/daily-log.md` updated

## Evidence
- `evidence/cloud/AWS-001-budget.png`
- `evidence/cloud/AWS-002-state-bucket.txt`
- `evidence/security/SEC-008-oidc-trust.md`
EOF
)"

run_or_dry gh issue edit 8 --repo "${REPO}" \
  --title "Mon 14 Dec: Billing, state backend and keyless CI access" \
  --body "${ISSUE8_BODY}" \
  --add-label "aws,iac,security,finops,ci" \
  --milestone "Phase 2: AWS Implementation" \
  --add-assignee "${OWNER}" >/dev/null

ISSUE8_URL="$(jq -r '.[] | select(.number == 8) | .url' <<<"${ISSUES_JSON}")"
ISSUE8_ITEM_ID="$(ensure_issue_on_project "${ISSUE8_URL}")"
apply_project_fields "${ISSUE8_ITEM_ID}" "In Progress" "Week 2: AWS" "P1 Must" "\$0" "2026-12-14" "2026-12-14"

# --- 5. Idempotently create remaining 22 issues ------------------------------
CREATED_COUNT=0
EXISTING_COUNT=0

ensure_issue() {
  local title="$1"
  local milestone="$2"
  local labels="$3"
  local status_val="$4"
  local sprint_val="$5"
  local priority_val="$6"
  local cost_val="$7"
  local start_date="$8"
  local target_date="$9"
  local body="${10}"

  local existing_url
  existing_url="$(jq -r --arg title "${title}" '.[] | select(.title == $title) | .url' <<<"${ISSUES_JSON}" | head -n1)"

  local issue_url
  if [[ -n "${existing_url}" ]]; then
    log "Issue exists (syncing board fields): ${title}"
    issue_url="${existing_url}"
    EXISTING_COUNT=$((EXISTING_COUNT + 1))
  else
    log "Creating issue: ${title}"
    if [[ "${DRY_RUN}" == "true" ]]; then
      printf '[dry-run] gh issue create --repo %s --title %q --milestone %q --label %q --assignee %s\n' \
        "${REPO}" "${title}" "${milestone}" "${labels}" "${OWNER}"
      issue_url="DRY_RUN_URL"
    else
      issue_url="$(gh issue create \
        --repo "${REPO}" \
        --title "${title}" \
        --milestone "${milestone}" \
        --label "${labels}" \
        --assignee "${OWNER}" \
        --body "${body}")"
    fi
    CREATED_COUNT=$((CREATED_COUNT + 1))
  fi

  local item_id
  if [[ "${issue_url}" == "DRY_RUN_URL" ]]; then
    item_id="DRY_RUN_ITEM_ID"
  else
    item_id="$(ensure_issue_on_project "${issue_url}")"
  fi
  apply_project_fields "${item_id}" "${status_val}" "${sprint_val}" "${priority_val}" "${cost_val}" "${start_date}" "${target_date}"
}

# --- Week 2: AWS (Phase 2) ---
ensure_issue \
  "Tue 15 Dec: Terraform VPC module (multi-env)" \
  "Phase 2: AWS Implementation" \
  "aws,iac,finops" \
  "This week" "Week 2: AWS" "P1 Must" "~\$0.20" "2026-12-15" "2026-12-15" \
  "## Goal
Reusable \`infrastructure/modules/aws-network/\` VPC module (2 AZs, 1 NAT GW, S3 gateway endpoint, EKS subnet tags) wired across \`dev\`, \`staging\`, and \`prod\`, applied to \`dev\` briefly and destroyed cleanly.

## Checklist
- [ ] Draft network diagram saved to \`architecture/aws-network-draft.png\`
- [ ] Write \`infrastructure/modules/aws-network/\` AI-off + module README
- [ ] Wire \`infrastructure/aws/envs/{dev,staging,prod}/\` with non-overlapping CIDRs
- [ ] Run fmt, validate, Checkov, and Trivy locally
- [ ] Apply \`dev\`, verify NAT + S3 endpoint, destroy cleanly (0 NAT GWs, 0 EIPs)
- [ ] Add CI PR plan job for all 3 environments using \`gha-plan\`

## Evidence
- \`evidence/cloud/AWS-003-network-apply-destroy.md\`
- \`architecture/aws-network-draft.png\`"

ensure_issue \
  "Wed 16 Dec: EKS cluster, Pod Identity & delegation brief" \
  "Phase 2: AWS Implementation" \
  "aws,iac,k8s,security,ai" \
  "This week" "Week 2: AWS" "P1 Must" "~\$1.00" "2026-12-16" "2026-12-16" \
  "## Goal
Private-subnet EKS cluster (standard support) with restricted API endpoint, API access entries, VPC CNI network policy enforcement, Pod Identity agent, and Chapter 7 delegation brief.

## Checklist
- [ ] Write 6-part delegation brief in \`prompts/delegation-eks-module.md\`
- [ ] Build & review \`infrastructure/modules/aws-eks/\` + document choices in ADR-008
- [ ] Apply \`dev\`, verify private nodes & VPC CNI \`enableNetworkPolicy\`
- [ ] Deploy \`kubernetes/overlays/aws-dev/\` & re-run network matrix + RBAC checks
- [ ] Prove Pod Identity positive & negative tests (zero static keys)
- [ ] Destroy cleanly (0 clusters, EBS volumes, ENIs, LBs) + update cost ledger

## Evidence
- \`evidence/cloud/AWS-004-eks.md\`
- \`evidence/security/SEC-009-pod-identity.md\`
- \`evidence/security/SEC-010-eks-netpol.md\`
- \`prompts/delegation-eks-module.md\`"

ensure_issue \
  "Thu 17 Dec: ECR, Cosign signing, Kyverno & Argo CD" \
  "Phase 2: AWS Implementation" \
  "aws,security,ci,k8s" \
  "This week" "Week 2: AWS" "P1 Must" "~\$1.20" "2026-12-17" "2026-12-17" \
  "## Goal
Only pipeline-built, Cosign keyless-signed, digest-pinned ECR images run on EKS via Argo CD GitOps.

## Checklist
- [ ] Add immutable, scan-on-push ECR repo + \`gha-ecr-push\` role in bootstrap
- [ ] Extend CI on \`main\` to push ECR, Cosign keyless sign, attest SPDX SBOM, update digest
- [ ] Verify signature manually with \`cosign verify\`
- [ ] Write Kyverno \`ImageValidatingPolicy\` (AI-off) with ECR Pod Identity read access
- [ ] Install Argo CD (pinned), deploy \`miniflux-dev\` with prune & selfHeal
- [ ] Prove signed admitted, unsigned rejected, and Argo CD self-heal
- [ ] Destroy cluster (keep ECR/bootstrap) + update cost ledger

## Evidence
- \`evidence/security/SEC-011-signed-admitted.md\`
- \`evidence/security/SEC-012-unsigned-rejected.md\`
- \`evidence/cloud/AWS-005-argocd-selfheal.md\`
- ADR-009"

ensure_issue \
  "Fri 18 Dec: RDS PostgreSQL, Secrets Manager (ESO) & GuardDuty" \
  "Phase 2: AWS Implementation" \
  "aws,iac,security,dr" \
  "This week" "Week 2: AWS" "P1 Must" "~\$1.50" "2026-12-18" "2026-12-18" \
  "## Goal
Miniflux runs on private RDS PostgreSQL 17 with \`manage_master_user_password = true\` (secrets-free Terraform), External Secrets via Pod Identity, plus CloudTrail + GuardDuty active.

## Checklist
- [ ] Write \`infrastructure/modules/aws-postgres/\` AI-off (private, encrypted, automated backups, RDS-managed secret)
- [ ] Enable CloudTrail management trail (bootstrap) & GuardDuty
- [ ] Install External Secrets Operator (pinned) + Pod Identity role + \`SecretStore\` / \`ExternalSecret\` (\`urlquery\` + \`sslmode=require\`)
- [ ] Prove \`SecretSynced\`, app reads RDS, negative ESO access-denied test, zero password in git/state
- [ ] Document password rotation strategy in ADR-010
- [ ] Trigger GuardDuty sample finding screenshot + destroy cluster/RDS cleanly

## Evidence
- \`evidence/security/SEC-013-secrets-chain.md\`
- \`evidence/security/SEC-014-guardduty-sample.png\`
- \`evidence/cloud/AWS-006-rds.md\`
- ADR-010"

ensure_issue \
  "Sat 19 Dec: Argo CD promotion, drift, nightly destroy & EKS load" \
  "Phase 2: AWS Implementation" \
  "aws,ci,obs,perf,finops" \
  "This week" "Week 2: AWS" "P1 Must" "~\$2.00" "2026-12-19" "2026-12-19" \
  "## Goal
GitOps promotion (\`dev -> staging -> prod\` with approval + wait timer), scheduled Terraform drift detection, nightly destroy safety net, in-cluster k6 on EKS, and AWS cost reconciliation.

## Checklist
- [ ] Configure \`aws-dev\`, \`aws-staging\`, \`aws-prod\` overlays + Argo CD Applications
- [ ] Build \`promote.yml\` & execute end-to-end promotion with lead-time timestamps
- [ ] Build \`drift.yml\` & prove detection of manual tag change on RDS SG
- [ ] Build & test \`nightly-destroy.yml\` (dev-destroy env) as end-of-day teardown
- [ ] Run Prometheus + in-cluster k6 Job (20 VUs, 3m) on EKS
- [ ] Draw \`architecture/aws.png\` draft & reconcile Cost Explorer by \`Project\` tag within \$1

## Evidence
- \`evidence/cloud/AWS-007-promotion.md\`
- \`evidence/cloud/AWS-008-drift.md\`
- \`evidence/cloud/AWS-009-nightly-destroy.md\`
- \`evidence/performance/PERF-001-eks-k6.json\`
- \`architecture/aws.png\`"

ensure_issue \
  "Gate 2: AWS Platform Gate" \
  "Phase 2: AWS Implementation" \
  "aws,security,finops,docs" \
  "This week" "Week 2: AWS" "P0 Gate" "\$0" "2026-12-19" "2026-12-19" \
  "## Gate 2 Criteria (Sat 19 Dec)
- [ ] Terraform: VPC, EKS, ECR, RDS from modules; 3 envs plan cleanly in CI
- [ ] Identity: zero static keys (GitHub OIDC, EKS access entries, Pod Identity for ESO/Kyverno/EBS)
- [ ] Supply chain: signed image admitted, unsigned refused (\`SEC-011\`, \`SEC-012\`)
- [ ] Secrets: RDS-managed secret -> Secrets Manager -> ESO -> pod; zero passwords in git/state
- [ ] GitOps: \`dev -> staging -> prod\` promotion with approval; self-heal proven
- [ ] Drift: manual change detected & reverted from git
- [ ] Load: in-cluster k6 thresholds pass on EKS
- [ ] Teardown: 0 clusters, 0 NAT GWs, 0 RDS, 0 LBs; ledger matches Cost Explorer within \$1
- [ ] Strict AI gate marking + \`evidence/aws-release-report.md\` committed"

# --- Week 3: Azure (Phase 3) ---
ensure_issue \
  "Mon 21 Dec: Azure budget, Blob state backend & Entra OIDC" \
  "Phase 3: Azure Implementation" \
  "azure,iac,security,finops" \
  "Backlog" "Week 3: Azure" "P1 Must" "\$0" "2026-12-21" "2026-12-21" \
  "## Goal
Azure \$65 budget with alerts, Entra-only Blob state backend (shared keys disabled, lease locking), and GitHub Actions federated managed identity proved positive & negative.

## Checklist
- [ ] Verify Gate 2 passed & AWS fully destroyed
- [ ] Create \$65 Azure budget (50%/80% actual, 100% forecast) & record allowed regions/VM quotas in \`docs/cost-policy.md\`
- [ ] Write \`infrastructure/bootstrap/azure/\` (Blob state, \`shared_access_key_enabled = false\`, UAMI + federated credentials AI-off)
- [ ] Create GitHub \`azure-dev\` environment + \`azure-whoami.yml\` positive & negative proofs
- [ ] Prove \`--auth-mode key\` fails and \`--auth-mode login\` succeeds

## Evidence
- \`evidence/cloud/AZ-001-budget.png\`
- \`evidence/cloud/AZ-002-state-backend.md\`
- \`evidence/security/SEC-015-azure-oidc.md\`"

ensure_issue \
  "Tue 22 Dec: Azure VNet, AKS Workload Identity & TF Reviewer Skill" \
  "Phase 3: Azure Implementation" \
  "azure,iac,k8s,security,ai" \
  "Backlog" "Week 3: Azure" "P1 Must" "~\$1.00" "2026-12-22" "2026-12-22" \
  "## Goal
Entra-only AKS cluster (local accounts off, Cilium NetworkPolicies, Workload Identity) plus Chapter 7 reusable Terraform PR security reviewer skill tested on real diffs.

## Checklist
- [ ] Write \`infrastructure/modules/azure-network/\` AI-off + \`infrastructure/azure/envs/{dev,staging,prod}/\`
- [ ] Build \`infrastructure/modules/azure-aks/\` (Free tier, Cilium, OIDC/WI, local accounts disabled, authorized IPs)
- [ ] Prove \`az aks get-credentials --admin\` fails, NetworkPolicy matrix passes, Workload Identity pos/neg pass
- [ ] Author & test \`prompts/skills/terraform-pr-security-review/SKILL.md\` on bad fixture + AKS diff
- [ ] Destroy cleanly (confirm \`MC_*\` node RG gone) + update cost ledger

## Evidence
- \`evidence/cloud/AZ-003-aks.md\`
- \`evidence/security/SEC-016-aks-local-accounts-off.md\`
- \`evidence/security/SEC-017-aks-netpol.md\`
- \`evidence/security/SEC-018-workload-identity.md\`
- \`prompts/skills/terraform-pr-security-review/\`"

ensure_issue \
  "Wed 23 Dec: ACR, Key Vault (ESO) & private PostgreSQL Flexible" \
  "Phase 3: Azure Implementation" \
  "azure,iac,security,dr" \
  "Backlog" "Week 3: Azure" "P1 Must" "~\$1.20" "2026-12-23" "2026-12-23" \
  "## Goal
Miniflux on AKS runs signed ACR image against private PostgreSQL Flexible Server with secrets sourced from Key Vault via ESO + Workload Identity.

## Checklist
- [ ] Add ACR Basic (admin off), Key Vault (RBAC + private endpoint), and CI ACR push + Cosign keyless signing
- [ ] Write \`infrastructure/modules/azure-postgres/\` AI-off (private delegated subnet + private DNS zone + write-only password or documented exception)
- [ ] Wire ESO with Workload Identity to Key Vault (\`urlquery\` + \`sslmode=require\`)
- [ ] Deploy \`azure-dev\` overlay, verify app healthy + private DB + zero passwords in git/state
- [ ] Write ADR-011 (ACR SKU & private endpoints) + destroy cleanly

## Evidence
- \`evidence/security/SEC-019-azure-secrets-chain.md\`
- \`evidence/cloud/AZ-004-postgres-private.md\`
- ADR-011"

ensure_issue \
  "Thu 24 Dec: Azure Policy, Defender, Monitor & Azure DevOps mirror" \
  "Phase 3: Azure Implementation" \
  "azure,security,ci,obs" \
  "Backlog" "Week 3: Azure" "P1 Must" "~\$1.50" "2026-12-24" "2026-12-24" \
  "## Goal
Dual admission enforcement (Azure Policy + Kyverno on ACR), Defender CSPM + capped Azure Monitor logs, and Azure DevOps YAML mirror pipeline using Workload Identity Federation.

## Checklist
- [ ] Enable Azure Policy for AKS + assign restricted Linux standards (deny on \`miniflux-*\`) in Terraform
- [ ] Extend Kyverno to verify signed ACR images via Workload Identity
- [ ] Prove Azure Policy denies privileged pod & Kyverno denies unsigned ACR image + write ADR-012
- [ ] Capture Defender top-5 recommendations & Container insights KQL query (0.5 GB/day cap)
- [ ] Build \`azure-devops/azure-pipelines.yml\` with federated ARM service connection (green + red proof)
- [ ] Destroy cleanly + update cost ledger

## Evidence
- \`evidence/security/SEC-020-azure-policy-deny.md\`
- \`evidence/security/SEC-021-acr-unsigned-rejected.md\`
- \`evidence/security/SEC-022-defender-recommendations.png\`
- \`evidence/monitoring/MON-003-kql.png\`
- \`evidence/cloud/AZ-005-ado-pipeline.md\`
- ADR-012"

ensure_issue \
  "Sat 26 Dec: AKS load, AWS vs Azure cost/design comparison & Sunday review" \
  "Phase 3: Azure Implementation" \
  "azure,perf,finops,docs,ai" \
  "Backlog" "Week 3: Azure" "P1 Must" "~\$1.50" "2026-12-26" "2026-12-26" \
  "## Goal
Measure Miniflux on AKS under in-cluster k6 load, publish real-billing AWS vs Azure cost & architecture comparisons, and set up the Chapter 7 scheduled Sunday AI review.

## Checklist
- [ ] Run in-cluster k6 (20 VUs, 3m) + Prometheus dashboard on AKS, then destroy
- [ ] Write \`docs/cost-analysis.md\` from real AWS Cost Explorer & Azure Cost Management data + pricing calculators
- [ ] Write \`docs/aws-vs-azure.md\` comparison table + client-selection guidance
- [ ] Draw \`architecture/azure.png\` draft
- [ ] Create & test Chapter 7 scheduled Sunday review task (\`prompts/scheduled-sunday-review.md\`)
- [ ] Reconcile Azure ledger & verify full teardown

## Evidence
- \`evidence/performance/PERF-002-aks-k6.json\`
- \`docs/cost-analysis.md\`
- \`docs/aws-vs-azure.md\`
- \`architecture/azure.png\`
- \`prompts/scheduled-sunday-review.md\`"

ensure_issue \
  "Gate 3: Azure Platform Gate" \
  "Phase 3: Azure Implementation" \
  "azure,security,finops,docs" \
  "Backlog" "Week 3: Azure" "P0 Gate" "\$0" "2026-12-26" "2026-12-26" \
  "## Gate 3 Criteria (Sat 26 Dec)
- [ ] Terraform: VNet, AKS, ACR, Key Vault, PostgreSQL from modules; 3 envs plan cleanly
- [ ] Identity: GitHub + Azure DevOps federation; AKS local accounts off; Workload Identity for ESO & Kyverno
- [ ] Secrets: Key Vault -> ESO -> pod; zero passwords in git
- [ ] Admission: Azure Policy denies privileged pod; Kyverno denies unsigned ACR image
- [ ] Observability & Load: KQL app logs + dashboard + in-cluster k6 pass on AKS
- [ ] Azure DevOps: mirror pipeline green on good PR & red on bad fixture
- [ ] Cost & Teardown: both clouds reconciled; nothing left except bootstrap (AWS at \$0)
- [ ] Strict AI gate marking + \`evidence/azure-release-report.md\` committed"

# --- Week 4: Phase 4 (Security + Performance) ---
ensure_issue \
  "Mon 28 Dec: Security assessment (SEC-101..105) & leaked-credential drill" \
  "Phase 4: Security + Performance" \
  "security,aws,ops" \
  "Backlog" "Week 4: Prove & Release" "P1 Must" "~\$1.50" "2026-12-28" "2026-12-28" \
  "## Goal
Execute all 5 fresh security validation tests on full AWS EKS/RDS stack, run the live leaked-credential incident drill (Demo 5), and finalize the threat model + assessment report.

## Checklist
- [ ] Bring up full AWS dev stack from git (record rebuild time)
- [ ] Execute & document \`SEC-101\` (secret), \`SEC-102\` (IaC + skill), \`SEC-103\` (unsigned prod), \`SEC-104\` (privileged prod), \`SEC-105\` (least privilege + IMDS hop limit)
- [ ] Record & run Demo 5 leaked-credential drill (\`SEC-106\`: detect, revoke, investigate, rotate, audit, prevent)
- [ ] Finalize \`architecture/threat-model.md\` & write \`security/assessment-report.md\`
- [ ] Destroy or log single overnight decision in daily log

## Evidence
- \`evidence/security/SEC-101\` through \`SEC-106-leaked-credential-drill.md\`
- \`architecture/threat-model.md\` (final)
- \`security/assessment-report.md\`"

ensure_issue \
  "Tue 29 Dec: Performance day (k6 baseline/stress, HPA, bottleneck & SLOs)" \
  "Phase 4: Security + Performance" \
  "perf,obs,k8s,aws" \
  "Backlog" "Week 4: Prove & Release" "P1 Must" "~\$1.50" "2026-12-29" "2026-12-29" \
  "## Goal
Measure real platform capacity & first bottleneck under k6 stress with HPA scaling, finalize measured SLOs + error-budget policy, and prove Prometheus alerts fire & resolve.

## Checklist
- [ ] Configure HPA on \`miniflux-web\` (2..6 replicas, 60% CPU) + Argo CD \`ignoreDifferences\`
- [ ] Run k6 baseline (20 VUs, 5m) & stress ramp (20 -> 50 -> 100 -> 200 VUs)
- [ ] Prove first bottleneck with metrics, apply one targeted fix, re-run stress (before/after)
- [ ] Finalize \`observability/slo.md\` + error-budget policy + \`observability/alerts/\` PrometheusRules
- [ ] Prove at least one alert fires & resolves (\`MON-101-alert-fired.png\`)
- [ ] Write \`evidence/performance/report.md\`

## Evidence
- \`evidence/performance/PERF-101-baseline.json\`, \`PERF-102-stress.json\`, \`PERF-103-after-fix.json\`
- \`evidence/performance/PERF-104-hpa-timeline.md\`, \`evidence/performance/report.md\`
- \`evidence/monitoring/MON-101-alert-fired.png\`"

ensure_issue \
  "Gate 4: Security + Performance Gate" \
  "Phase 4: Security + Performance" \
  "security,perf,obs,docs" \
  "Backlog" "Week 4: Prove & Release" "P0 Gate" "\$0" "2026-12-29" "2026-12-29" \
  "## Gate 4 Criteria (Tue 29 Dec)
- [ ] Security: \`SEC-101\`..\`SEC-105\` + leaked-credential drill (\`SEC-106\`) complete
- [ ] Baseline: thresholds pass at 20 VUs, JSON saved
- [ ] Stress: real limit named with stage & breached metric
- [ ] HPA: scale-up and scale-down proven with timestamps
- [ ] Bottleneck: one measured fix with before/after numbers
- [ ] Alerts: at least one Prometheus alert proven to fire & resolve"

# --- Week 4: Phase 5 (Recovery + Operations + Leadership) ---
ensure_issue \
  "Wed 30 Dec: Recovery day (canary rollback, RDS PITR & 3 fault injections)" \
  "Phase 5: Recovery + Operations + Leadership" \
  "dr,ops,k8s,aws" \
  "Backlog" "Week 4: Prove & Release" "P1 Must" "~\$2.50" "2026-12-30" "2026-12-30" \
  "## Goal
Prove automated canary rollback, RDS point-in-time recovery with measured RTO/RPO + integrity check, and 3 controlled fault injections with MTTR (Demo 4 material).

## Checklist
- [ ] Argo Rollouts canary + Job AnalysisTemplate: good promotion & auto-rollback on bad release (\`REC-101\`, ADR-013)
- [ ] RDS PITR after \`DELETE FROM entries;\`: restore, re-point ESO, \`integrity.sql\`, measure RTO/RPO (\`REC-102\`)
- [ ] Fault injection 1 (EC2 worker termination), 2 (bad NetworkPolicy via git), 3 (bad release) -> \`REC-103\`..\`REC-105\`
- [ ] Update \`disaster-recovery/runbooks/\` & \`disaster-recovery/rto-rpo.csv\`
- [ ] Clean up restored RDS + destroy EKS stack + update cost ledger

## Evidence
- \`evidence/recovery/REC-101\` through \`REC-105\`
- \`disaster-recovery/rto-rpo.csv\` & updated runbooks
- ADR-013"

ensure_issue \
  "Thu 31 Dec: Operations day (incidents, compliance, access review & IAM tighten)" \
  "Phase 5: Recovery + Operations + Leadership" \
  "ops,security,docs" \
  "Backlog" "Week 4: Prove & Release" "P1 Must" "\$0" "2026-12-31" "2026-12-31" \
  "## Goal
Convert recovery drills into blameless incident reports + postmortem, publish CIS/NIST/ISO compliance mapping & ops policies, and tighten \`gha-apply\` via IAM Access Analyzer (closing the 14 Dec exception).

## Checklist
- [ ] Write SEV1-SEV4 table in \`docs/operations.md\`
- [ ] Write \`incidents/incident-001..003.md\` + 1 full postmortem in \`incidents/postmortems/\` (AI-off)
- [ ] Write \`architecture/failure-analysis.md\` (SPOFs + recovery times)
- [ ] Write \`security/compliance/control-mapping.md\` (~20 controls mapped to CIS K8s, NIST CSF 2.0, ISO 27001:2022 — all IDs verified)
- [ ] Write \`docs/vulnerability-policy.md\` & \`docs/access-review.md\` (+ execute real access review)
- [ ] Run IAM Access Analyzer policy generation on \`gha-apply\` from CloudTrail, apply narrower policy, close 14 Dec exception

## Evidence
- \`incidents/\`, \`architecture/failure-analysis.md\`, \`security/compliance/control-mapping.md\`
- \`docs/vulnerability-policy.md\`, \`docs/access-review.md\`
- \`evidence/security/SEC-107-iam-least-privilege.md\`"

ensure_issue \
  "Sat 2 Jan: Leadership day (diagrams, standards, handover, onboarding & deck)" \
  "Phase 5: Recovery + Operations + Leadership" \
  "docs,ops,ai" \
  "Backlog" "Week 4: Prove & Release" "P1 Must" "\$0" "2027-01-02" "2027-01-02" \
  "## Goal
Package architecture, engineering standards, governance, handover, fresh-clone-tested onboarding, PR review examples, review deck, and walkthrough video.

## Checklist
- [ ] Finalize \`architecture/aws.png\`, \`architecture/azure.png\`, \`architecture/trust-boundaries.md\`
- [ ] Write \`docs/engineering-standards.md\` (AI-off, grounded in 3-engineers scenarios), \`docs/exception-process.md\`, \`docs/escalation-matrix.md\`
- [ ] Write \`docs/handover.md\` & \`docs/onboarding.md\` (test onboarding from a fresh clone AI-off!)
- [ ] Index 8+ ADRs in \`architecture/adr/README.md\` & collect 3 PR reviews in \`docs/pr-review-examples.md\`
- [ ] Build <=10-slide architecture review deck & <=8-min walkthrough video (buffer-eligible if short on time)
- [ ] Run 20-min AI mock leadership interview (\`prompts/mock-leadership.md\`)

## Evidence
- Leadership docs listed above
- \`evidence/week4-report.md\`"

ensure_issue \
  "Gate 5: Recovery + Operations + Leadership Gate" \
  "Phase 5: Recovery + Operations + Leadership" \
  "dr,ops,docs" \
  "Backlog" "Week 4: Prove & Release" "P0 Gate" "\$0" "2027-01-02" "2027-01-02" \
  "## Gate 5 Criteria (Sat 2 Jan)
- [ ] Rollback: \`REC-101\` complete
- [ ] Database restore: \`REC-102\` (cloud PITR) + \`REC-001\` (local) with measured RTO & RPO
- [ ] Incidents: 3 incident reports + 1 postmortem with owned actions
- [ ] Governance: control mapping, vulnerability policy, access review, and exceptions current
- [ ] Leadership: standards, exception process, escalation matrix, handover, tested onboarding, PR review examples, 8+ ADRs"

# --- Week 4: Phase 6 (Release) ---
ensure_issue \
  "Mon 4 Jan: Record 5 demos, final AWS teardown to \$0 & AI Part 0 retake" \
  "Phase 6: Release" \
  "aws,finops,docs,ai" \
  "Backlog" "Week 4: Prove & Release" "P1 Must" "~\$1.50" "2027-01-04" "2027-01-04" \
  "## Goal
Record all 5 redacted demo videos (<5m each), prove tightened \`gha-apply\` end-to-end, tear down 100% of AWS (including bootstrap) before 6 Jan credit expiry, and retake AI Part 0.

## Checklist
- [ ] Record 5 demos (redacted: no account IDs, IPs, emails) & index links in \`evidence/demos.md\`
- [ ] Prove tightened \`gha-apply\` with full apply + destroy
- [ ] Final AWS teardown to \$0: dev stack -> export CloudTrail/GuardDuty -> delete ECR -> migrate bootstrap state local & destroy bootstrap -> delete IAM access keys
- [ ] Confirm Tag Editor empty for \`Project=miniflux-platform\` across all regions
- [ ] Record final AWS ledger row & retake AI Part 0 (\`prompts/part0-retake-2027-01-04.md\`)

## Evidence
- \`evidence/demos.md\`
- \`evidence/cloud/AWS-100-final-teardown.md\`
- \`prompts/part0-retake-2027-01-04.md\`"

ensure_issue \
  "Tue 5 Jan: Release v1.0.0 freeze, repo clean, link check & signed tag" \
  "Phase 6: Release" \
  "ci,security,docs" \
  "Backlog" "Week 4: Prove & Release" "P1 Must" "\$0" "2027-01-05" "2027-01-05" \
  "## Goal
Feature freeze, final hiring-manager-ready README, full-history secret & PII audit, automated link check, final green CI, and SSH-signed GitHub Release \`v1.0.0\`.

## Checklist
- [ ] Write final \`README.md\` with measured results table, diagrams, demo links, evidence index, quickstart, known gaps, and AI F6 table
- [ ] Run full-history Betterleaks scan + regex sweep for 12-digit AWS account IDs / tenant IDs / IPs / emails
- [ ] Verify zero tracked \`.tfstate\`, \`.dump\`, \`kubeconfig\`, or \`.env\` files; prune stale branches
- [ ] Verify all markdown internal & external links resolve cleanly
- [ ] Confirm Azure dev destroyed (bootstrap only for buffer) & final PR green on GitHub + Azure DevOps
- [ ] Create SSH-signed tag \`v1.0.0\` and publish GitHub Release

## Evidence
- GitHub Release \`v1.0.0\`
- Final \`README.md\` & \`docs/acceptance-tracker.md\`"

ensure_issue \
  "Gate 6: Production Release v1.0.0 Gate" \
  "Phase 6: Release" \
  "docs,security,finops" \
  "Backlog" "Week 4: Prove & Release" "P0 Gate" "\$0" "2027-01-05" "2027-01-05" \
  "## Gate 6 Criteria (Tue 5 Jan)
- [ ] Release: \`v1.0.0\` tagged, SSH-signed, and published
- [ ] Clouds: AWS at \$0 (zero resources); Azure has bootstrap only
- [ ] Evidence: every README link verified working
- [ ] Clean: full-history secret scan clean; zero sensitive files tracked
- [ ] Tracker: all 61 items in \`docs/acceptance-tracker.md\` ticked or logged as known gaps
- [ ] Final AI hiring-manager README review + F-scorecard complete"

echo ""
log "Summary (dry-run=${DRY_RUN}):"
log "  Week 1 backfilled: 6 issues (#1, #3-#7) -> Done"
log "  Issue #8 upgraded: Mon 14 Dec -> In Progress"
log "  Remaining 22 issues: ${CREATED_COUNT} to create / created, ${EXISTING_COUNT} already existed (fields synced)"
echo ""
log "Manual 30-second UI step (GitHub CLI cannot create ProjectV2 views):"
log "  Open https://github.com/users/${OWNER}/projects/${PROJECT_NUMBER} -> '+ New view' -> 'Roadmap'"
log "  Set Date fields to 'Start Date' / 'Target date' and Group by 'Sprint' -> Save."
