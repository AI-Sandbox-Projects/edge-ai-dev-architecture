#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer
# install-argocd.sh
# Install ArgoCD on the current Kubernetes cluster (e.g. AWS K8s from this project).
# Usage: ./install-argocd.sh [--no-nodeport]
#   --no-nodeport  Do not patch argocd-server to NodePort (use kubectl port-forward to access UI).

set -e

ARGOCD_NAMESPACE="argocd"
ARGOCD_INSTALL_URL="https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml"
ARGOCD_SERVER_NODEPORT="${ARGOCD_SERVER_NODEPORT:-30080}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PATCH_NODEPORT=true
[ "$1" = "--no-nodeport" ] && PATCH_NODEPORT=false

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=========================================="
echo "ArgoCD Installation"
echo "=========================================="
echo "  Namespace: $ARGOCD_NAMESPACE"
echo "  Install:   $ARGOCD_INSTALL_URL"
echo "  NodePort:  $([ "$PATCH_NODEPORT" = true ] && echo "$ARGOCD_SERVER_NODEPORT" || echo "disabled (use port-forward)")"
echo ""

# Check kubectl
if ! command -v kubectl &>/dev/null; then
    echo -e "${RED}❌ kubectl not found${NC}"
    exit 1
fi

# Check cluster access
if ! kubectl cluster-info &>/dev/null; then
    echo -e "${RED}❌ Cannot reach cluster. Set KUBECONFIG and ensure tunnel is running (e.g. ./connect-k8s.sh).${NC}"
    exit 1
fi

# Create namespace and apply install manifest
# Use server-side apply to avoid CRD "metadata.annotations: Too long" (256KB limit)
echo -e "${YELLOW}Applying ArgoCD install manifest (server-side apply)...${NC}"
kubectl create namespace "$ARGOCD_NAMESPACE" 2>/dev/null || true
# Upstream manifest expects -n argocd; without it, namespaced resources land in default.
kubectl apply -n "$ARGOCD_NAMESPACE" -f "$ARGOCD_INSTALL_URL" --server-side --force-conflicts

# Server-side apply can sometimes skip Deployments/StatefulSets in a single large manifest.
# If argocd-server Deployment is missing, re-apply once to create workloads.
if ! kubectl get deployment argocd-server -n "$ARGOCD_NAMESPACE" &>/dev/null; then
    echo -e "${YELLOW}Deployments not found after first apply. Re-applying to create workloads...${NC}"
    kubectl apply -n "$ARGOCD_NAMESPACE" -f "$ARGOCD_INSTALL_URL" --server-side --force-conflicts
fi
# If Deployments still missing (server-side apply often skips them in large manifests),
# apply namespace-scoped resources (no CRDs) with client-side apply so workloads are created.
if ! kubectl get deployment argocd-server -n "$ARGOCD_NAMESPACE" &>/dev/null; then
    echo -e "${YELLOW}Applying workloads with client-side apply (excluding CRDs)...${NC}"
    if command -v curl &>/dev/null; then
        curl -sSL "$ARGOCD_INSTALL_URL" | awk '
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
        ' | kubectl apply -n "$ARGOCD_NAMESPACE" -f - 2>/dev/null || true
    fi
fi
if ! kubectl get deployment argocd-server -n "$ARGOCD_NAMESPACE" &>/dev/null; then
    echo -e "${RED}❌ ArgoCD workloads (Deployments) were not created. Common causes:${NC}"
    echo "  - Apply without server-side to see errors: kubectl apply -f $ARGOCD_INSTALL_URL"
    echo "  - Check: kubectl get all -n $ARGOCD_NAMESPACE"
    exit 1
fi

echo ""
echo -e "${YELLOW}Waiting for ArgoCD pods to be ready (may take 1–2 minutes)...${NC}"
kubectl wait --for=condition=Available deployment/argocd-server -n "$ARGOCD_NAMESPACE" --timeout=300s 2>/dev/null || true
kubectl wait --for=condition=Available deployment/argocd-repo-server -n "$ARGOCD_NAMESPACE" --timeout=300s 2>/dev/null || true
kubectl wait --for=condition=Available deployment/argocd-applicationset-controller -n "$ARGOCD_NAMESPACE" --timeout=300s 2>/dev/null || true

