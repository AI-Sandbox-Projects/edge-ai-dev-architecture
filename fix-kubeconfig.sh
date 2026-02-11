#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer
# Script to fix kubeconfig for SSH tunnel

KUBECONFIG_FILE="$HOME/.kube/config-aws-k8s"
TEMP_FILE="/tmp/config-aws-k8s-fixed"

echo "🔧 Fixing kubeconfig for SSH tunnel..."

# Read the config and update it
cat "$KUBECONFIG_FILE" | \
  sed 's|server: https://.*:6443|server: https://127.0.0.1:6443|g' | \
  sed '/certificate-authority-data:/d' | \
  sed '/^    server:/a\
    insecure-skip-tls-verify: true' > "$TEMP_FILE"

# Check if temp file was created
if [ -f "$TEMP_FILE" ]; then
    echo "✅ Updated kubeconfig created at: $TEMP_FILE"
    echo ""
    echo "To apply the fix, run:"
    echo "  cp $TEMP_FILE $KUBECONFIG_FILE"
    echo ""
    echo "Or manually edit $KUBECONFIG_FILE and change:"
    echo "  server: https://172.31.45.99:6443"
    echo "to:"
    echo "  server: https://127.0.0.1:6443"
    echo ""
    echo "And add after 'server:' line:"
    echo "  insecure-skip-tls-verify: true"
    echo ""
    echo "And remove the 'certificate-authority-data:' line"
else
    echo "❌ Failed to create updated config"
fi
