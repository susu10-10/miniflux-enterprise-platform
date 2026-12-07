#!/usr/bin/env bash
set -euo pipefail

# -----------------------------------------------------------------------------
# local-down.sh — Tear down the local kind cluster cleanly.
# -----------------------------------------------------------------------------

CLUSTER_NAME="miniflux"

# checking if docker is running
echo "==> Checking Docker daemon..."
if ! docker info >/dev/null 2>&1; then
  echo "ERROR: Docker is not running or not reachable by $(whoami)." >&2
  exit 1
fi

# tear down the cluster
echo "==> Deleting kind cluster '${CLUSTER_NAME}'..."
kind delete cluster --name "${CLUSTER_NAME}"

echo "==> Cluster '${CLUSTER_NAME}' deleted."
