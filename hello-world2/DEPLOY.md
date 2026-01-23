# Hello World2 Deployment Guide

## Prerequisites

1. Docker installed and running locally
2. Docker Hub account (aiengineeringlab)
3. Access to AWS Kubernetes cluster
4. Helm installed on your local machine or on the master node

## Step 1: Build Docker Image

```bash
cd hello-world2
docker build -t aiengineeringlab/hello-world2:latest .
```

## Step 2: Login to Docker Hub

```bash
docker login --username aiengineeringlab
```

Enter your Docker Hub password when prompted.

## Step 3: Push Image to Docker Hub

```bash
docker push aiengineeringlab/hello-world2:latest
```

Verify the image is available:
- Visit: https://hub.docker.com/r/aiengineeringlab/hello-world2

## Step 4: Deploy to Kubernetes using Helm

### Option A: Deploy from Local Machine (via SSH)

```bash
# Copy Helm chart to master node
scp -i ~/.ssh/k8s-cluster-key -r hello-world2/helm ubuntu@<MASTER_IP>:~/

# SSH to master node and deploy
ssh -i ~/.ssh/k8s-cluster-key ubuntu@<MASTER_IP>
cd ~/helm/hello-world2
helm install hello-world2 . --namespace namespace-dev --create-namespace -f values.yaml
```

### Option B: Deploy from Master Node Directly

```bash
# SSH to master node
ssh -i ~/.ssh/k8s-cluster-key ubuntu@<MASTER_IP>

# Copy Helm chart (if not already there)
# Then deploy
cd ~/hello-world2/helm/hello-world2
helm install hello-world2 . --namespace namespace-dev --create-namespace -f values.yaml
```

### Option C: Upgrade Existing Deployment

If the release already exists:

```bash
helm upgrade hello-world2 . --namespace namespace-dev -f values.yaml
```

## Step 5: Verify Deployment

```bash
# Check pods
kubectl get pods -n namespace-dev -l app.kubernetes.io/name=hello-world2

# Check service
kubectl get svc -n namespace-dev -l app.kubernetes.io/name=hello-world2

# Check all resources
kubectl get all -n namespace-dev -l app.kubernetes.io/name=hello-world2

# View logs
kubectl logs -n namespace-dev -l app.kubernetes.io/name=hello-world2 --tail=20

# Test the application
kubectl exec -n namespace-dev -l app.kubernetes.io/name=hello-world2 -- curl -s http://localhost:8080/
```

## Step 6: Test the Application

```bash
# Port forward to access from local machine
kubectl port-forward -n namespace-dev svc/hello-world2 8080:80

# In another terminal, test
curl http://localhost:8080/
curl http://localhost:8080/health
curl http://localhost:8080/info
```

## Troubleshooting

### Image Pull Errors

If pods show `ImagePullBackOff`:
1. Verify image exists: https://hub.docker.com/r/aiengineeringlab/hello-world2
2. Check image is public or provide Docker Hub credentials
3. Verify imagePullPolicy in values.yaml

### Pod Not Starting

```bash
# Check pod events
kubectl describe pod -n namespace-dev -l app.kubernetes.io/name=hello-world2

# Check logs
kubectl logs -n namespace-dev -l app.kubernetes.io/name=hello-world2
```

### Update Image

After pushing a new image version:

```bash
# Update the deployment
helm upgrade hello-world2 . --namespace namespace-dev -f values.yaml

# Or force pull new image
kubectl rollout restart deployment/hello-world2 -n namespace-dev
```

## Uninstall

```bash
helm uninstall hello-world2 --namespace namespace-dev
```
