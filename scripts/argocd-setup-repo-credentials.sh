#!/bin/bash
# Update ArgoCD repository credentials using GITHUB_USER and GITHUB_PAT.
# Creates the secret in namespace argocd (required for ArgoCD to use it).
#
# Usage: export GITHUB_USER=<your-github-username> GITHUB_PAT=<your-personal-access-token>
#        export KUBECONFIG=~/.kube/config-aws-k8s
#        ./scripts/argocd-setup-repo-credentials.sh
#
# Important: Use your GitHub *username* (the account that owns the PAT), not the org name.
# PAT must have repo scope (classic) or Contents read + Metadata read (fine-grained),
# and for org repos the token must be authorized for the org in GitHub.
set -e

REPO_URL="${ARGOCD_REPO_URL:-https://github.com/ai-engineering-lab/edge-ai-dev-architecture.git}"
SECRET_NAME="repo-edge-ai-dev-architecture"
# ArgoCD reads repository secrets only from the argocd namespace
NAMESPACE="${ARGOCD_NAMESPACE:-argocd}"

echo "=========================================="
echo "ArgoCD: Update repo credentials"
echo "=========================================="
echo "  Repo URL: $REPO_URL"
echo "  Secret:   $SECRET_NAME (namespace: $NAMESPACE)"
echo ""

[ -z "$KUBECONFIG" ] && [ -f ~/.kube/config-aws-k8s ] && export KUBECONFIG=~/.kube/config-aws-k8s
if [ -z "$KUBECONFIG" ]; then
  echo "Set KUBECONFIG (e.g. export KUBECONFIG=~/.kube/config-aws-k8s)"
  exit 1
fi

if [ -z "${GITHUB_USER}" ] || [ -z "${GITHUB_PAT}" ]; then
  echo "Set GITHUB_USER and GITHUB_PAT (e.g. in ~/.zshrc then: source ~/.zshrc)"
  echo "  GITHUB_USER = your GitHub username (account that owns the PAT), not the org name"
  echo "  GITHUB_PAT  = Personal Access Token with repo access to this repository"
  exit 1
fi

echo "Using GITHUB_USER: $GITHUB_USER"
kubectl delete secret "$SECRET_NAME" -n "$NAMESPACE" --ignore-not-found 2>/dev/null || true

kubectl create secret generic "$SECRET_NAME" \
  -n "$NAMESPACE" \
  --from-literal=url="$REPO_URL" \
  --from-literal=username="$GITHUB_USER" \
  --from-literal=password="$GITHUB_PAT"

kubectl label secret "$SECRET_NAME" -n "$NAMESPACE" argocd.argoproj.io/secret-type=repository --overwrite

echo ""
echo "Done. ArgoCD will use these credentials for $REPO_URL"
echo "Refresh the ai-poc-container app in ArgoCD UI to sync."
echo ""