# Ensure argocd-server Service exists (server-side apply sometimes skips Services)
echo -e "${YELLOW}Waiting for argocd-server service...${NC}"
for i in $(seq 1 30); do
    if kubectl get svc argocd-server -n "$ARGOCD_NAMESPACE" &>/dev/null; then
        break
    fi
    if [ $i -eq 15 ]; then
        echo -e "${YELLOW}Re-applying manifest to create any missing resources...${NC}"
        kubectl apply -n "$ARGOCD_NAMESPACE" -f "$ARGOCD_INSTALL_URL" --server-side --force-conflicts 2>/dev/null || true
    fi
    sleep 2
done

FALLBACK_SVC="$SCRIPT_DIR/argocd-server-service.yaml"

# If still missing, apply fallback Service manifest (script dir)
if ! kubectl get svc argocd-server -n "$ARGOCD_NAMESPACE" &>/dev/null; then
    if [ -f "$FALLBACK_SVC" ]; then
        echo -e "${YELLOW}Creating argocd-server Service from fallback manifest...${NC}"
        sed "s/nodePort: 30080/nodePort: $ARGOCD_SERVER_NODEPORT/" "$FALLBACK_SVC" | kubectl apply -f -
        echo -e "${GREEN}✅ argocd-server Service created (NodePort $ARGOCD_SERVER_NODEPORT)${NC}"
    fi
fi

# Expose UI on NodePort (HTTPS). Prefer manifest: upstream Service has two ports; patching
# ports[0] sets HTTP (80) to NodePort and leaves HTTPS on a random port — use HTTPS-only Service.
if [ "$PATCH_NODEPORT" = true ]; then
    echo ""
    if kubectl get svc argocd-server -n "$ARGOCD_NAMESPACE" &>/dev/null; then
        if [ -f "$FALLBACK_SVC" ]; then
            echo -e "${YELLOW}Applying argocd-server NodePort (HTTPS → $ARGOCD_SERVER_NODEPORT)...${NC}"
            sed "s/nodePort: 30080/nodePort: $ARGOCD_SERVER_NODEPORT/" "$FALLBACK_SVC" | kubectl apply -f -
            echo -e "${GREEN}✅ ArgoCD UI: https://<MASTER_IP>:$ARGOCD_SERVER_NODEPORT (self-signed cert)${NC}"
        else
            SVC_TYPE=$(kubectl get svc argocd-server -n "$ARGOCD_NAMESPACE" -o jsonpath='{.spec.type}')
            if [ "$SVC_TYPE" != "NodePort" ]; then
                echo -e "${YELLOW}Patching argocd-server service to NodePort ($ARGOCD_SERVER_NODEPORT)...${NC}"
                kubectl patch svc argocd-server -n "$ARGOCD_NAMESPACE" -p "{\"spec\":{\"type\":\"NodePort\",\"ports\":[{\"port\":443,\"targetPort\":8080,\"nodePort\":$ARGOCD_SERVER_NODEPORT}]}}"
            fi
            echo -e "${GREEN}✅ ArgoCD server exposed on NodePort $ARGOCD_SERVER_NODEPORT${NC}"
        fi
    else
        echo -e "${YELLOW}⚠️  argocd-server service not found. Apply manually: kubectl apply -f scripts/argocd-server-service.yaml${NC}"
    fi
fi

# Get initial admin password
echo ""
echo -e "${YELLOW}Initial admin password (username: admin):${NC}"
kubectl -n "$ARGOCD_NAMESPACE" get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d
echo ""
echo ""

# Summary
echo "=========================================="
echo -e "${GREEN}✅ ArgoCD installed${NC}"
echo "=========================================="
echo ""
echo "  Namespace:  $ARGOCD_NAMESPACE"
echo "  Username:   admin"
echo "  Password:   (see above)"
echo ""
if [ "$PATCH_NODEPORT" = true ]; then
    echo "  Access UI:  https://<MASTER_IP>:$ARGOCD_SERVER_NODEPORT"
    echo "             (accept self-signed cert in browser)"
    echo "  Example:   https://\$(terraform output -raw master_node_public_ip):$ARGOCD_SERVER_NODEPORT"
else
    echo "  Access UI:  kubectl port-forward svc/argocd-server -n $ARGOCD_NAMESPACE 8443:443"
    echo "             Then open https://localhost:8443"
fi
echo ""
echo "  Change password: argocd account update-password (install argocd CLI first)"
echo ""
