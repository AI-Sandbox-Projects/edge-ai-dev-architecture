#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer
# Script to setup kubectl connection to AWS K8s cluster

MASTER_IP=$(terraform output -raw master_node_public_ip 2>/dev/null || echo "3.96.220.163")
SSH_KEY="$HOME/.ssh/k8s-cluster-key"
KUBECONFIG_PATH="$HOME/.kube/config-aws-k8s"

echo "🔧 Setting up kubectl connection to AWS Kubernetes cluster"
echo "=========================================================="
echo ""

# Check if SSH key exists
if [ ! -f "$SSH_KEY" ]; then
    echo "❌ SSH key not found at: $SSH_KEY"
    echo ""
    echo "Please do one of the following:"
    echo "1. Place your SSH private key at: $SSH_KEY"
    echo "2. Or update this script with the correct path to your key"
    echo ""
    echo "Available .pem keys in ~/.ssh/:"
    ls -1 ~/.ssh/*.pem 2>/dev/null || echo "  (none found)"
    echo ""
    exit 1
fi

# Set correct permissions on SSH key
chmod 400 "$SSH_KEY" 2>/dev/null

# Create .kube directory if it doesn't exist
mkdir -p ~/.kube

# Wait for Kubernetes to be ready on master (check if kubeconfig exists)
echo "⏳ Checking if Kubernetes is ready on master node..."
MAX_RETRIES=30
RETRY_COUNT=0

while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    if ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no -o ConnectTimeout=5 ubuntu@$MASTER_IP "test -f ~/.kube/config" 2>/dev/null; then
        echo "✅ Kubernetes is ready!"
        break
    fi
    RETRY_COUNT=$((RETRY_COUNT + 1))
    if [ $RETRY_COUNT -lt $MAX_RETRIES ]; then
        echo "   Waiting for Kubernetes to initialize... (attempt $RETRY_COUNT/$MAX_RETRIES)"
        sleep 10
    else
        echo "⚠️  Kubernetes may still be initializing. Continuing anyway..."
    fi
done

# Copy kubeconfig from master
echo ""
echo "📋 Copying kubeconfig from master node..."
scp -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@$MASTER_IP:~/.kube/config "$KUBECONFIG_PATH" 2>/dev/null

if [ ! -f "$KUBECONFIG_PATH" ]; then
    echo "❌ Failed to copy kubeconfig. The cluster may still be initializing."
    echo "   Please wait a few minutes and try again, or SSH to the master node manually:"
    echo "   ssh -i $SSH_KEY ubuntu@$MASTER_IP"
    exit 1
fi

# Update kubeconfig to use SSH tunnel (localhost:6443)
echo "🔗 Configuring kubeconfig for SSH tunnel..."
sed -i '' "s|server: https://.*:6443|server: https://127.0.0.1:6443|g" "$KUBECONFIG_PATH" 2>/dev/null || \
sed -i "s|server: https://.*:6443|server: https://127.0.0.1:6443|g" "$KUBECONFIG_PATH"

echo ""
echo "✅ Kubeconfig configured at: $KUBECONFIG_PATH"
echo ""
echo "📝 Next steps:"
echo "============="
echo ""
echo "1. Start SSH port forwarding (in a separate terminal or background):"
echo "   ssh -i $SSH_KEY -L 6443:localhost:6443 -N ubuntu@$MASTER_IP"
echo ""
echo "2. Set KUBECONFIG environment variable:"
echo "   export KUBECONFIG=$KUBECONFIG_PATH"
echo ""
echo "3. Test the connection:"
echo "   kubectl get nodes"
echo "   kubectl get pods --all-namespaces"
echo ""
echo "Or use the connect-k8s.sh script which does all of this automatically."
echo ""
