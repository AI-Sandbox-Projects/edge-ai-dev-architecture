#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer
# Build ai-poc-container (SOC ML Hub) and push to Docker Hub.
# Repo: https://hub.docker.com/repository/docker/aiengineeringlab/ai-poc-container
#
# Usage: ./scripts/build-and-push-ai-poc-container.sh
#        IMAGE_TAG=sha-abc123 ./scripts/build-and-push-ai-poc-container.sh

set -e

IMAGE_NAME="${IMAGE_NAME:-aiengineeringlab/ai-poc-container}"
IMAGE_TAG="${IMAGE_TAG:-slim-test}"
DOCKER_USERNAME="${DOCKER_USERNAME:-aiengineeringlab}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
APP_DIR="$PROJECT_ROOT/ai-poc-container"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "=========================================="
echo "AI PoC Container - Build and Push"
echo "=========================================="
echo "  Image: $IMAGE_NAME:$IMAGE_TAG"
echo "  Repo:  https://hub.docker.com/repository/docker/aiengineeringlab/ai-poc-container"
echo "  Dir:   $APP_DIR"
echo ""

if ! docker info > /dev/null 2>&1; then
    echo -e "${RED}❌ Docker is not running${NC}"
    exit 1
fi

if [ ! -f "$APP_DIR/Dockerfile" ]; then
    echo -e "${RED}❌ Dockerfile not found at $APP_DIR/Dockerfile${NC}"
    exit 1
fi

echo -e "${YELLOW}Step 1: Docker Hub${NC}"
echo "Ensure you are logged in: docker login (user: $DOCKER_USERNAME)"
echo "Using DOCKER_PASSWORD (env) for login if set..."
if [ -n "${DOCKER_PASSWORD}" ]; then
    echo "$DOCKER_PASSWORD" | docker login -u "$DOCKER_USERNAME" --password-stdin 2>/dev/null || true
fi
echo -e "${GREEN}✅ Proceeding (push will fail if not logged in)${NC}"
echo ""

echo -e "${YELLOW}Step 2: Building image (linux/amd64)...${NC}"
cd "$APP_DIR"
if ! docker buildx build --platform linux/amd64 -t "$IMAGE_NAME:$IMAGE_TAG" --load .; then
    echo -e "${RED}❌ Build failed${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Build OK${NC}"
echo ""

IMAGE_ID=$(docker images "$IMAGE_NAME:$IMAGE_TAG" --format "{{.ID}}" | head -1)
SHORT_ID="${IMAGE_ID:0:12}"
echo -e "${YELLOW}Step 3: Tag and push${NC}"
docker tag "$IMAGE_NAME:$IMAGE_TAG" "$IMAGE_NAME:$SHORT_ID"
echo "Pushing $IMAGE_NAME:$IMAGE_TAG"
if ! docker push "$IMAGE_NAME:$IMAGE_TAG"; then
    echo -e "${RED}❌ Push failed${NC}"
    exit 1
fi
echo "Pushing $IMAGE_NAME:$SHORT_ID"
docker push "$IMAGE_NAME:$SHORT_ID" 2>/dev/null || true
echo -e "${GREEN}✅ Pushed to Docker Hub${NC}"
echo ""

echo "=========================================="
echo -e "${GREEN}✅ Done${NC}"
echo "=========================================="
echo "  Image: $IMAGE_NAME:$IMAGE_TAG"
echo "  URL:   https://hub.docker.com/repository/docker/aiengineeringlab/ai-poc-container"
echo ""
echo "Helm/ArgoCD: set image.repository=aiengineeringlab/ai-poc-container, image.tag=$IMAGE_TAG"
echo ""
