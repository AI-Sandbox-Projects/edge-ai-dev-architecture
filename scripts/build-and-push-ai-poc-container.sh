#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer
# Build ai-poc-container (SOC ML Hub) and push to Docker Hub.
# Uses multi-stage Dockerfile (builder + runtime). Buildx uses BuildKit (parallel stages).
# Tag: cpu-<IMAGE_ID> or gpu-<IMAGE_ID> (12-char ID), never "latest".
# Push and Helm values update run in parallel where possible.
# Repo: https://hub.docker.com/repository/docker/aiengineeringlab/ai-poc-container
#
# Usage:
#   ./scripts/build-and-push-ai-poc-container.sh              # CPU image → updates values.yaml
#   BUILD_GPU=1 ./scripts/build-and-push-ai-poc-container.sh  # GPU image → updates values-gpu.yaml
#   SKIP_HELM_UPDATE=1 ./scripts/...   # Skip updating Helm values files

set -e

IMAGE_NAME="${IMAGE_NAME:-aiengineeringlab/ai-poc-container}"
BUILD_TAG="build-$$"   # temporary tag for build; we push only the image ID tag
DOCKER_USERNAME="${DOCKER_USERNAME:-aiengineeringlab}"
# Set TORCH_INDEX: BUILD_GPU=1 → cu121; or set TORCH_INDEX=cu121 (or cu118/cu124) yourself. Default CPU.
if [ "${BUILD_GPU:-0}" = "1" ]; then
  TORCH_INDEX="${TORCH_INDEX:-cu121}"
else
  TORCH_INDEX="${TORCH_INDEX:-cpu}"
fi
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
APP_DIR="$PROJECT_ROOT/ai-poc-container"
HELM_VALUES_DIR="$PROJECT_ROOT/helm/ai-poc-container"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "=========================================="
echo "AI PoC Container - Build and Push"
echo "=========================================="
echo "  Repo:  $IMAGE_NAME (tag = cpu-<id> or gpu-<id>)"
echo "  Dir:   $APP_DIR"
echo "  PyTorch: $TORCH_INDEX"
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
if [ -n "${DOCKER_PASSWORD}" ]; then
    echo "$DOCKER_PASSWORD" | docker login -u "$DOCKER_USERNAME" --password-stdin 2>/dev/null || true
fi
echo -e "${GREEN}✅ Proceeding (push will fail if not logged in)${NC}"
echo ""

echo -e "${YELLOW}Step 2: Multi-stage build (linux/amd64, PyTorch=$TORCH_INDEX)...${NC}"
cd "$APP_DIR"
if ! docker buildx build --platform linux/amd64 --build-arg TORCH_INDEX="$TORCH_INDEX" -t "$IMAGE_NAME:$BUILD_TAG" --load .; then
    echo -e "${RED}❌ Build failed${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Build OK (multi-stage: builder → runtime)${NC}"
echo ""

IMAGE_ID=$(docker images "$IMAGE_NAME:$BUILD_TAG" --format "{{.ID}}" | head -1)
SHORT_ID="${IMAGE_ID:0:12}"
# Tag: cpu-<id> or gpu-<id> so Helm can use image.tag in values.yaml / values-gpu.yaml
if [ "$TORCH_INDEX" = "cpu" ]; then
  PUSH_TAG="cpu-$SHORT_ID"
else
  PUSH_TAG="gpu-$SHORT_ID"
fi
docker tag "$IMAGE_NAME:$BUILD_TAG" "$IMAGE_NAME:$PUSH_TAG"
docker rmi "$IMAGE_NAME:$BUILD_TAG" 2>/dev/null || true

# Step 3: Push (with retries for large images / flaky proxy) and Helm update in parallel
echo -e "${YELLOW}Step 3: Push + Helm update (parallel)${NC}"
PUSH_EXIT_FILE="${TMPDIR:-/tmp}/ai-poc-push-$$.exit"
do_push() {
  local attempt=1 max=3
  while [ "$attempt" -le "$max" ]; do
    if docker push "$IMAGE_NAME:$PUSH_TAG"; then
      echo 0 > "$PUSH_EXIT_FILE"
      return
    fi
    [ "$attempt" -lt "$max" ] && echo -e "${YELLOW}  Push attempt $attempt/$max failed, retrying in 10s...${NC}" && sleep 10
    attempt=$((attempt + 1))
  done
  echo 1 > "$PUSH_EXIT_FILE"
}
(do_push) &
PUSH_PID=$!

HELM_UPDATED=0
if [ "${SKIP_HELM_UPDATE:-0}" != "1" ] && [ -d "$HELM_VALUES_DIR" ]; then
  if [ "$TORCH_INDEX" = "cpu" ]; then
    VALUES_FILE="$HELM_VALUES_DIR/values.yaml"
  else
    VALUES_FILE="$HELM_VALUES_DIR/values-gpu.yaml"
  fi
  if [ -f "$VALUES_FILE" ]; then
    if sed -e 's/^  tag: *".*"/  tag: "'"$PUSH_TAG"'"/' "$VALUES_FILE" > "${VALUES_FILE}.tmp" && mv "${VALUES_FILE}.tmp" "$VALUES_FILE"; then
      echo -e "${GREEN}✅ Updated $(basename "$VALUES_FILE") → image.tag=$PUSH_TAG${NC}"
      HELM_UPDATED=1
    fi
  fi
fi

wait $PUSH_PID 2>/dev/null || true
PUSH_EXIT=0; [ -f "$PUSH_EXIT_FILE" ] && PUSH_EXIT=$(cat "$PUSH_EXIT_FILE"); rm -f "$PUSH_EXIT_FILE"
if [ "$PUSH_EXIT" -ne 0 ]; then
  echo -e "${RED}❌ Push failed after retries (proxy/VPN timeouts are common for large images)${NC}"
  echo "  Try: docker push $IMAGE_NAME:$PUSH_TAG"
  exit 1
fi
echo -e "${GREEN}✅ Pushed $IMAGE_NAME:$PUSH_TAG to Docker Hub${NC}"
[ "$HELM_UPDATED" -eq 0 ] && [ "${SKIP_HELM_UPDATE:-0}" != "1" ] && echo -e "${YELLOW}  (Helm values not updated: file not found or SKIP_HELM_UPDATE=1)${NC}"
echo ""

echo "=========================================="
echo -e "${GREEN}✅ Done${NC}"
echo "=========================================="
echo "  Image: $IMAGE_NAME:$PUSH_TAG"
echo "  URL:   https://hub.docker.com/repository/docker/aiengineeringlab/ai-poc-container"
echo ""
