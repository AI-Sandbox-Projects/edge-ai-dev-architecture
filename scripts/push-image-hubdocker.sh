#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer
# push-image-hubdocker.sh
# Push an existing Docker image to Docker Hub using image ID as tag.
# Usage: ./push-image-hubdocker.sh <imageID>
# Example: ./push-image-hubdocker.sh 36b048eefba8

set -e

# Configuration: Docker Hub repository (no build; image must already exist locally)
DOCKER_REPO="${DOCKER_REPO:-aiengineeringlab/unusual-login-detection}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

usage() {
    echo "Usage: $0 <imageID>"
    echo ""
    echo "  imageID   Local Docker image ID (or tag) to tag and push to Docker Hub."
    echo ""
    echo "Example:"
    echo "  $0 36b048eefba8"
    echo ""
    echo "Target repository: $DOCKER_REPO"
    echo "Override with: DOCKER_REPO=youruser/yourrepo $0 <imageID>"
    exit 1
}

# Require imageID as first argument
IMAGE_ID="$1"
if [ -z "$IMAGE_ID" ]; then
    echo -e "${RED}❌ Error: imageID is required${NC}"
    echo ""
    usage
fi

echo "=========================================="
echo "Push image to Docker Hub"
echo "=========================================="
echo "  Image ID:  $IMAGE_ID"
echo "  Repository: $DOCKER_REPO"
echo "  Tag:       $IMAGE_ID"
echo ""

# Check Docker is running
if ! docker info > /dev/null 2>&1; then
    echo -e "${RED}❌ Error: Docker is not running${NC}"
    exit 1
fi

# Check local image exists
if ! docker image inspect "$IMAGE_ID" > /dev/null 2>&1; then
    echo -e "${RED}❌ Error: Local image '$IMAGE_ID' not found${NC}"
    echo "List images: docker images"
    exit 1
fi

# Tag image as <repo>:<imageID>
TAG="$DOCKER_REPO:$IMAGE_ID"
echo -e "${YELLOW}Tagging: $IMAGE_ID -> $TAG${NC}"
if ! docker tag "$IMAGE_ID" "$TAG"; then
    echo -e "${RED}❌ Error: Failed to tag image${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Tagged${NC}"
echo ""

# Push to Docker Hub
echo -e "${YELLOW}Pushing $TAG to Docker Hub...${NC}"
if ! docker push "$TAG"; then
    echo -e "${RED}❌ Error: Docker push failed${NC}"
    echo "  - Run: docker login -u <username>"
    echo "  - Check network and Docker Hub permissions"
    exit 1
fi

echo ""
echo "=========================================="
echo -e "${GREEN}✅ Push complete${NC}"
echo "=========================================="
echo "  Pushed: $TAG"
echo "  Hub:    https://hub.docker.com/r/$DOCKER_REPO/tags"
echo ""
echo "Pull: docker pull $TAG"
echo ""
