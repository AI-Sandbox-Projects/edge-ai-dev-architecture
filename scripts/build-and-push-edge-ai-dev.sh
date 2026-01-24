#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer
# build-and-push-edge-ai-dev.sh
# Script to build edge-ai-dev Docker image and push to Docker Hub

set -e  # Exit on error

# Configuration
IMAGE_NAME="aiengineeringlab/edge-ai-dev"
IMAGE_TAG="latest"
DOCKER_USERNAME="aiengineeringlab"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$PROJECT_ROOT/edge-ai-dev"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "=========================================="
echo "Edge AI Dev - Build and Push Script"
echo "=========================================="
echo ""

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    echo -e "${RED}❌ Error: Docker is not running${NC}"
    echo "Please start Docker Desktop and try again."
    exit 1
fi

# Check if app directory exists
if [ ! -d "$APP_DIR" ]; then
    echo -e "${RED}❌ Error: edge-ai-dev directory not found at $APP_DIR${NC}"
    exit 1
fi

# Check if Dockerfile exists
if [ ! -f "$APP_DIR/Dockerfile" ]; then
    echo -e "${RED}❌ Error: Dockerfile not found at $APP_DIR/Dockerfile${NC}"
    exit 1
fi

# Step 1: Docker Login (check if already logged in)
echo -e "${YELLOW}Step 1: Checking Docker Hub authentication...${NC}"

# Check if already logged in by trying to access Docker Hub
if docker info 2>/dev/null | grep -q "Username" || docker pull "$IMAGE_NAME:latest" >/dev/null 2>&1; then
    echo -e "${GREEN}✅ Already logged in to Docker Hub${NC}"
    echo ""
else
    echo "Username: $DOCKER_USERNAME"
    echo -n "Please enter your Docker Hub password: "
    read -s DOCKER_PASSWORD
    echo ""

    # Docker login using password-stdin (secure method)
    if ! echo "$DOCKER_PASSWORD" | docker login -u "$DOCKER_USERNAME" --password-stdin; then
        echo -e "${RED}❌ Error: Docker login failed${NC}"
        echo "Please check your username and password."
        exit 1
    fi

    # Clear password from memory
    unset DOCKER_PASSWORD

    echo -e "${GREEN}✅ Successfully logged in to Docker Hub${NC}"
    echo ""
fi

# Step 2: Build the image
echo -e "${YELLOW}Step 2: Building Docker image...${NC}"
echo "Image: $IMAGE_NAME:$IMAGE_TAG"
echo "Directory: $APP_DIR"
echo ""

cd "$APP_DIR"

# Build for linux/amd64 platform (required for AWS EC2 instances)
echo "Building for platform: linux/amd64"
if ! docker buildx build --platform linux/amd64 -t "$IMAGE_NAME:$IMAGE_TAG" --load .; then
    echo -e "${RED}❌ Error: Docker build failed${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Docker image built successfully${NC}"
echo ""

# Step 3: Get Image ID and create tag
echo -e "${YELLOW}Step 3: Getting image ID and creating tag...${NC}"
IMAGE_ID=$(docker images "$IMAGE_NAME:$IMAGE_TAG" --format "{{.ID}}" | head -1)

if [ -z "$IMAGE_ID" ]; then
    echo -e "${RED}❌ Error: Could not retrieve image ID${NC}"
    exit 1
fi

# Extract short image ID (first 12 characters)
SHORT_IMAGE_ID=${IMAGE_ID:0:12}

echo "Image ID: $IMAGE_ID"
echo "Short Image ID: $SHORT_IMAGE_ID"
echo ""

# Tag the image with image ID
IMAGE_ID_TAG="$IMAGE_NAME:$SHORT_IMAGE_ID"
echo "Tagging image as: $IMAGE_ID_TAG"

if ! docker tag "$IMAGE_NAME:$IMAGE_TAG" "$IMAGE_ID_TAG"; then
    echo -e "${RED}❌ Error: Failed to tag image with image ID${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Image tagged with image ID: $IMAGE_ID_TAG${NC}"
echo ""

# Step 4: Verify the images
echo -e "${YELLOW}Step 4: Verifying images...${NC}"
if docker images "$IMAGE_NAME" | grep -q "$IMAGE_NAME"; then
    echo -e "${GREEN}✅ Images verified:${NC}"
    docker images "$IMAGE_NAME" | head -3
else
    echo -e "${RED}❌ Error: Image not found after build${NC}"
    exit 1
fi
echo ""

# Step 5: Push the images
echo -e "${YELLOW}Step 5: Pushing images to Docker Hub...${NC}"

# Push with image ID tag
echo "Pushing $IMAGE_ID_TAG"
if ! docker push "$IMAGE_ID_TAG"; then
    echo -e "${RED}❌ Error: Docker push failed for image ID tag${NC}"
    echo "Possible reasons:"
    echo "  - Network connectivity issues"
    echo "  - Authentication expired"
    echo "  - Repository permissions"
    exit 1
fi

echo -e "${GREEN}✅ Image pushed with image ID tag: $IMAGE_ID_TAG${NC}"

# Also push latest tag
echo "Pushing $IMAGE_NAME:$IMAGE_TAG"
if ! docker push "$IMAGE_NAME:$IMAGE_TAG"; then
    echo -e "${YELLOW}⚠️  Warning: Failed to push latest tag, but image ID tag was successful${NC}"
else
    echo -e "${GREEN}✅ Image pushed with latest tag: $IMAGE_NAME:$IMAGE_TAG${NC}"
fi

echo ""

# Step 6: Verify on Docker Hub
echo -e "${YELLOW}Step 6: Verifying image on Docker Hub...${NC}"
echo "You can verify the image at:"
echo "  https://hub.docker.com/r/$IMAGE_NAME"
echo ""

# Summary
echo "=========================================="
echo -e "${GREEN}✅ Build and Push Complete!${NC}"
echo "=========================================="
echo ""
echo "Image Details:"
echo "  Name: $IMAGE_NAME"
echo "  Latest Tag: $IMAGE_TAG"
echo "  Image ID Tag: $SHORT_IMAGE_ID"
echo "  Full Image ID: $IMAGE_ID"
echo "  Registry: Docker Hub"
echo ""
echo "Pushed Tags:"
echo "  - $IMAGE_NAME:$IMAGE_TAG (latest)"
echo "  - $IMAGE_NAME:$SHORT_IMAGE_ID (image ID)"
echo ""
echo "Next Steps:"
echo "  1. Verify image at: https://hub.docker.com/r/$IMAGE_NAME"
echo "  2. Update Kubernetes deployment if needed"
echo "  3. Pull image: docker pull $IMAGE_NAME:$SHORT_IMAGE_ID"
echo "  4. Or pull latest: docker pull $IMAGE_NAME:$IMAGE_TAG"
echo ""
