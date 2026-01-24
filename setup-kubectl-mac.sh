#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer

# Script to set up kubectl on Mac to connect to AWS K8s cluster

set -e

MASTER_IP="16.52.77.112"
SSH_KEY="~/.ssh/k8s-cluster-key"
KUBECONFIG_PATH="$HOME/.kube/config-aws-k8s"

echo "Setting up kubectl to connect to AWS K8s cluster..."
echo "Master IP: $MASTER_IP"

# Create .kube directory if it doesn't exist
mkdir -p ~/.kube

# Copy kubeconfig from master node
echo "Copying kubeconfig from master node..."
scp -i $SSH_KEY ubuntu@$MASTER_IP:~/.kube/config $KUBECONFIG_PATH

# Update server URL to use public IP
echo "Updating kubeconfig to use public IP..."
if [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS
    sed -i '' "s|server: https://.*:6443|server: https://$MASTER_IP:6443|g" $KUBECONFIG_PATH
else
    # Linux
    sed -i "s|server: https://.*:6443|server: https://$MASTER_IP:6443|g" $KUBECONFIG_PATH
fi

# Check if we can connect
echo ""
echo "Testing connection..."
export KUBECONFIG=$KUBECONFIG_PATH
if kubectl get nodes &>/dev/null; then
    echo "✅ Successfully connected to AWS K8s cluster!"
    echo ""
    echo "To use this cluster, run:"
    echo "  export KUBECONFIG=$KUBECONFIG_PATH"
    echo ""
    echo "Or add to your ~/.zshrc or ~/.bash_profile:"
    echo "  export KUBECONFIG=\$HOME/.kube/config-aws-k8s"
    echo ""
    echo "Current nodes:"
    kubectl get nodes
else
    echo "❌ Connection failed. The API server might not be accessible from your Mac."
    echo ""
    echo "You may need to use SSH port forwarding instead:"
    echo "  ssh -i $SSH_KEY -L 6443:localhost:6443 ubuntu@$MASTER_IP"
    echo ""
    echo "Then update the kubeconfig server to: https://127.0.0.1:6443"
fi
