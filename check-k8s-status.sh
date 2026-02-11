#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer
# Script to check Kubernetes installation status on master node

MASTER_IP=$(terraform output -raw master_node_public_ip 2>/dev/null || echo "3.97.91.48")

# Try to find SSH key
SSH_KEY=""
if [ -f "$HOME/.ssh/k8s-cluster-key" ]; then
    SSH_KEY="$HOME/.ssh/k8s-cluster-key"
elif [ -f "$HOME/.ssh/k8s-cluster-key.pem" ]; then
    SSH_KEY="$HOME/.ssh/k8s-cluster-key.pem"
else
    echo "⚠️  SSH key not found. Please specify the path to your SSH key:"
    echo "   Usage: $0 [path-to-ssh-key]"
    echo ""
    echo "Available keys in ~/.ssh/:"
    ls -1 ~/.ssh/*.pem 2>/dev/null | head -5
    exit 1
fi

# Allow SSH key to be passed as argument
if [ -n "$1" ] && [ -f "$1" ]; then
    SSH_KEY="$1"
fi

if [ ! -f "$SSH_KEY" ]; then
    echo "❌ SSH key not found: $SSH_KEY"
    exit 1
fi

chmod 400 "$SSH_KEY" 2>/dev/null

echo "🔍 Checking Kubernetes installation status on master node..."
echo "Master IP: $MASTER_IP"
echo "SSH Key: $SSH_KEY"
echo ""

# Check if we can connect
echo "1️⃣  Testing SSH connectivity..."
if ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no -o ConnectTimeout=5 ubuntu@$MASTER_IP "echo 'Connected successfully'" 2>/dev/null; then
    echo "   ✅ SSH connection successful"
else
    echo "   ❌ Cannot connect via SSH. Please check:"
    echo "      - SSH key is correct"
    echo "      - Instance is running"
    echo "      - Security group allows SSH (port 22)"
    exit 1
fi

echo ""
echo "2️⃣  Checking if Kubernetes packages are installed..."
if ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@$MASTER_IP "which kubeadm kubectl kubelet" 2>/dev/null | grep -q kube; then
    echo "   ✅ Kubernetes packages are installed"
    ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@$MASTER_IP "kubeadm version && kubectl version --client 2>/dev/null | head -1"
else
    echo "   ⚠️  Kubernetes packages not found (installation may still be in progress)"
fi

echo ""
echo "3️⃣  Checking if containerd is running..."
if ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@$MASTER_IP "sudo systemctl is-active containerd" 2>/dev/null | grep -q active; then
    echo "   ✅ containerd is running"
else
    echo "   ⚠️  containerd is not running"
fi

echo ""
echo "4️⃣  Checking if kubelet is running..."
if ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@$MASTER_IP "sudo systemctl is-active kubelet" 2>/dev/null | grep -q active; then
    echo "   ✅ kubelet is running"
else
    echo "   ⚠️  kubelet is not running"
fi

echo ""
echo "5️⃣  Checking if Kubernetes cluster is initialized..."
if ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@$MASTER_IP "test -f ~/.kube/config" 2>/dev/null; then
    echo "   ✅ Kubernetes cluster is initialized (kubeconfig exists)"
    echo ""
    echo "6️⃣  Checking cluster status..."
    ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@$MASTER_IP "kubectl get nodes 2>/dev/null" || echo "   ⚠️  Cannot get node status (cluster may still be initializing)"
    echo ""
    echo "7️⃣  Checking pod status..."
    ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@$MASTER_IP "kubectl get pods --all-namespaces 2>/dev/null | head -10" || echo "   ⚠️  Cannot get pod status"
else
    echo "   ⚠️  Kubernetes cluster not yet initialized (kubeconfig not found)"
    echo "      This is normal if the instance was just created. Installation can take 5-10 minutes."
fi

echo ""
echo "8️⃣  Checking installation logs..."
echo "   Recent cloud-init logs:"
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@$MASTER_IP "sudo tail -20 /var/log/cloud-init-output.log 2>/dev/null | tail -5" || echo "   (logs not available)"

echo ""
echo "📋 Summary:"
echo "==========="
if ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@$MASTER_IP "test -f ~/.kube/config" 2>/dev/null; then
    echo "✅ Kubernetes appears to be installed and initialized!"
    echo ""
    echo "Next steps:"
    echo "1. Copy kubeconfig: scp -i $SSH_KEY ubuntu@$MASTER_IP:~/.kube/config ~/.kube/config-aws-k8s"
    echo "2. Run: ./setup-kubectl.sh"
else
    echo "⏳ Kubernetes installation is in progress or not yet complete."
    echo "   Please wait a few minutes and run this script again."
fi
