#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer

# Script to connect to AWS K8s cluster via SSH port forwarding

MASTER_IP="16.52.77.112"
SSH_KEY="$HOME/.ssh/k8s-cluster-key"
KUBECONFIG_PATH="$HOME/.kube/config-aws-k8s"

echo "Setting up SSH port forwarding to AWS K8s cluster..."
echo "Master IP: $MASTER_IP"
echo ""
echo "This will forward local port 6443 to the Kubernetes API server."
echo "Keep this terminal open while using kubectl/helm commands."
echo ""
echo "Press Ctrl+C to stop the port forwarding."
echo ""

# Check if port forwarding is already running
if lsof -Pi :6443 -sTCP:LISTEN -t >/dev/null 2>&1 ; then
    echo "⚠️  Port 6443 is already in use. Stopping existing connection..."
    lsof -ti:6443 | xargs kill -9 2>/dev/null || true
    sleep 2
fi

# Set up kubeconfig to use localhost
if [ ! -f "$KUBECONFIG_PATH" ]; then
    echo "Copying kubeconfig from master node..."
    mkdir -p ~/.kube
    scp -i $SSH_KEY ubuntu@$MASTER_IP:~/.kube/config $KUBECONFIG_PATH
fi

# Update kubeconfig to use localhost
echo "Updating kubeconfig to use localhost:6443..."
sed -i '' "s|server: https://.*:6443|server: https://127.0.0.1:6443|g" $KUBECONFIG_PATH

# Set KUBECONFIG
export KUBECONFIG=$KUBECONFIG_PATH

echo "✅ Kubeconfig configured. Starting SSH port forwarding..."
echo ""
echo "You can now use kubectl and helm commands in another terminal."
echo "Example:"
echo "  export KUBECONFIG=\$HOME/.kube/config-aws-k8s"
echo "  kubectl get nodes"
echo "  helm list -n namespace-dev"
echo ""

# Start SSH port forwarding
ssh -i $SSH_KEY -L 6443:localhost:6443 -N ubuntu@$MASTER_IP
