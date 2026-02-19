#!/bin/bash
# Add Edge AI Dev project to ArgoCD (GitOps from this repo).
# Usage: export KUBECONFIG=~/.kube/config-aws-k8s && ./scripts/argocd-add-edge-ai-dev.sh
# Optional: REVISION=feature/install-argocd ./scripts/argocd-add-edge-ai-dev.sh  (to use a branch other than main)

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
APP_MANIFEST="$SCRIPT_DIR/argocd-application-edge-ai-dev.yaml"

# Override Git branch/revision (default: main)
TARGET_REVISION="${REVISION:-main}"

echo "=========================================="
echo "ArgoCD: Add Edge AI Dev Application"
echo "=========================================="
echo "  Repo:  https://github.com/ai-engineering-lab/edge-ai-dev-architecture.git"
echo "  Path:  edge-ai-dev/helm/edge-ai-dev"
echo "  Rev:   $TARGET_REVISION"
echo "  NS:    namespace-dev"
echo ""

if [ -z "$KUBECONFIG" ] && [ ! -f ~/.kube/config-aws-k8s ]; then
    echo "Set KUBECONFIG (e.g. export KUBECONFIG=~/.kube/config-aws-k8s)"
    exit 1
fi
[ -z "$KUBECONFIG" ] && export KUBECONFIG=~/.kube/config-aws-k8s

if ! kubectl get namespace argocd &>/dev/null; then
    echo "ArgoCD namespace not found. Install first: ./scripts/install-argocd.sh"
    exit 1
fi

# Optional: patch revision if different from main
if [ "$TARGET_REVISION" != "main" ]; then
    echo "Using revision: $TARGET_REVISION"
    sed "s|targetRevision: main|targetRevision: $TARGET_REVISION|g" "$APP_MANIFEST" > "${APP_MANIFEST}.tmp"
    MANIFEST="${APP_MANIFEST}.tmp"
else
    MANIFEST="$APP_MANIFEST"
fi

echo "Applying ArgoCD Application..."
kubectl apply -f "$MANIFEST"
[ "$MANIFEST" != "$APP_MANIFEST" ] && rm -f "$MANIFEST"

echo ""
echo "Done. Open ArgoCD UI and sync 'edge-ai-dev', or run:"
echo "  argocd app sync edge-ai-dev"
echo ""
echo "Check status: kubectl get application -n argocd edge-ai-dev"
echo "App URL (after sync): http://<master-ip>:30088"
echo ""
