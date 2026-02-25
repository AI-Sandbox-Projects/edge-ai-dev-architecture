# Edge AI Development Application

Edge AI development application for secure AI development with developer-local and cloud sandbox separation.

## Overview

This application provides a Flask-based service for edge AI development, supporting data classification and deployment separation between local development and cloud sandbox environments.

## Features

- **Edge AI Development**: Flask application for edge AI workloads
- **Data Classification**: `/classify` endpoint for data classification services
- **Health Monitoring**: Health and info endpoints for monitoring
- **Kubernetes Ready**: Helm chart for easy deployment
- **Docker Support**: Containerized application

## Application Endpoints

- `/` - Main endpoint showing pod and namespace information
- `/health` - Health check endpoint
- `/info` - Application information and metadata
- `/classify` - Edge AI data classification endpoint

## Project Structure

```
edge-ai-dev/
├── app/
│   ├── app.py              # Flask application
│   └── requirements.txt    # Python dependencies
├── Dockerfile              # Docker image definition
├── helm/
│   └── edge-ai-dev/
│       ├── Chart.yaml      # Helm chart metadata
│       ├── values.yaml     # Helm chart values
│       └── templates/      # Kubernetes manifests
└── README.md              # This file
```

## Quick Start

### 1. Build and Push to Docker Hub

```bash
./scripts/build-and-push-edge-ai-dev.sh
```

This will:
- Build the Docker image for linux/amd64 platform
- Tag with image ID
- Push to Docker Hub (aiengineeringlab/edge-ai-dev)

### 2. Deploy to Kubernetes

```bash
# Dry-run (preview changes)
./scripts/deploy-edge-ai-dev.sh

# Actually deploy
./scripts/deploy-edge-ai-dev.sh --deploy
```

### 3. Test Locally

```bash
# Build and run locally
./scripts/build-and-run-edge-ai-dev-local.sh

# Access at http://localhost:8080
```

## Configuration

### Environment Variables

- `PORT` - Application port (default: 8080)
- `NAMESPACE` - Kubernetes namespace (default: namespace-dev)
- `ENVIRONMENT` - Environment name (default: development)

### Helm Values

Edit `helm/edge-ai-dev/values.yaml` to configure:
- Replica count
- Image repository and tag
- Service type (LoadBalancer, NodePort, ClusterIP)
- Resource limits and requests
- Environment variables

## Docker Image

- **Repository**: `aiengineeringlab/edge-ai-dev`
- **Base Image**: `python:3.11-slim`
- **Platform**: `linux/amd64` (for AWS EC2 compatibility)

## Deployment

The application is deployed to the `namespace-dev` namespace by default.

### Access Methods

1. **LoadBalancer** (if AWS Cloud Controller Manager is installed)
2. **NodePort** (ports 30000-32767)
3. **Port Forwarding**: `kubectl port-forward -n namespace-dev svc/edge-ai-dev 8080:80`

## Development

### Local Development

1. Install dependencies:
   ```bash
   cd edge-ai-dev/app
   pip install -r requirements.txt
   ```

2. Run locally:
   ```bash
   python app.py
   ```

3. Access at http://localhost:8080

### Building Docker Image

```bash
cd edge-ai-dev
docker build -t edge-ai-dev:local .
docker run -p 8080:8080 edge-ai-dev:local
```

## Scripts

All scripts are located in the `scripts/` directory:

- `build-and-push-edge-ai-dev.sh` - Build and push to Docker Hub
- `deploy-edge-ai-dev.sh` - Deploy to Kubernetes with Helm
- `build-and-run-edge-ai-dev-local.sh` - Build and run locally

See `scripts/README.md` for detailed documentation.

## Security

- Application runs in isolated Kubernetes namespace
- No hardcoded credentials
- Environment variables for configuration
- Health checks for monitoring

## Troubleshooting

### Image Pull Errors

If you see platform mismatch errors:
- Ensure image is built for `linux/amd64`
- Use `docker buildx build --platform linux/amd64`

### Service Not Accessible

- Check service type (LoadBalancer may be pending)
- Verify security group rules
- Use port forwarding for development

### Pod Not Starting

- Check pod logs: `kubectl logs -n namespace-dev -l app.kubernetes.io/name=edge-ai-dev`
- Verify image exists on Docker Hub
- Check resource limits

## Related Projects

- `ai-poc-container` - SOC ML Hub (multi-PoC Streamlit) in same repo
- `demo` - Demo app (see demo-deploy/)

## License

Part of the Edge AI Development Architecture project.

---

*Design & architecture by Dang Hoang, AI Engineer*
