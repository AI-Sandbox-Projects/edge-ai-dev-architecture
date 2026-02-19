#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer
# deploy-edge-ai-dev.sh
# Script to deploy edge-ai-dev using Helm with image ID tag from Docker Hub
# Usage: ./deploy-edge-ai-dev.sh [--dry-run]

set -e  # Exit on error

# Parse arguments
DRY_RUN=true  # Default to dry-run for safety
for arg in "$@"; do
    case $arg in
        --deploy)
            DRY_RUN=false
            shift
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --help|-h)
            echo "Usage: $0 [--deploy|--dry-run]"
            echo ""
            echo "Options:"
            echo "  --deploy     Actually deploy to Kubernetes (default is dry-run)"
            echo "  --dry-run    Show what would be done without deploying (default)"
            echo "  --help, -h   Show this help message"
            echo ""
            echo "Note: By default, the script runs in dry-run mode for safety."
            echo "      Use --deploy to actually deploy to Kubernetes."
            exit 0
            ;;
        *)
            echo "Unknown option: $arg"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Configuration
IMAGE_NAME="aiengineeringlab/edge-ai-dev"
DOCKER_USERNAME="aiengineeringlab"
NAMESPACE="namespace-dev"
RELEASE_NAME="edge-ai-dev"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HELM_CHART_DIR="$PROJECT_ROOT/edge-ai-dev/helm/edge-ai-dev"
VALUES_FILE="$HELM_CHART_DIR/values.yaml"
VALUES_BACKUP="$HELM_CHART_DIR/values.yaml.backup"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo "=========================================="
echo "Edge AI Dev - Helm Deploy Script"
if [ "$DRY_RUN" = true ]; then
    echo -e "${CYAN}🔍 DRY-RUN MODE (no changes will be made)${NC}"
    echo -e "${YELLOW}💡 Use --deploy flag to actually deploy${NC}"
else
    echo -e "${GREEN}🚀 DEPLOY MODE (will make actual changes)${NC}"
fi
echo "=========================================="
echo ""

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}❌ Error: kubectl is not installed${NC}"
    exit 1
fi

# Check if helm is available
if ! command -v helm &> /dev/null; then
    echo -e "${RED}❌ Error: helm is not installed${NC}"
    exit 1
fi

# Check KUBECONFIG
if [ -z "$KUBECONFIG" ]; then
    if [ -f ~/.kube/config-aws-k8s ]; then
        export KUBECONFIG=~/.kube/config-aws-k8s
        echo -e "${BLUE}ℹ️  Using kubeconfig: ~/.kube/config-aws-k8s${NC}"
    else
        echo -e "${YELLOW}⚠️  Warning: KUBECONFIG not set and ~/.kube/config-aws-k8s not found${NC}"
        echo "Please set KUBECONFIG or ensure kubeconfig is accessible"
    fi
else
    echo -e "${BLUE}ℹ️  Using KUBECONFIG: $KUBECONFIG${NC}"
fi

# Check if helm chart directory exists
if [ ! -d "$HELM_CHART_DIR" ]; then
    echo -e "${RED}❌ Error: Helm chart directory not found at $HELM_CHART_DIR${NC}"
    exit 1
fi

# Check if values.yaml exists
if [ ! -f "$VALUES_FILE" ]; then
    echo -e "${RED}❌ Error: values.yaml not found at $VALUES_FILE${NC}"
    exit 1
fi

# Step 1: Get Image ID from Docker Hub
echo -e "${YELLOW}Step 1: Getting image ID from Docker Hub...${NC}"

# Try to get image ID from local image first
LOCAL_IMAGE_ID=$(docker images "$IMAGE_NAME:latest" --format "{{.ID}}" 2>/dev/null | head -1)

if [ -n "$LOCAL_IMAGE_ID" ]; then
    SHORT_IMAGE_ID=${LOCAL_IMAGE_ID:0:12}
    echo -e "${GREEN}✅ Found local image ID: $SHORT_IMAGE_ID${NC}"
    echo "Using local image ID for deployment"
elif [ -n "${EDGE_AI_IMAGE_TAG:-}" ]; then
    SHORT_IMAGE_ID="$EDGE_AI_IMAGE_TAG"
    echo -e "${GREEN}✅ Using image tag from EDGE_AI_IMAGE_TAG: $SHORT_IMAGE_ID${NC}"
