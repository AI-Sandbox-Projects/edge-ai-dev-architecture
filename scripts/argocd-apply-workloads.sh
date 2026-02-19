#!/usr/bin/env bash
# Apply ArgoCD workloads (Deployments, StatefulSets, Services, etc.) without CRDs.
# Use when the namespace exists but no pods are running (server-side apply skipped workloads).
# Run with: export KUBECONFIG=~/.kube/config-aws-k8s && ./scripts/argocd-apply-workloads.sh

set -e
URL="https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml"

CTX=$(kubectl config current-context 2>/dev/null || true)
SERVER=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}' 2>/dev/null || true)
echo "Context: $CTX"
echo "Server:  $SERVER"
if [[ "$SERVER" != *"127.0.0.1"* ]] && [[ "$SERVER" != *"localhost"* ]]; then
    echo "WARNING: Server is not 127.0.0.1 (tunnel). Set KUBECONFIG=~/.kube/config-aws-k8s and run connect-k8s.sh in another terminal."
fi
echo ""

WORKLOAD_FILE="${TMPDIR:-/tmp}/argocd-workloads-$$.yaml"
trap "rm -f '$WORKLOAD_FILE'" EXIT

echo "Fetching manifest and filtering out CRDs..."
curl -sSL "$URL" | awk '
    /^---$/ {
        if (buf != "" && !crd_doc(buf)) print buf "---"
        buf = ""; next
    }
    { buf = buf $0 "\n" }
    END {
        if (buf != "" && !crd_doc(buf)) print buf
    }
    function crd_doc(d) {
        return (d ~ /apiextensions\.k8s\.io/ && d ~ /CustomResourceDefinition/) || d ~ /kind:[[:space:]]*CustomResourceDefinition/
    }
' > "$WORKLOAD_FILE"

echo "Applying from file (same cluster)..."
kubectl apply -f "$WORKLOAD_FILE"

echo ""
echo "Deployments in argocd namespace:"
kubectl get deployments -n argocd
echo ""
echo "Wait 1–2 minutes, then: kubectl get pods -n argocd"
