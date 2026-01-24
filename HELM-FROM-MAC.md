# Using Helm from Mac to Deploy to AWS K8s

## Problem

The Kubernetes API server certificate is only valid for the private IP (172.31.9.42), not the public IP. We need to use SSH port forwarding to access the cluster.

## Solution: SSH Port Forwarding

### Step 1: Set Up Kubeconfig

```bash
# Copy kubeconfig from master node
mkdir -p ~/.kube
scp -i ~/.ssh/k8s-cluster-key ubuntu@16.52.77.112:~/.kube/config ~/.kube/config-aws-k8s

# Update to use localhost (for port forwarding)
sed -i '' 's|server: https://.*:6443|server: https://127.0.0.1:6443|g' ~/.kube/config-aws-k8s
```

### Step 2: Start SSH Port Forwarding

**Option A: Use the provided script**
```bash
./connect-k8s.sh
```

**Option B: Manual SSH port forwarding**
```bash
# In one terminal, keep this running:
ssh -i ~/.ssh/k8s-cluster-key -L 6443:localhost:6443 -N ubuntu@16.52.77.112
```

### Step 3: Use kubectl/Helm in Another Terminal

```bash
# Set kubeconfig
export KUBECONFIG=~/.kube/config-aws-k8s

# Verify connection
kubectl get nodes

# Now you can use Helm!
cd hello-world2/helm/hello-world2
helm install hello-world2 . --namespace namespace-dev -f values.yaml
```

## Quick Commands

```bash
# Check cluster status
kubectl get nodes
kubectl get pods --all-namespaces

# Deploy Hello World2
cd hello-world2/helm/hello-world2
helm install hello-world2 . --namespace namespace-dev -f values.yaml

# Upgrade deployment
helm upgrade hello-world2 . --namespace namespace-dev -f values.yaml

# List Helm releases
helm list -n namespace-dev

# View pods
kubectl get pods -n namespace-dev

# View logs
kubectl logs -n namespace-dev -l app.kubernetes.io/name=hello-world2
```

## Alternative: Add to Shell Profile

To make this persistent, add to `~/.zshrc`:

```bash
# AWS K8s cluster access
export KUBECONFIG=$HOME/.kube/config-aws-k8s

# Function to start port forwarding
k8s-connect() {
    ssh -i ~/.ssh/k8s-cluster-key -L 6443:localhost:6443 -N ubuntu@16.52.77.112 &
    echo "Port forwarding started. PID: $!"
}

# Function to stop port forwarding
k8s-disconnect() {
    lsof -ti:6443 | xargs kill -9 2>/dev/null
    echo "Port forwarding stopped"
}
```

Then use:
```bash
k8s-connect    # Start port forwarding
k8s-disconnect # Stop port forwarding
```

## Troubleshooting

### Port 6443 already in use
```bash
lsof -ti:6443 | xargs kill -9
```

### Connection refused
- Make sure SSH port forwarding is running
- Check that the master node is accessible: `ssh -i ~/.ssh/k8s-cluster-key ubuntu@16.52.77.112`

### Certificate errors
- Make sure you're using `127.0.0.1:6443` in kubeconfig (not the public IP)
- Verify port forwarding is active: `lsof -i :6443`

---

*Design & architecture by Dang Hoang, AI Engineer*