else
    echo -e "${YELLOW}⚠️  Local image not found, checking Docker Hub...${NC}"
    
    # Prompt user for image ID or try to get from Docker Hub
    echo "Please provide the image ID tag to use:"
    echo "  (You can find this from: https://hub.docker.com/r/$IMAGE_NAME/tags)"
    echo "  Or set EDGE_AI_IMAGE_TAG=latest (or your tag) for non-interactive deploy"
    echo -n "Enter image ID tag (or press Enter to use 'latest'): "
    read USER_IMAGE_ID
    
    if [ -z "$USER_IMAGE_ID" ]; then
        SHORT_IMAGE_ID="latest"
        echo -e "${YELLOW}⚠️  Using 'latest' tag (not recommended for production)${NC}"
    else
        SHORT_IMAGE_ID="$USER_IMAGE_ID"
        echo -e "${GREEN}✅ Using provided image ID: $SHORT_IMAGE_ID${NC}"
    fi
fi

echo ""

# Step 2: Backup values.yaml
echo -e "${YELLOW}Step 2: Backing up values.yaml...${NC}"
if [ "$DRY_RUN" = true ]; then
    echo -e "${CYAN}[DRY-RUN] Would backup: $VALUES_FILE -> $VALUES_BACKUP${NC}"
else
    cp "$VALUES_FILE" "$VALUES_BACKUP"
    echo -e "${GREEN}✅ Backup created: $VALUES_BACKUP${NC}"
fi
echo ""

# Step 3: Update values.yaml with image ID tag
echo -e "${YELLOW}Step 3: Updating values.yaml with image ID tag...${NC}"

if [ "$DRY_RUN" = true ]; then
    echo -e "${CYAN}[DRY-RUN] Would update values.yaml:${NC}"
    echo "  Current tag: $(grep 'tag:' "$VALUES_FILE" | head -1)"
    echo "  New tag: tag: \"$SHORT_IMAGE_ID\""
    echo "  Pull Policy: Always"
else
    # Check if we're on macOS (uses BSD sed) or Linux (uses GNU sed)
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS - update tag line specifically
        sed -i '' "s|tag: \".*\"|tag: \"$SHORT_IMAGE_ID\"|g" "$VALUES_FILE"
        sed -i '' "s|tag: '.*'|tag: \"$SHORT_IMAGE_ID\"|g" "$VALUES_FILE"
        # Ensure pullPolicy is Always
        sed -i '' "s|pullPolicy:.*|pullPolicy: Always|g" "$VALUES_FILE"
    else
        # Linux - update tag line specifically
        sed -i "s|tag: \".*\"|tag: \"$SHORT_IMAGE_ID\"|g" "$VALUES_FILE"
        sed -i "s|tag: '.*'|tag: \"$SHORT_IMAGE_ID\"|g" "$VALUES_FILE"
        # Ensure pullPolicy is Always
        sed -i "s|pullPolicy:.*|pullPolicy: Always|g" "$VALUES_FILE"
    fi
    
    echo -e "${GREEN}✅ Updated values.yaml:${NC}"
    echo "  Image: $IMAGE_NAME:$SHORT_IMAGE_ID"
    echo "  Pull Policy: Always"
fi
echo ""

# Step 4: Check if release exists
echo -e "${YELLOW}Step 4: Checking if Helm release exists...${NC}"
cd "$HELM_CHART_DIR"

if helm list -n "$NAMESPACE" | grep -q "^$RELEASE_NAME"; then
    DEPLOY_ACTION="upgrade"
    echo -e "${BLUE}ℹ️  Release '$RELEASE_NAME' exists, will perform upgrade${NC}"
else
    DEPLOY_ACTION="install"
    echo -e "${BLUE}ℹ️  Release '$RELEASE_NAME' does not exist, will perform install${NC}"
fi
echo ""

# Step 5: Check namespace exists
echo -e "${YELLOW}Step 5: Checking namespace...${NC}"
if ! kubectl get namespace "$NAMESPACE" &>/dev/null; then
    if [ "$DRY_RUN" = true ]; then
        echo -e "${CYAN}[DRY-RUN] Would create namespace: $NAMESPACE${NC}"
    else
        echo -e "${YELLOW}⚠️  Namespace '$NAMESPACE' does not exist, creating...${NC}"
        kubectl create namespace "$NAMESPACE"
        echo -e "${GREEN}✅ Namespace created${NC}"
    fi
else
    echo -e "${GREEN}✅ Namespace '$NAMESPACE' exists${NC}"
fi
echo ""

# Step 6: Deploy with Helm
echo -e "${YELLOW}Step 6: Deploying with Helm ($DEPLOY_ACTION)...${NC}"
echo "Release: $RELEASE_NAME"
echo "Namespace: $NAMESPACE"
echo "Chart: $HELM_CHART_DIR"
echo "Image: $IMAGE_NAME:$SHORT_IMAGE_ID"
echo ""

