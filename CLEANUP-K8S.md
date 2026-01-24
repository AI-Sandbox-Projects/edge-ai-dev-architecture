# Kubernetes Cleanup Guide

This guide provides commands to remove and clean up applications (containers) deployed on the Kubernetes cluster in AWS.

## Prerequisites

- `kubectl` configured and accessible
- `helm` installed (for Helm-managed applications)
- KUBECONFIG set to AWS cluster: `export KUBECONFIG=~/.kube/config-aws-k8s`

## Quick Reference

### Set KUBECONFIG
```bash
export KUBECONFIG=~/.kube/config-aws-k8s
```

### Verify Connection
```bash
kubectl get nodes
kubectl get namespaces
```

## Removing Applications

### Method 1: Using Helm (Recommended)

Helm is the cleanest way to remove applications that were deployed with Helm charts.

#### Remove hello-app
```bash
export KUBECONFIG=~/.kube/config-aws-k8s
helm uninstall hello-app -n namespace-dev
```

#### Remove hello-world2
```bash
export KUBECONFIG=~/.kube/config-aws-k8s
helm uninstall hello-world2 -n namespace-dev
```

#### Remove edge-ai-dev
```bash
export KUBECONFIG=~/.kube/config-aws-k8s
helm uninstall edge-ai-dev -n namespace-dev
```

#### Verify Helm Releases
```bash
helm list -n namespace-dev
```

### Method 2: Using kubectl (Direct Resource Deletion)

If Helm doesn't work or you want more control, use kubectl to delete resources directly.

#### Remove hello-app
```bash
export KUBECONFIG=~/.kube/config-aws-k8s

# Delete all resources by label
kubectl delete all,configmap -n namespace-dev -l app.kubernetes.io/name=hello-app

# Or delete individually:
kubectl delete deployment hello-app -n namespace-dev
kubectl delete service hello-app -n namespace-dev
kubectl delete configmap hello-app-config -n namespace-dev 2>/dev/null || true
```

#### Remove hello-world2
```bash
export KUBECONFIG=~/.kube/config-aws-k8s

# Delete all resources by label
kubectl delete all -n namespace-dev -l app.kubernetes.io/name=hello-world2

# Or delete individually:
kubectl delete deployment hello-world2 -n namespace-dev
kubectl delete service hello-world2 -n namespace-dev
```

#### Remove edge-ai-dev
```bash
export KUBECONFIG=~/.kube/config-aws-k8s

# Delete all resources by label
kubectl delete all -n namespace-dev -l app.kubernetes.io/name=edge-ai-dev

# Or delete individually:
kubectl delete deployment edge-ai-dev -n namespace-dev
kubectl delete service edge-ai-dev -n namespace-dev
```

### Method 3: Remove All Applications in Namespace

To remove all applications from the `namespace-dev` namespace:

```bash
export KUBECONFIG=~/.kube/config-aws-k8s

# Remove all Helm releases
helm uninstall hello-app -n namespace-dev
helm uninstall hello-world2 -n namespace-dev
helm uninstall edge-ai-dev -n namespace-dev

# Or remove all resources (be careful!)
kubectl delete all --all -n namespace-dev
kubectl delete configmap --all -n namespace-dev
```

## Verification Commands

### Check What's Running
```bash
export KUBECONFIG=~/.kube/config-aws-k8s

# List all pods
kubectl get pods -n namespace-dev

# List all services
kubectl get svc -n namespace-dev

# List all deployments
kubectl get deployments -n namespace-dev

# List all resources
kubectl get all -n namespace-dev

# List Helm releases
helm list -n namespace-dev
```

### Check Specific Application
```bash
export KUBECONFIG=~/.kube/config-aws-k8s

# Check hello-app
kubectl get all,configmap -n namespace-dev -l app.kubernetes.io/name=hello-app

# Check hello-world2
kubectl get all -n namespace-dev -l app.kubernetes.io/name=hello-world2

# Check edge-ai-dev
kubectl get all -n namespace-dev -l app.kubernetes.io/name=edge-ai-dev
```

### Verify Cleanup
After removal, verify nothing remains:

```bash
export KUBECONFIG=~/.kube/config-aws-k8s

# Should return "No resources found"
kubectl get all -n namespace-dev -l app.kubernetes.io/name=hello-app
kubectl get all -n namespace-dev -l app.kubernetes.io/name=hello-world2
kubectl get all -n namespace-dev -l app.kubernetes.io/name=edge-ai-dev
```

## Complete Cleanup Script

Here's a complete script to remove all applications:

```bash
#!/bin/bash
# cleanup-all-apps.sh

export KUBECONFIG=~/.kube/config-aws-k8s
NAMESPACE="namespace-dev"

echo "=========================================="
echo "Cleaning up all applications in $NAMESPACE"
echo "=========================================="
echo ""

# Remove Helm releases
echo "Removing Helm releases..."
helm uninstall hello-app -n $NAMESPACE 2>/dev/null && echo "✅ hello-app removed" || echo "⚠️  hello-app not found"
helm uninstall hello-world2 -n $NAMESPACE 2>/dev/null && echo "✅ hello-world2 removed" || echo "⚠️  hello-world2 not found"
helm uninstall edge-ai-dev -n $NAMESPACE 2>/dev/null && echo "✅ edge-ai-dev removed" || echo "⚠️  edge-ai-dev not found"

echo ""
echo "Verifying cleanup..."
kubectl get all -n $NAMESPACE

echo ""
echo "=========================================="
echo "✅ Cleanup complete!"
echo "=========================================="
```

## Cleanup by Resource Type

### Remove All Pods
```bash
export KUBECONFIG=~/.kube/config-aws-k8s
kubectl delete pods --all -n namespace-dev
```

### Remove All Services
```bash
export KUBECONFIG=~/.kube/config-aws-k8s
kubectl delete svc --all -n namespace-dev
```

### Remove All Deployments
```bash
export KUBECONFIG=~/.kube/config-aws-k8s
kubectl delete deployments --all -n namespace-dev
```

### Remove All ConfigMaps
```bash
export KUBECONFIG=~/.kube/config-aws-k8s
kubectl delete configmaps --all -n namespace-dev
```

### Remove All ReplicaSets (orphaned)
```bash
export KUBECONFIG=~/.kube/config-aws-k8s
kubectl delete replicasets --all -n namespace-dev
```

## Troubleshooting

### Application Won't Delete

If an application won't delete, check for finalizers:

```bash
export KUBECONFIG=~/.kube/config-aws-k8s

# Check deployment
kubectl get deployment hello-app -n namespace-dev -o yaml | grep finalizers

# Force delete (if needed)
kubectl delete deployment hello-app -n namespace-dev --force --grace-period=0
```

### Pods Stuck in Terminating

If pods are stuck in "Terminating" state:

```bash
export KUBECONFIG=~/.kube/config-aws-k8s

# Get pod name
kubectl get pods -n namespace-dev

# Force delete
kubectl delete pod <pod-name> -n namespace-dev --force --grace-period=0
```

### Service Won't Delete

If a service (especially LoadBalancer) won't delete:

```bash
export KUBECONFIG=~/.kube/config-aws-k8s

# Check service
kubectl get svc hello-world2 -n namespace-dev

# Delete with force
kubectl delete svc hello-world2 -n namespace-dev --force --grace-period=0
```

**Note**: LoadBalancer services may take a few minutes to fully delete as AWS needs to remove the load balancer.

## Cleanup Checklist

After cleanup, verify:

- [ ] All pods are removed: `kubectl get pods -n namespace-dev`
- [ ] All services are removed: `kubectl get svc -n namespace-dev`
- [ ] All deployments are removed: `kubectl get deployments -n namespace-dev`
- [ ] All Helm releases are removed: `helm list -n namespace-dev`
- [ ] No resources remain: `kubectl get all -n namespace-dev`

## Quick Commands Reference

```bash
# Set KUBECONFIG
export KUBECONFIG=~/.kube/config-aws-k8s

# Remove hello-app
helm uninstall hello-app -n namespace-dev

# Remove hello-world2
helm uninstall hello-world2 -n namespace-dev

# Remove edge-ai-dev
helm uninstall edge-ai-dev -n namespace-dev

# List all resources
kubectl get all -n namespace-dev

# List Helm releases
helm list -n namespace-dev

# Verify cleanup
kubectl get all -n namespace-dev -l app.kubernetes.io/name=hello-app
```

## Important Notes

1. **LoadBalancer Services**: If you have LoadBalancer services, they may take 2-5 minutes to fully delete as AWS removes the load balancer.

2. **Persistent Volumes**: If applications use PersistentVolumes, they won't be deleted automatically. Delete them manually if needed:
   ```bash
   kubectl delete pv <volume-name>
   ```

3. **Namespaces**: This guide assumes cleanup within the `namespace-dev` namespace. To remove the entire namespace:
   ```bash
   kubectl delete namespace namespace-dev
   ```

4. **Helm History**: Helm keeps a history of releases. To remove history:
   ```bash
   helm uninstall <release-name> -n namespace-dev
   # History is automatically cleaned up
   ```

## Related Documentation

- [TEARDOWN.md](./TEARDOWN.md) - Complete AWS infrastructure teardown
- [BACKUP-RESTORE.md](./BACKUP-RESTORE.md) - Backup and restore procedures
- [SECURITY.md](./SECURITY.md) - Security best practices

---

**Last Updated**: January 2026  
**Maintained by**: AI Engineering Lab

---

*Design & architecture by Dang Hoang, AI Engineer*
