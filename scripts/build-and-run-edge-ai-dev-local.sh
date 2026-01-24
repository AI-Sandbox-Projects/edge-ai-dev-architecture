#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer
# build-and-run-edge-ai-dev-local.sh
# Script to build and run edge-ai-dev Docker image locally for testing

set -e  # Exit on error

# Configuration
IMAGE_NAME="edge-ai-dev"
IMAGE_TAG="local"
CONTAINER_NAME="edge-ai-dev-local"
HOST_PORT=8080
CONTAINER_PORT=8080
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$PROJECT_ROOT/edge-ai-dev"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Parse arguments
STOP_ONLY=false
REMOVE_ONLY=false
for arg in "$@"; do
    case $arg in
        --stop)
            STOP_ONLY=true
            shift
            ;;
        --remove)
            REMOVE_ONLY=true
            shift
            ;;
        --help|-h)
            echo "Usage: $0 [--stop|--remove]"
            echo ""
            echo "Options:"
            echo "  --stop      Stop the running container"
            echo "  --remove    Stop and remove the container"
            echo "  --help, -h  Show this help message"
            echo ""
            echo "By default, builds and runs the container."
            exit 0
            ;;
        *)
            echo "Unknown option: $arg"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

echo "=========================================="
echo "Edge AI Dev - Local Build and Run"
echo "=========================================="
echo ""

# Handle stop/remove options
if [ "$STOP_ONLY" = true ]; then
    echo -e "${YELLOW}Stopping container: $CONTAINER_NAME${NC}"
    if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
        docker stop "$CONTAINER_NAME" 2>/dev/null || true
        echo -e "${GREEN}✅ Container stopped${NC}"
    else
        echo -e "${YELLOW}⚠️  Container not found${NC}"
    fi
    exit 0
fi

if [ "$REMOVE_ONLY" = true ]; then
    echo -e "${YELLOW}Stopping and removing container: $CONTAINER_NAME${NC}"
    if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
        docker stop "$CONTAINER_NAME" 2>/dev/null || true
        docker rm "$CONTAINER_NAME" 2>/dev/null || true
        echo -e "${GREEN}✅ Container stopped and removed${NC}"
    else
        echo -e "${YELLOW}⚠️  Container not found${NC}"
    fi
    exit 0
fi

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

# Step 1: Stop and remove existing container if it exists
echo -e "${YELLOW}Step 1: Checking for existing container...${NC}"
if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo -e "${BLUE}ℹ️  Found existing container, stopping and removing...${NC}"
    docker stop "$CONTAINER_NAME" 2>/dev/null || true
    docker rm "$CONTAINER_NAME" 2>/dev/null || true
    echo -e "${GREEN}✅ Existing container removed${NC}"
else
    echo -e "${GREEN}✅ No existing container found${NC}"
fi
echo ""

# Step 2: Build the image
echo -e "${YELLOW}Step 2: Building Docker image...${NC}"
echo "Image: $IMAGE_NAME:$IMAGE_TAG"
echo "Directory: $APP_DIR"
echo ""

cd "$APP_DIR"

if ! docker build -t "$IMAGE_NAME:$IMAGE_TAG" .; then
    echo -e "${RED}❌ Error: Docker build failed${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Docker image built successfully${NC}"
echo ""

# Step 3: Run the container
echo -e "${YELLOW}Step 3: Running container...${NC}"
echo "Container name: $CONTAINER_NAME"
echo "Port mapping: $HOST_PORT:$CONTAINER_PORT"
echo ""

if ! docker run -d \
    --name "$CONTAINER_NAME" \
    -p "$HOST_PORT:$CONTAINER_PORT" \
    -e PORT="$CONTAINER_PORT" \
    -e NAMESPACE=localhost \
    "$IMAGE_NAME:$IMAGE_TAG"; then
    echo -e "${RED}❌ Error: Failed to start container${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Container started successfully${NC}"
echo ""

# Step 4: Wait for container to be ready
echo -e "${YELLOW}Step 4: Waiting for application to be ready...${NC}"
sleep 3

# Check if container is running
if ! docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo -e "${RED}❌ Error: Container is not running${NC}"
    echo "Container logs:"
    docker logs "$CONTAINER_NAME"
    exit 1
fi

echo -e "${GREEN}✅ Container is running${NC}"
echo ""

# Step 5: Test the application
echo -e "${YELLOW}Step 5: Testing application...${NC}"
echo ""

# Test root endpoint
echo -e "${CYAN}Testing root endpoint (/)...${NC}"
if curl -s -f "http://localhost:$HOST_PORT/" > /dev/null; then
    echo -e "${GREEN}✅ Root endpoint is responding${NC}"
    curl -s "http://localhost:$HOST_PORT/"
    echo ""
else
    echo -e "${YELLOW}⚠️  Root endpoint not responding yet (may need more time)${NC}"
fi
echo ""

# Test health endpoint
echo -e "${CYAN}Testing health endpoint (/health)...${NC}"
if curl -s -f "http://localhost:$HOST_PORT/health" > /dev/null; then
    echo -e "${GREEN}✅ Health endpoint is responding${NC}"
    curl -s "http://localhost:$HOST_PORT/health" | python3 -m json.tool 2>/dev/null || curl -s "http://localhost:$HOST_PORT/health"
    echo ""
else
    echo -e "${YELLOW}⚠️  Health endpoint not responding yet${NC}"
fi
echo ""

# Test info endpoint
echo -e "${CYAN}Testing info endpoint (/info)...${NC}"
if curl -s -f "http://localhost:$HOST_PORT/info" > /dev/null; then
    echo -e "${GREEN}✅ Info endpoint is responding${NC}"
    curl -s "http://localhost:$HOST_PORT/info" | python3 -m json.tool 2>/dev/null || curl -s "http://localhost:$HOST_PORT/info"
    echo ""
else
    echo -e "${YELLOW}⚠️  Info endpoint not responding yet${NC}"
fi
echo ""

# Summary
echo "=========================================="
echo -e "${GREEN}✅ Build and Run Complete!${NC}"
echo "=========================================="
echo ""
echo "Container Details:"
echo "  Name: $CONTAINER_NAME"
echo "  Image: $IMAGE_NAME:$IMAGE_TAG"
echo "  Status: $(docker ps --filter name=$CONTAINER_NAME --format '{{.Status}}')"
echo "  Port: http://localhost:$HOST_PORT"
echo ""
echo "Access URLs:"
echo "  Root:    http://localhost:$HOST_PORT/"
echo "  Health:  http://localhost:$HOST_PORT/health"
echo "  Info:    http://localhost:$HOST_PORT/info"
echo ""
echo "Useful Commands:"
echo "  View logs:    docker logs -f $CONTAINER_NAME"
echo "  Stop:         ./scripts/build-and-run-edge-ai-dev-local.sh --stop"
echo "  Remove:       ./scripts/build-and-run-edge-ai-dev-local.sh --remove"
echo "  Shell access: docker exec -it $CONTAINER_NAME /bin/bash"
echo ""