if [ "$DRY_RUN" = true ]; then
    echo -e "${CYAN}[DRY-RUN] Would run: helm $DEPLOY_ACTION $RELEASE_NAME . --namespace $NAMESPACE -f values.yaml${NC}"
    echo ""
    echo -e "${CYAN}[DRY-RUN] Running helm $DEPLOY_ACTION with --dry-run --debug to show what would be deployed:${NC}"
    echo ""
    
    if [ "$DEPLOY_ACTION" == "install" ]; then
        helm install "$RELEASE_NAME" . --namespace "$NAMESPACE" -f values.yaml --dry-run --debug 2>&1 | head -100
    else
        helm upgrade "$RELEASE_NAME" . --namespace "$NAMESPACE" -f values.yaml --dry-run --debug 2>&1 | head -100
    fi
    
    echo ""
    echo -e "${CYAN}[DRY-RUN] Dry-run completed. No changes were made.${NC}"
else
    if [ "$DEPLOY_ACTION" == "install" ]; then
        if ! helm install "$RELEASE_NAME" . --namespace "$NAMESPACE" -f values.yaml; then
            echo -e "${RED}❌ Error: Helm install failed${NC}"
            echo "Restoring values.yaml from backup..."
            cp "$VALUES_BACKUP" "$VALUES_FILE"
            exit 1
        fi
    else
        if ! helm upgrade "$RELEASE_NAME" . --namespace "$NAMESPACE" -f values.yaml; then
            echo -e "${RED}❌ Error: Helm upgrade failed${NC}"
            echo "Restoring values.yaml from backup..."
            cp "$VALUES_BACKUP" "$VALUES_FILE"
            exit 1
        fi
    fi
    
    echo -e "${GREEN}✅ Helm $DEPLOY_ACTION completed successfully${NC}"
fi
echo ""

# Step 7: Verify deployment
if [ "$DRY_RUN" = false ]; then
    echo -e "${YELLOW}Step 7: Verifying deployment...${NC}"
    sleep 5

    echo "Helm Release Status:"
    helm list -n "$NAMESPACE" | grep "$RELEASE_NAME" || echo "Release not found"

    echo ""
    echo "Pods Status:"
    kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/name=edge-ai-dev

    echo ""
    echo "Service Status:"
    kubectl get svc -n "$NAMESPACE" -l app.kubernetes.io/name=edge-ai-dev

    echo ""

    # Step 8: Show pod logs (first few lines)
    echo -e "${YELLOW}Step 8: Checking pod logs...${NC}"
    POD_NAME=$(kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/name=edge-ai-dev -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
    if [ -n "$POD_NAME" ]; then
        echo "Logs from pod: $POD_NAME"
        kubectl logs -n "$NAMESPACE" "$POD_NAME" --tail=10 2>/dev/null || echo "Logs not available yet"
    else
        echo "No pods found yet (may still be starting)"
    fi
    echo ""
else
    echo -e "${CYAN}[DRY-RUN] Skipping verification (no deployment was made)${NC}"
    echo ""
fi

# Summary
echo "=========================================="
if [ "$DRY_RUN" = true ]; then
    echo -e "${CYAN}🔍 Dry-Run Complete!${NC}"
else
    echo -e "${GREEN}✅ Deployment Complete!${NC}"
fi
echo "=========================================="
echo ""
echo "Deployment Details:"
echo "  Action: Helm $DEPLOY_ACTION"
echo "  Release: $RELEASE_NAME"
echo "  Namespace: $NAMESPACE"
echo "  Image: $IMAGE_NAME:$SHORT_IMAGE_ID"
if [ "$DRY_RUN" = true ]; then
    echo "  Values File: $VALUES_FILE (would be updated with image ID)"
    echo "  Backup: $VALUES_BACKUP (would be created)"
    echo ""
    echo -e "${CYAN}To actually deploy, use the --deploy flag:${NC}"
    echo "  ./scripts/deploy-edge-ai-dev.sh --deploy"
else
    echo "  Values File: $VALUES_FILE (updated with image ID)"
    echo "  Backup: $VALUES_BACKUP (original values.yaml)"
    echo ""
    echo "Next Steps:"
    echo "  1. Check pod status: kubectl get pods -n $NAMESPACE -l app.kubernetes.io/name=edge-ai-dev"
    echo "  2. Check service: kubectl get svc -n $NAMESPACE -l app.kubernetes.io/name=edge-ai-dev"
    echo "  3. View logs: kubectl logs -n $NAMESPACE -l app.kubernetes.io/name=edge-ai-dev"
    echo "  4. Test application: kubectl port-forward -n $NAMESPACE svc/$RELEASE_NAME 8080:80"
    echo ""
    echo -e "${YELLOW}Note: values.yaml has been updated with image ID tag${NC}"
    echo "Original values.yaml backed up to: $VALUES_BACKUP"
fi
echo ""
