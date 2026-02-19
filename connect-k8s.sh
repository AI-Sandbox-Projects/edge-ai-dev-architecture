#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer
# Script to connect to AWS K8s cluster via SSH port forwarding

MASTER_IP=$(terraform output -raw master_node_public_ip 2>/dev/null || echo "35.183.208.187")
# Prefer .pem (AWS convention); fallback to no extension
if [ -f "$HOME/.ssh/k8s-cluster-key.pem" ]; then
    SSH_KEY="$HOME/.ssh/k8s-cluster-key.pem"
elif [ -f "$HOME/.ssh/k8s-cluster-key" ]; then
    SSH_KEY="$HOME/.ssh/k8s-cluster-key"
else
    SSH_KEY="$HOME/.ssh/k8s-cluster-key"
fi
KUBECONFIG_PATH="$HOME/.kube/config-aws-k8s"

echo "🔗 Setting up connection to AWS Kubernetes cluster..."
echo "Master IP: $MASTER_IP"
echo ""

# Check if SSH key exists
if [ ! -f "$SSH_KEY" ]; then
    echo "❌ SSH key not found. Put your private key at: $HOME/.ssh/k8s-cluster-key.pem (or $HOME/.ssh/k8s-cluster-key)"
    exit 1
fi

# Force refresh kubeconfig if --refresh passed
REFRESH_KUBECONFIG=false
[ "$1" = "--refresh" ] && REFRESH_KUBECONFIG=true

# Check if kubeconfig exists (or refresh requested)
if [ ! -f "$KUBECONFIG_PATH" ] || [ "$REFRESH_KUBECONFIG" = true ]; then
    if [ "$REFRESH_KUBECONFIG" = true ]; then
        echo "🔄 Refreshing kubeconfig from master..."
    else
        echo "⚠️  Kubeconfig not found. Setting it up..."
    fi
    mkdir -p ~/.kube
    scp -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@$MASTER_IP:~/.kube/config "$KUBECONFIG_PATH" 2>/dev/null
    if [ ! -f "$KUBECONFIG_PATH" ]; then
        echo "❌ Failed to copy kubeconfig. Ensure Kubernetes is ready on the master and SSH works."
        echo "   If you see 'Unauthorized' with kubectl, run: $0 --refresh"
        exit 1
    fi
    
    # Update kubeconfig to use localhost and skip TLS verification (for tunnel)
    sed -i '' 's|server: https://.*:6443|server: https://127.0.0.1:6443|g' "$KUBECONFIG_PATH"
    sed -i '' 's/certificate-authority-data:.*/insecure-skip-tls-verify: true/' "$KUBECONFIG_PATH"
    echo "✅ Kubeconfig configured"
fi

# Check if port forwarding is already running
if lsof -Pi :6443 -sTCP:LISTEN -t >/dev/null 2>&1 ; then
    echo "⚠️  Port 6443 is already in use. Stopping existing connection..."
    lsof -ti:6443 | xargs kill -9 2>/dev/null || true
    sleep 2
fi

# Set KUBECONFIG
export KUBECONFIG=$KUBECONFIG_PATH

echo "✅ Kubeconfig configured. Starting SSH port forwarding..."
echo ""
echo "📋 Connection details:"
echo "   KUBECONFIG=$KUBECONFIG_PATH"
echo "   SSH tunnel: localhost:6443 -> $MASTER_IP:6443"
echo ""
echo "✅ You can now use kubectl and helm commands in this terminal."
echo "   Example:"
echo "     kubectl get nodes"
echo "     kubectl get pods -n namespace-dev"
echo "     helm list -n namespace-dev"
echo ""
echo "⚠️  Keep this terminal open while using kubectl/helm commands."
echo "   Press Ctrl+C to stop the port forwarding."
echo ""

# Start SSH port forwarding
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no -L 6443:localhost:6443 -N ubuntu@$MASTER_IP
