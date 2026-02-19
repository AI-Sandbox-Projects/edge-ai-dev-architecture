#!/bin/bash
# Add Demo app to ArgoCD.
# Option A (Demo repo): Add deploy/ to https://github.com/ai-engineering-lab/Demo first, then:
#   ./scripts/argocd-add-demo.sh
# Option B (this repo): Use manifests from this repo (demo-deploy/). Push demo-deploy/ first, then:
#   ./scripts/argocd-add-demo.sh --from-this-repo
#   REVISION=feature/install-argocd ./scripts/argocd-add-demo.sh --from-this-repo   # if not on main
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FROM_THIS_REPO=false
for arg in "$@"; do
  case $arg in
    --from-this-repo) FROM_THIS_REPO=true; shift ;;
    -h|--help)
      echo "Usage: $0 [--from-this-repo]"
      echo "  --from-this-repo  Use edge-ai-dev-architecture repo path demo-deploy"
      echo "  (default)        Use Demo repo path deploy/ (add deploy/ to Demo repo first)"
      echo "  REVISION=<branch>  Use given branch (for --from-this-repo, default main)"
      exit 0 ;;
  esac
done

if [ "$FROM_THIS_REPO" = true ]; then
  APP_MANIFEST="$SCRIPT_DIR/argocd-application-demo-from-this-repo.yaml"
  echo "Using manifests from this repo (demo-deploy/)"
else
  APP_MANIFEST="$SCRIPT_DIR/argocd-application-demo.yaml"
  echo "Using Demo repo (path deploy/). Ensure deploy/ exists in https://github.com/ai-engineering-lab/Demo"
fi

echo "=========================================="
echo "ArgoCD: Add Demo Application"
echo "=========================================="
echo "  Manifest: $APP_MANIFEST"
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

# Optional: override targetRevision for --from-this-repo (e.g. REVISION=feature/install-argocd)
MANIFEST_FILE="$APP_MANIFEST"
if [ "$FROM_THIS_REPO" = true ] && [ -n "${REVISION:-}" ]; then
  sed "s|targetRevision: main|targetRevision: $REVISION|g" "$APP_MANIFEST" > "${APP_MANIFEST}.tmp"
  MANIFEST_FILE="${APP_MANIFEST}.tmp"
  echo "Using revision: $REVISION"
fi

echo "Applying ArgoCD Application..."
kubectl apply -f "$MANIFEST_FILE"
[ "$MANIFEST_FILE" != "$APP_MANIFEST" ] && rm -f "$MANIFEST_FILE"
echo ""
echo "Done. Sync in ArgoCD UI or: argocd app sync demo"
echo "App URL (NodePort 30089): http://<master-ip>:30089"
echo "Image: aiengineeringlab/demo:latest (build from Demo repo and push when ready)"
echo ""
