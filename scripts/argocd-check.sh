#!/usr/bin/env bash
# Quick check: ArgoCD namespace, argocd-server Service, Endpoints, and Pods.
# Run with: export KUBECONFIG=~/.kube/config-aws-k8s && ./scripts/argocd-check.sh

set -e
NAMESPACE="${ARGOCD_NAMESPACE:-argocd}"

echo "=== ArgoCD namespace: $NAMESPACE ==="
kubectl get ns "$NAMESPACE" 2>/dev/null || { echo "Namespace $NAMESPACE not found."; exit 1; }

echo ""
echo "=== Service argocd-server ==="
kubectl get svc argocd-server -n "$NAMESPACE" 2>/dev/null || echo "Service argocd-server not found. Apply: kubectl apply -f scripts/argocd-server-service.yaml"

echo ""
echo "=== Endpoints for argocd-server (must have addresses for port-forward/NodePort to work) ==="
kubectl get endpoints argocd-server -n "$NAMESPACE" 2>/dev/null || true

echo ""
echo "=== Pods (argocd-server; must be Running for endpoints) ==="
kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/name=argocd-server 2>/dev/null || true

echo ""
echo "=== Deployments & StatefulSets (controllers that create pods) ==="
kubectl get deployments,statefulsets -n "$NAMESPACE" 2>/dev/null || true
echo ""
echo "=== Deployment status (DESIRED/READY; if 0/0, pods are not starting) ==="
kubectl get deployments -n "$NAMESPACE" -o custom-columns='NAME:.metadata.name,DESIRED:.spec.replicas,CURRENT:.status.replicas,READY:.status.readyReplicas' 2>/dev/null || true
kubectl get statefulsets -n "$NAMESPACE" -o custom-columns='NAME:.metadata.name,DESIRED:.spec.replicas,CURRENT:.status.replicas,READY:.status.readyReplicas' 2>/dev/null || true

echo ""
echo "=== All pods in $NAMESPACE ==="
kubectl get pods -n "$NAMESPACE" 2>/dev/null || true

echo ""
echo "=== Recent events in $NAMESPACE (why pods might not be starting) ==="
kubectl get events -n "$NAMESPACE" --sort-by='.lastTimestamp' 2>/dev/null | tail -20
