# Scripts Directory

This directory contains utility scripts for building, deploying, and managing the Kubernetes project.

## Available Scripts

### build-and-push-hello-world2.sh

Builds the hello-world2 Docker image and pushes it to Docker Hub.

**Usage:**
```bash
./scripts/build-and-push-hello-world2.sh
```

**What it does:**
1. Checks if Docker is running
2. Prompts for Docker Hub password and logs in
3. Builds the hello-world2 Docker image
4. Gets the image ID and tags the image with it
5. Pushes both `latest` and image ID tags to Docker Hub
6. Provides verification URL

**Requirements:**
- Docker Desktop running
- Docker Hub account (aiengineeringlab)
- Network connectivity

### build-and-run-hello-world2-local.sh

Builds and runs the hello-world2 Docker image locally for testing.

**Usage:**
```bash
# Build and run locally
./scripts/build-and-run-hello-world2-local.sh

# Stop the running container
./scripts/build-and-run-hello-world2-local.sh --stop

# Stop and remove the container
./scripts/build-and-run-hello-world2-local.sh --remove

# Show help
./scripts/build-and-run-hello-world2-local.sh --help
```

**What it does:**
1. Checks if Docker is running
2. Stops and removes existing container if present
3. Builds the hello-world2 Docker image locally
4. Runs the container with port mapping (8080:8080)
5. Tests all endpoints (/, /health, /info)
6. Provides access URLs and useful commands

**Requirements:**
- Docker Desktop running
- Port 8080 available on localhost

**Access URLs:**
- Root: http://localhost:8080/
- Health: http://localhost:8080/health
- Info: http://localhost:8080/info

**Useful Commands:**
- View logs: `docker logs -f hello-world2-local`
- Stop: `./scripts/build-and-run-hello-world2-local.sh --stop`
- Remove: `./scripts/build-and-run-hello-world2-local.sh --remove`
- Shell access: `docker exec -it hello-world2-local /bin/bash`

### deploy-hello-world2.sh

Deploys hello-world2 to Kubernetes using Helm, automatically using the image ID tag from Docker Hub.

**Usage:**
```bash
# Dry-run (default - see what would be done without deploying)
./scripts/deploy-hello-world2.sh

# Actually deploy to Kubernetes
./scripts/deploy-hello-world2.sh --deploy

# Explicit dry-run (same as default)
./scripts/deploy-hello-world2.sh --dry-run

# Show help
./scripts/deploy-hello-world2.sh --help
```

**Note**: The script defaults to **dry-run mode** for safety. You must use the `--deploy` flag to actually deploy.

**What it does:**
1. Gets image ID from local Docker image or prompts user
2. Backs up current values.yaml
3. Updates values.yaml with the image ID tag
4. Checks if Helm release exists (install vs upgrade)
5. Creates namespace if it doesn't exist
6. Runs `helm install` or `helm upgrade` accordingly
7. Verifies deployment and shows status

**Requirements:**
- kubectl configured and accessible
- Helm installed
- KUBECONFIG set (or ~/.kube/config-aws-k8s available)
- Image must exist on Docker Hub (aiengineeringlab/hello-world2)

**Features:**
- Automatically detects install vs upgrade
- Updates values.yaml with image ID tag
- Backs up original values.yaml
- Verifies deployment after completion
- **Dry-run mode**: Use `--dry-run` to preview changes without deploying
- Shows Helm manifest that would be deployed in dry-run mode

**Dry-Run Mode (Default):**
The script runs in dry-run mode by default for safety:
- Shows what would be changed in values.yaml
- Runs `helm install/upgrade --dry-run --debug` to show the manifest
- Does not modify any files
- Does not deploy to Kubernetes
- Useful for testing and validation before actual deployment
- Use `--deploy` flag to actually deploy

**Deploy Mode:**
When using `--deploy`:
- Actually modifies values.yaml with image ID tag
- Creates backup of original values.yaml
- Runs `helm install` or `helm upgrade` to deploy
- Verifies deployment after completion

**Usage:**
```bash
./scripts/build-and-push-hello-world2.sh
```

