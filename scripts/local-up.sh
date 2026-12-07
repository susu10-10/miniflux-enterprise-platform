#!/usr/bin/env bash
set -euo pipefail

# -----------------------------------------------------------------------------
# local-up.sh — Provision the local 2-node kind cluster and base namespaces.
# Target: full build completed in under 5 minutes (300 seconds).
# -----------------------------------------------------------------------------

# this is the script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# kubernetes cluster configuration name and manifest file path
CLUSTER_NAME="miniflux"
KIND_CONFIG="${REPO_ROOT}/kubernetes/overlays/local/kind-config.yaml"
NAMESPACES_MANIFEST="${REPO_ROOT}/kubernetes/base/namespaces.yaml"
READY_TIMEOUT="180s"
MAX_SECONDS=300

START_TIME="$(date +%s)"

# checks if docker is installed and running
echo "==> Checking Docker daemon..."
if ! docker info >/dev/null 2>&1; then
  echo "ERROR: Docker is not running or not reachable by $(whoami). Start Docker and retry." >&2
  exit 1
fi

# verifying the required manifest files are present

echo "==> Verifying required manifests..."
for manifest in "${KIND_CONFIG}" "${NAMESPACES_MANIFEST}"; do
  if [[ ! -f "${manifest}" ]]; then
    echo "ERROR: Missing required manifest: ${manifest}" >&2
    exit 1
  fi
done

# checking if the cluster is already installed
echo "==> Checking for existing kind cluster '${CLUSTER_NAME}'..."
if kind get clusters | grep -qx "${CLUSTER_NAME}"; then
  echo "ERROR: Cluster '${CLUSTER_NAME}' already exists. Run scripts/local-down.sh first for a clean rebuild." >&2
  exit 1
fi

# if not, then proceed to spin up the cluster
echo "==> Creating kind cluster '${CLUSTER_NAME}' from ${KIND_CONFIG}..."
kind create cluster --name "${CLUSTER_NAME}" --config "${KIND_CONFIG}"

# giving the cluster time to fully initalize
echo "==> Waiting for all nodes to report Ready (timeout: ${READY_TIMEOUT})..."
kubectl --context "kind-${CLUSTER_NAME}" wait \
  --for=condition=Ready nodes --all \
  --timeout="${READY_TIMEOUT}"

# applying the namespace manifest configuratation
echo "==> Applying base namespaces from ${NAMESPACES_MANIFEST}..."
kubectl --context "kind-${CLUSTER_NAME}" apply -f "${NAMESPACES_MANIFEST}"

END_TIME="$(date +%s)"
ELAPSED="$((END_TIME - START_TIME))"
MINUTES="$((ELAPSED / 60))"
SECONDS_REM="$((ELAPSED % 60))"

# print out the cluster information and time it took
echo ""
echo "==> Cluster '${CLUSTER_NAME}' is up and ready."
kubectl --context "kind-${CLUSTER_NAME}" get nodes -o wide
echo ""
kubectl --context "kind-${CLUSTER_NAME}" get ns --show-labels
echo ""
echo "==> Elapsed time: ${MINUTES}m ${SECONDS_REM}s (${ELAPSED}s)"

# checking if the time it took elasped past 5 minutes threshold
if (( ELAPSED >= MAX_SECONDS )); then
  echo "WARNING: Rebuild exceeded 5-minute target (${ELAPSED}s >= ${MAX_SECONDS}s)." >&2
fi
