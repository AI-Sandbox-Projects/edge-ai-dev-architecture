#!/bin/bash
# Add Unusual Login Detection app to ArgoCD.
# Usage: export KUBECONFIG=~/.kube/config-aws-k8s && ./scripts/argocd-add-unusual-login-detection.sh
# Optional: REVISION=feature/install-argocd ./scripts/argocd-add-unusual-login-detection.sh
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_MANIFEST="$SCRIPT_DIR/argocd-application-unusual-login-detection.yaml"

echo "=========================================="
echo "ArgoCD: Add Unusual Login Detection"
echo "=========================================="
echo "  Repo:  https://github.com/ai-engineering-lab/edge-ai-dev-architecture.git"
echo "  Path:  Unusual-Login-Detection/helm/unusual-login-detection"
echo "  NS:    namespace-dev"
echo ""

[ -z "$KUBECONFIG" ] && [ -f ~/.kube/config-aws-k8s ] && export KUBECONFIG=~/.kube/config-aws-k8s
if [ -z "$KUBECONFIG" ]; then
  echo "Set KUBECONFIG (e.g. export KUBECONFIG=~/.kube/config-aws-k8s)"
  exit 1
fi

if ! kubectl get namespace argocd &>/dev/null; then
  echo "ArgoCD namespace not found. Install first: ./scripts/install-argocd.sh"
  exit 1
fi

MANIFEST_FILE="$APP_MANIFEST"
if [ -n "${REVISION:-}" ]; then
  sed "s|targetRevision: main|targetRevision: $REVISION|g" "$APP_MANIFEST" > "${APP_MANIFEST}.tmp"
  MANIFEST_FILE="${APP_MANIFEST}.tmp"
  echo "Using revision: $REVISION"
fi

echo "Applying ArgoCD Application..."
kubectl apply -f "$MANIFEST_FILE"
[ "$MANIFEST_FILE" != "$APP_MANIFEST" ] && rm -f "$MANIFEST_FILE"

echo ""
echo "Done. Sync in ArgoCD UI or: argocd app sync unusual-login-detection"
echo "App URL (NodePort 30199): http://<master-ip>:30199"
echo ""
