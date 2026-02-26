#!/usr/bin/env bash
# Verify Terraform-provisioned instances (CPU master + GPU worker) and Kubernetes cluster.
# Run from repo root. For K8s checks, ensure KUBECONFIG is set and tunnel is up (e.g. ./connect-k8s.sh).
# Usage: ./scripts/verify-terraform-instances.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASS=0
FAIL=0

check_pass() { echo -e "${GREEN}  ✓ $*${NC}"; ((PASS++)) || true; }
check_fail() { echo -e "${RED}  ✗ $*${NC}"; ((FAIL++)) || true; }
check_skip() { echo -e "${YELLOW}  - $* (skipped)${NC}"; }

echo "=========================================="
echo "1. Terraform / EC2 instances"
echo "=========================================="

if command -v terraform &>/dev/null && [ -f main.tf ] || [ -f "$PROJECT_ROOT/main.tf" ]; then
  cd "$PROJECT_ROOT"
  MASTER_IP=$(terraform output -raw master_node_public_ip 2>/dev/null || true)
  WORKER_IPS=$(terraform output -json worker_nodes_public_ips 2>/dev/null | tr -d '[]"' | tr ',' ' ') || true
  if [ -n "$MASTER_IP" ]; then
    check_pass "Master node public IP: $MASTER_IP"
  else
    check_fail "Could not get master_node_public_ip (run terraform in $PROJECT_ROOT?)"
  fi
  if [ -n "$WORKER_IPS" ]; then
    check_pass "Worker node(s) public IP(s): $WORKER_IPS"
  else
    check_skip "No worker_nodes_public_ips (worker_count may be 0)"
  fi
else
  check_skip "terraform not in PATH or not in project with main.tf"
fi

echo ""
echo "=========================================="
echo "2. Kubernetes cluster (nodes)"
echo "=========================================="

if ! command -v kubectl &>/dev/null; then
  check_fail "kubectl not found"
else
  if ! kubectl get nodes --request-timeout=5s &>/dev/null; then
    check_fail "kubectl get nodes failed (set KUBECONFIG and/or run ./connect-k8s.sh tunnel)"
  else
    NODES=$(kubectl get nodes --no-headers 2>/dev/null | wc -l | tr -d ' ')
    READY=$(kubectl get nodes --no-headers 2>/dev/null | grep -c Ready || true)
    check_pass "Nodes: $READY/$NODES Ready"
    kubectl get nodes -o wide 2>/dev/null | sed 's/^/    /'
  fi
fi

echo ""
echo "=========================================="
echo "3. GPU (allocatable on worker)"
echo "=========================================="

if command -v kubectl &>/dev/null && kubectl get nodes --request-timeout=5s &>/dev/null; then
  GPU_LINE=$(kubectl get nodes -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.allocatable.nvidia\.com/gpu}{"\n"}{end}' 2>/dev/null || true)
  if [ -z "$GPU_LINE" ]; then
    check_fail "Could not get GPU allocatable"
  else
    HAS_GPU=0
    while IFS= read -r line; do
      node=$(echo "$line" | cut -f1)
      gpu=$(echo "$line" | cut -f2)
      if [ -n "$gpu" ] && [ "$gpu" != "<no value>" ]; then
        check_pass "GPU on $node: $gpu"
        HAS_GPU=1
      else
        echo "    $node: no GPU (expected for master)"
      fi
    done <<< "$GPU_LINE"
    if [ "$HAS_GPU" -eq 0 ]; then
      check_fail "No node reports nvidia.com/gpu (install driver + device plugin on worker?)"
    fi
  fi
else
  check_skip "kubectl not available or cluster unreachable"
fi

echo ""
echo "=========================================="
echo "4. NVIDIA device plugin (kube-system)"
echo "=========================================="

if command -v kubectl &>/dev/null && kubectl get nodes --request-timeout=5s &>/dev/null; then
  PLUGIN_PODS=$(kubectl get pods -n kube-system -l name=nvidia-device-plugin-ds --no-headers 2>/dev/null | wc -l | tr -d ' ')
  PLUGIN_RUNNING=$(kubectl get pods -n kube-system -l name=nvidia-device-plugin-ds --no-headers 2>/dev/null | grep -c "Running" || true)
  if [ "$PLUGIN_PODS" -eq 0 ]; then
    check_fail "No NVIDIA device plugin pods (apply scripts/nvidia-device-plugin-with-dev.yaml?)"
  elif [ "$PLUGIN_RUNNING" -lt "$PLUGIN_PODS" ]; then
    check_fail "NVIDIA device plugin: $PLUGIN_RUNNING/$PLUGIN_PODS Running"
    kubectl get pods -n kube-system -l name=nvidia-device-plugin-ds 2>/dev/null | sed 's/^/    /'
  else
    check_pass "NVIDIA device plugin: $PLUGIN_RUNNING pod(s) Running"
  fi
else
  check_skip "kubectl not available or cluster unreachable"
fi

echo ""
echo "=========================================="
echo "5. ai-poc-container (namespace-dev)"
echo "=========================================="

if command -v kubectl &>/dev/null && kubectl get nodes --request-timeout=5s &>/dev/null; then
  if kubectl get namespace namespace-dev &>/dev/null; then
    APP_PODS=$(kubectl get pods -n namespace-dev -l app.kubernetes.io/name=ai-poc-container --no-headers 2>/dev/null | wc -l | tr -d ' ')
    APP_RUNNING=$(kubectl get pods -n namespace-dev -l app.kubernetes.io/name=ai-poc-container --no-headers 2>/dev/null | grep -c "Running" || true)
    if [ "$APP_PODS" -eq 0 ]; then
      check_skip "No ai-poc-container pods (deploy via ArgoCD if needed)"
    elif [ "$APP_RUNNING" -lt 1 ]; then
      check_fail "ai-poc-container not Running"
      kubectl get pods -n namespace-dev -l app.kubernetes.io/name=ai-poc-container 2>/dev/null | sed 's/^/    /'
    else
      check_pass "ai-poc-container: 1 Running"
      kubectl get pods -n namespace-dev -l app.kubernetes.io/name=ai-poc-container -o wide 2>/dev/null | sed 's/^/    /'
    fi
  else
    check_skip "namespace namespace-dev not found"
  fi
else
  check_skip "kubectl not available or cluster unreachable"
fi

echo ""
echo "=========================================="
echo "Summary"
echo "=========================================="
echo -e "  ${GREEN}Pass: $PASS${NC}  ${RED}Fail: $FAIL${NC}"
if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
exit 0