**What it does:**
1. Checks if Docker is running
2. Prompts for Docker Hub password and logs in
3. Builds the hello-world2 Docker image
4. Verifies the image was built successfully
5. Pushes the image to Docker Hub (aiengineeringlab/hello-world2:latest)
6. Provides verification URL

**Requirements:**
- Docker Desktop running
- Docker Hub account (aiengineeringlab)
- Network connectivity

**Example Output:**
```
==========================================
Hello World2 - Build and Push Script
==========================================

Step 1: Logging in to Docker Hub...
Username: aiengineeringlab
Please enter your Docker Hub password:
[Password prompt]

Step 2: Building Docker image...
[Build output]

Step 3: Verifying image...
[Image details]

Step 4: Pushing image to Docker Hub...
[Push output]

Step 5: Verifying image on Docker Hub...
✅ Build and Push Complete!
```

### build-and-push-edge-ai-dev.sh

Builds the edge-ai-dev Docker image and pushes it to Docker Hub.

**Usage:**
```bash
./scripts/build-and-push-edge-ai-dev.sh
```

**What it does:**
1. Checks if Docker is running
2. Checks if already logged in to Docker Hub (skips login if authenticated)
3. Builds the edge-ai-dev Docker image for linux/amd64 platform
4. Gets the image ID and tags the image with it
5. Pushes both `latest` and image ID tags to Docker Hub
6. Provides verification URL

**Requirements:**
- Docker Desktop running
- Docker Hub account (aiengineeringlab)
- Network connectivity

### deploy-edge-ai-dev.sh

Deploys edge-ai-dev to Kubernetes using Helm, automatically using the image ID tag from Docker Hub.

**Usage:**
```bash
# Dry-run (default - see what would be done without deploying)
./scripts/deploy-edge-ai-dev.sh

# Actually deploy to Kubernetes
./scripts/deploy-edge-ai-dev.sh --deploy

# Explicit dry-run (same as default)
./scripts/deploy-edge-ai-dev.sh --dry-run

# Show help
./scripts/deploy-edge-ai-dev.sh --help
```

**Note**: The script defaults to **dry-run mode** for safety. You must use the `--deploy` flag to actually deploy.

**What it does:**
1. Gets image ID from local Docker image or prompts user
2. Backs up current values.yaml
3. Updates values.yaml with the image ID tag
4. Checks if Helm release exists (install vs upgrade)
5. Creates namespace if it doesn't exist
6. Runs `helm install` or `helm upgrade` accordingly
7. Verifies deployment and shows status

**Requirements:**
- kubectl configured and accessible
- Helm installed
- KUBECONFIG set (or ~/.kube/config-aws-k8s available)
- Image must exist on Docker Hub (aiengineeringlab/edge-ai-dev)

### build-and-run-edge-ai-dev-local.sh

Builds and runs the edge-ai-dev Docker image locally for testing.

**Usage:**
```bash
# Build and run locally
./scripts/build-and-run-edge-ai-dev-local.sh

# Stop the running container
./scripts/build-and-run-edge-ai-dev-local.sh --stop

# Stop and remove the container
./scripts/build-and-run-edge-ai-dev-local.sh --remove

# Show help
./scripts/build-and-run-edge-ai-dev-local.sh --help
```

**What it does:**
1. Checks if Docker is running
2. Stops and removes existing container if present
3. Builds the edge-ai-dev Docker image locally
4. Runs the container with port mapping (8080:8080)
5. Tests all endpoints (/, /health, /info, /classify)
6. Provides access URLs and useful commands

**Requirements:**
- Docker Desktop running
- Port 8080 available on localhost

**Access URLs:**
- Root: http://localhost:8080/
- Health: http://localhost:8080/health
- Info: http://localhost:8080/info
- Classify: http://localhost:8080/classify

## Other Scripts

- `list-aws-resources.sh` - Lists all AWS resources for the project
- `backup-before-teardown.sh` - Backs up critical files before teardown
- `connect-k8s.sh` - Sets up SSH port forwarding for Kubernetes access
- `setup-kubectl-mac.sh` - Sets up kubectl on Mac to connect to AWS cluster

## Notes

- All scripts are executable and can be run directly
- Scripts use relative paths from the project root
- Check individual script headers for specific requirements

---

*Design & architecture by Dang Hoang, AI Engineer*
