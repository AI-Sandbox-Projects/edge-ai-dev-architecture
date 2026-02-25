#!/usr/bin/env bash
# Quick access to ai-poc-container (SOC ML Hub). Run with tunnel active: ./connect-k8s.sh (other terminal).
# Usage:
#   ./scripts/access-ai-poc-container.sh          # port-forward and print URL (foreground)
#   ./scripts/access-ai-poc-container.sh --url    # print NodePort URL only (no port-forward)
#   ./scripts/access-ai-poc-container.sh --open   # port-forward in background and open browser (macOS)
set -e

NAMESPACE="${NAMESPACE:-namespace-dev}"
SVC="${SVC:-ai-poc-container}"
LOCAL_PORT="${LOCAL_PORT:-30199}"
SVC_PORT=80

if ! kubectl get ns "$NAMESPACE" &>/dev/null; then
  echo "Namespace $NAMESPACE not found. Is the app deployed? (ArgoCD sync?)"
  exit 1
fi

if [[ "${1:-}" == "--url" ]]; then
  NODE=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="ExternalIP")].address}')
  [[ -z "$NODE" ]] && NODE=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
  echo "NodePort URL: http://${NODE}:30199"
  echo "(Ensure SSH tunnel or network allows access to node port 30199.)"
  exit 0
fi

if [[ "${1:-}" == "--open" ]]; then
  if ! kubectl get svc -n "$NAMESPACE" "$SVC" &>/dev/null; then
    echo "Service $SVC not found in $NAMESPACE."
    exit 1
  fi
  kubectl port-forward -n "$NAMESPACE" "svc/$SVC" "$LOCAL_PORT:$SVC_PORT" &
  PF_PID=$!
  sleep 2
  echo "Port-forward running (PID $PF_PID). Opening http://localhost:$LOCAL_PORT"
  open "http://localhost:$LOCAL_PORT" 2>/dev/null || xdg-open "http://localhost:$LOCAL_PORT" 2>/dev/null || echo "Open http://localhost:$LOCAL_PORT"
  echo "To stop port-forward: kill $PF_PID"
  exit 0
fi

# Default: foreground port-forward
if ! kubectl get svc -n "$NAMESPACE" "$SVC" &>/dev/null; then
  echo "Service $SVC not found in $NAMESPACE. Deploy the app (ArgoCD sync) first."
  exit 1
fi
echo "Port-forward: localhost:$LOCAL_PORT -> $NAMESPACE/svc/$SVC:$SVC_PORT"
echo "Open: http://localhost:$LOCAL_PORT"
echo "(Ctrl+C to stop)"
exec kubectl port-forward -n "$NAMESPACE" "svc/$SVC" "$LOCAL_PORT:$SVC_PORT"
