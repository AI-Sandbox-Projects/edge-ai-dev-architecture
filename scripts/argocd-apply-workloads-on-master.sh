#!/usr/bin/env bash
# Run THIS SCRIPT ON THE K8s MASTER (SSH into the node, then run it).
# It applies ArgoCD workloads (no CRDs) using the master's kubectl, so the correct cluster is always used.
# Copy to master: scp -i ~/.ssh/k8s-cluster-key scripts/argocd-apply-workloads-on-master.sh ubuntu@<MASTER_IP>:~/
# Then on master: chmod +x argocd-apply-workloads-on-master.sh && ./argocd-apply-workloads-on-master.sh

set -e
URL="https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml"

echo "Applying ArgoCD workloads (excluding CRDs) on this cluster..."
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
' | kubectl apply -f -

echo ""
echo "Deployments:"
kubectl get deployments -n argocd
echo ""
echo "Wait 1-2 min then: kubectl get pods -n argocd"
