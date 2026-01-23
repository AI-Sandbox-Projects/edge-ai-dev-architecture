# Docker Image Push Instructions

## Current Status

The image `aiengineeringlab/hello-world2:latest` has been built successfully, but the push to Docker Hub is encountering network connectivity issues.

## Issue

The push is failing with network connection errors, likely due to:
- Proxy configuration issues
- Network instability
- Docker Hub rate limiting

## Solutions

### Option 1: Retry the Push

Sometimes network issues are temporary. Try again:

```bash
docker push aiengineeringlab/hello-world2:latest
```

### Option 2: Login to Docker Hub First

If you haven't logged in yet:

```bash
docker login --username aiengineeringlab
```

Enter your Docker Hub password when prompted.

### Option 3: Check Docker Proxy Settings

If you're behind a proxy, configure Docker:

```bash
# Create/edit Docker daemon config
sudo mkdir -p /etc/systemd/system/docker.service.d
sudo tee /etc/systemd/system/docker.service.d/http-proxy.conf <<EOF
[Service]
Environment="HTTP_PROXY=http://proxy.example.com:3128"
Environment="HTTPS_PROXY=http://proxy.example.com:3128"
Environment="NO_PROXY=localhost,127.0.0.1"
EOF

# Restart Docker
sudo systemctl daemon-reload
sudo systemctl restart docker
```

### Option 4: Use Docker Hub Web Interface

1. Go to https://hub.docker.com/r/aiengineeringlab/hello-world2
2. If the repository doesn't exist, create it
3. Then retry the push

### Option 5: Save and Load Image (Alternative)

If push continues to fail, you can save the image and load it on a machine with better connectivity:

```bash
# Save image to tar file
docker save aiengineeringlab/hello-world2:latest -o hello-world2.tar

# On another machine, load and push
docker load -i hello-world2.tar
docker push aiengineeringlab/hello-world2:latest
```

## Verify Image is Pushed

Once push succeeds, verify:

```bash
# Check if image exists on Docker Hub
docker pull aiengineeringlab/hello-world2:latest

# Or visit
# https://hub.docker.com/r/aiengineeringlab/hello-world2
```

## Next Steps After Successful Push

Once the image is successfully pushed to Docker Hub, you can deploy to Kubernetes:

```bash
# Copy Helm chart to master node
scp -i ~/.ssh/k8s-cluster-key -r hello-world2/helm ubuntu@16.52.77.112:~/

# SSH and deploy
ssh -i ~/.ssh/k8s-cluster-key ubuntu@16.52.77.112
cd ~/helm/hello-world2
helm install hello-world2 . --namespace namespace-dev -f values.yaml
```
