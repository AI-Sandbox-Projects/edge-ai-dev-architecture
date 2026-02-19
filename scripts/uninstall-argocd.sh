#!/usr/bin/env bash
# Tear down ArgoCD from the cluster.
# Usage: ./scripts/uninstall-argocd.sh [--crds]
#   --crds  Also delete ArgoCD CRDs (Application, ApplicationSet, AppProject, etc.).

set -e
ARGOCD_NAMESPACE="argocd"
DELETE_CRDS=false
[ "$1" = "--crds" ] && DELETE_CRDS=true

if ! command -v kubectl &>/dev/null; then
    echo "kubectl not found"
    exit 1
fi

echo "Tearing down ArgoCD (namespace: $ARGOCD_NAMESPACE)..."
kubectl delete namespace "$ARGOCD_NAMESPACE" --ignore-not-found --wait --timeout=120s
echo "Namespace $ARGOCD_NAMESPACE deleted."

if [ "$DELETE_CRDS" = true ]; then
    echo "Deleting ArgoCD CRDs..."
    CRDS=$(kubectl get crd -o name 2>/dev/null | grep -E 'argoproj\.io|argocd' || true)
    if [ -n "$CRDS" ]; then
        echo "$CRDS" | xargs kubectl delete --timeout=60s 2>/dev/null || true
    fi
    echo "Done."
fi
echo "ArgoCD tear-down complete."
