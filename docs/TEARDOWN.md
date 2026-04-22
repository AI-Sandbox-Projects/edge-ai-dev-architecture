# Teardown Guide - Deleting AWS Services and Kubernetes Resources

This guide provides step-by-step instructions to completely tear down and delete all AWS services and Kubernetes resources created for this project.

## ⚠️ Important Notes

- **Backup First**: If you have any important data, back it up before proceeding
- **Costs**: Orphaned resources (especially LoadBalancers) will continue to incur costs
- **Order Matters**: Delete Kubernetes resources BEFORE destroying Terraform infrastructure
- **Verification**: Always verify resources are deleted to avoid unexpected charges

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Step 1: Delete Kubernetes Resources](#step-1-delete-kubernetes-resources)
3. [Step 2: Clean Up LoadBalancers](#step-2-clean-up-loadbalancers)
4. [Step 3: Destroy Terraform Infrastructure](#step-3-destroy-terraform-infrastructure)
5. [Step 4: Manual Cleanup (If Needed)](#step-4-manual-cleanup-if-needed)
6. [Step 5: Verification](#step-5-verification)
7. [Troubleshooting](#troubleshooting)

## Prerequisites

- Access to the Kubernetes cluster (kubectl configured)
- Helm installed and configured
- Terraform installed
- AWS CLI configured with appropriate permissions
- SSH access to master node (if needed)

## Step 1: Delete Kubernetes Resources

### 1.1 List All Helm Releases

```bash
# Set kubeconfig (if using port forwarding)
export KUBECONFIG=~/.kube/config-aws-k8s

# List all Helm releases
helm list --all-namespaces
```

### 1.2 Delete Helm Releases

```bash
# Delete project Helm releases (edge-ai-dev, unusual-login-detection, etc.)
helm uninstall edge-ai-dev --namespace namespace-dev 2>/dev/null || true
helm uninstall unusual-login-detection --namespace namespace-dev 2>/dev/null || true
helm uninstall demo --namespace demo 2>/dev/null || true

# Verify all releases are deleted
helm list --all-namespaces
```

### 1.3 Delete Namespaces (Optional)

```bash
# Delete namespace-dev (this will delete all resources in the namespace)
kubectl delete namespace namespace-dev

# Verify namespace is deleted
kubectl get namespaces
```

### 1.4 Delete Any Remaining Resources

```bash
# List all resources in namespace-dev
kubectl get all -n namespace-dev

# Delete any remaining services (especially LoadBalancer types)
kubectl delete svc --all -n namespace-dev

# Delete any remaining deployments
kubectl delete deployment --all -n namespace-dev

# Delete any remaining pods
kubectl delete pod --all -n namespace-dev
```

## Step 2: Clean Up LoadBalancers

### 2.1 Wait for LoadBalancer Deletion

After deleting Kubernetes services, wait 2-5 minutes for AWS to automatically delete the LoadBalancers.

### 2.2 Check for Orphaned LoadBalancers

```bash
# List all LoadBalancers in the region
aws elbv2 describe-load-balancers --region ca-central-1

# List Classic LoadBalancers (if any)
aws elb describe-load-balancers --region ca-central-1
```

### 2.3 Manually Delete Orphaned LoadBalancers

If LoadBalancers still exist after deleting services:

```bash
# For Application/Network LoadBalancers (ALB/NLB)
aws elbv2 describe-load-balancers --region ca-central-1 \
  --query 'LoadBalancers[*].[LoadBalancerName,LoadBalancerArn]' \
  --output table

# Delete a specific LoadBalancer
aws elbv2 delete-load-balancer \
  --load-balancer-arn <LOAD_BALANCER_ARN> \
  --region ca-central-1

# For Classic LoadBalancers (ELB)
aws elb describe-load-balancers --region ca-central-1 \
  --query 'LoadBalancerDescriptions[*].LoadBalancerName' \
  --output table

# Delete a Classic LoadBalancer
aws elb delete-load-balancer \
  --load-balancer-name <LOAD_BALANCER_NAME> \
  --region ca-central-1
```

### 2.4 Delete LoadBalancer Target Groups

```bash
# List target groups
aws elbv2 describe-target-groups --region ca-central-1

# Delete target groups (if orphaned)
aws elbv2 delete-target-group \
  --target-group-arn <TARGET_GROUP_ARN> \
  --region ca-central-1
```

## Step 3: Destroy Terraform Infrastructure

### 3.1 Navigate to Terraform Directory

```bash
cd /Users/admin/project-ai/project-zero/k8s-terraform
```

### 3.2 Review What Will Be Destroyed

```bash
# Review the destroy plan
terraform plan -destroy
```

This will show you:
- EC2 instances (master and worker nodes)
- Security groups
- Any other resources created by Terraform

### 3.3 Destroy Infrastructure

```bash
# Destroy all Terraform-managed resources
terraform destroy

# Or use auto-approve (be careful!)
terraform destroy -auto-approve
```

### 3.4 Verify Terraform State

```bash
# Check if any resources remain
terraform state list

# If state is empty, you're good
```

## Step 4: Manual Cleanup (If Needed)

### 4.1 Check for Orphaned EC2 Instances

```bash
# List all EC2 instances
aws ec2 describe-instances --region ca-central-1 \
  --filters "Name=tag:Name,Values=*k8s*" \
  --query 'Reservations[*].Instances[*].[InstanceId,State.Name,Tags[?Key==`Name`].Value|[0]]' \
  --output table

# Terminate any remaining instances
aws ec2 terminate-instances \
  --instance-ids <INSTANCE_ID> \
  --region ca-central-1
```

### 4.2 Check for Orphaned Security Groups

```bash
# List security groups
aws ec2 describe-security-groups --region ca-central-1 \
  --filters "Name=group-name,Values=*k8s*" \
  --query 'SecurityGroups[*].[GroupId,GroupName]' \
  --output table

# Delete security groups (only if not in use)
aws ec2 delete-security-group \
  --group-id <SECURITY_GROUP_ID> \
  --region ca-central-1
```

### 4.3 Check for Orphaned EBS Volumes

```bash
# List EBS volumes
aws ec2 describe-volumes --region ca-central-1 \
  --filters "Name=tag:Name,Values=*k8s*" \
  --query 'Volumes[*].[VolumeId,State,Size]' \
  --output table

# Delete volumes (be careful - this is permanent!)
aws ec2 delete-volume \
  --volume-id <VOLUME_ID> \
  --region ca-central-1
```

### 4.4 Check for Orphaned Elastic IPs

```bash
# List Elastic IPs
aws ec2 describe-addresses --region ca-central-1 \
  --query 'Addresses[*].[PublicIp,AllocationId,AssociationId]' \
  --output table

# Release Elastic IPs (if any)
aws ec2 release-address \
  --allocation-id <ALLOCATION_ID> \
  --region ca-central-1
```

### 4.5 Check for Orphaned Key Pairs

```bash
# List key pairs
aws ec2 describe-key-pairs --region ca-central-1 \
  --query 'KeyPairs[*].KeyName' \
  --output table

# Delete key pairs (if created by Terraform)
aws ec2 delete-key-pair \
  --key-name <KEY_NAME> \
  --region ca-central-1
```

## Step 5: Verification

### 5.1 Verify No EC2 Instances Remain

```bash
aws ec2 describe-instances --region ca-central-1 \
  --filters "Name=tag:Name,Values=*k8s*" \
  --query 'Reservations[*].Instances[*].InstanceId' \
  --output table
```

Should return empty or only show terminated instances.

### 5.2 Verify No LoadBalancers Remain

```bash
# Check ALB/NLB
aws elbv2 describe-load-balancers --region ca-central-1

# Check Classic ELB
aws elb describe-load-balancers --region ca-central-1
```

### 5.3 Verify No Security Groups Remain

```bash
aws ec2 describe-security-groups --region ca-central-1 \
  --filters "Name=group-name,Values=*k8s*" \
  --query 'SecurityGroups[*].GroupId' \
  --output table
```

### 5.4 Check AWS Billing

```bash
# Check current month's costs (if AWS Cost Explorer is enabled)
# Or check AWS Console → Billing & Cost Management
```

## Troubleshooting

### Issue: LoadBalancer Not Deleting

**Problem**: LoadBalancer remains after deleting Kubernetes service.

**Solution**:
```bash
# Check if service still exists
kubectl get svc --all-namespaces | grep LoadBalancer

# Force delete the service
kubectl delete svc <SERVICE_NAME> -n <NAMESPACE> --force --grace-period=0

# Wait 5 minutes, then manually delete if still exists
aws elbv2 delete-load-balancer --load-balancer-arn <ARN> --region ca-central-1
```

### Issue: Terraform Destroy Fails

**Problem**: Terraform destroy fails with errors.

**Solutions**:
```bash
# Check what's blocking
terraform destroy

# If instances won't terminate, check for protection
aws ec2 describe-instance-attribute \
  --instance-id <INSTANCE_ID> \
  --attribute disableApiTermination \
  --region ca-central-1

# Disable termination protection
aws ec2 modify-instance-attribute \
  --instance-id <INSTANCE_ID> \
  --no-disable-api-termination \
  --region ca-central-1

# Retry destroy
terraform destroy
```

### Issue: Security Group Deletion Fails

**Problem**: Cannot delete security group (dependencies exist).

**Solution**:
```bash
# Find dependencies
aws ec2 describe-security-groups --group-ids <SG_ID> --region ca-central-1

# Remove rules that reference other security groups
aws ec2 revoke-security-group-ingress \
  --group-id <SG_ID> \
  --protocol tcp \
  --port 22 \
  --source-group <SOURCE_SG_ID> \
  --region ca-central-1

# Then retry deletion
```

### Issue: Orphaned Resources Found

**Problem**: Resources exist that weren't created by Terraform.

**Solution**:
1. Check AWS Console for all resources
2. Use AWS Resource Groups to find resources by tags
3. Manually delete using AWS CLI or Console
4. Consider using AWS Config to track resource creation

## Complete Teardown Script

Here's a complete script to automate the teardown (use with caution):

```bash
#!/bin/bash
set -e

REGION="ca-central-1"
NAMESPACE="namespace-dev"

echo "Starting teardown process..."

# Step 1: Delete Helm releases
echo "Deleting Helm releases..."
export KUBECONFIG=~/.kube/config-aws-k8s
helm uninstall edge-ai-dev --namespace $NAMESPACE 2>/dev/null || true
helm uninstall unusual-login-detection --namespace $NAMESPACE 2>/dev/null || true
helm uninstall demo --namespace demo 2>/dev/null || true

# Step 2: Wait for LoadBalancer deletion
echo "Waiting for LoadBalancer deletion (2 minutes)..."
sleep 120

# Step 3: Delete orphaned LoadBalancers
echo "Checking for orphaned LoadBalancers..."
LBS=$(aws elbv2 describe-load-balancers --region $REGION --query 'LoadBalancers[*].LoadBalancerArn' --output text)
for LB in $LBS; do
  echo "Deleting LoadBalancer: $LB"
  aws elbv2 delete-load-balancer --load-balancer-arn $LB --region $REGION || true
done

# Step 4: Destroy Terraform
echo "Destroying Terraform infrastructure..."
cd /Users/admin/project-ai/project-zero/k8s-terraform
terraform destroy -auto-approve

# Step 5: Cleanup orphaned resources
echo "Cleaning up orphaned resources..."
# Add specific cleanup commands here

echo "Teardown complete!"
```

## Best Practices

1. **Always delete Kubernetes resources first** - This ensures LoadBalancers are cleaned up automatically
2. **Wait between steps** - Give AWS time to process deletions (2-5 minutes)
3. **Verify before proceeding** - Check that resources are actually deleted
4. **Monitor costs** - Check AWS billing after teardown to ensure no unexpected charges
5. **Keep Terraform state** - Consider backing up `terraform.tfstate` before destroy (for reference)

## Quick Reference

```bash
# Quick teardown commands
export KUBECONFIG=~/.kube/config-aws-k8s
helm uninstall edge-ai-dev --namespace namespace-dev 2>/dev/null || true
helm uninstall unusual-login-detection --namespace namespace-dev 2>/dev/null || true
helm uninstall demo --namespace demo 2>/dev/null || true
kubectl delete namespace namespace-dev 2>/dev/null || true
kubectl delete namespace demo 2>/dev/null || true
cd /Users/admin/project-ai/project-zero/k8s-terraform
terraform destroy
```

## Support

If you encounter issues:
1. Check AWS Console for resource status
2. Review CloudTrail logs for API errors
3. Check Terraform state: `terraform state list`
4. Verify AWS CLI permissions
5. Check Kubernetes cluster connectivity

---

**Remember**: Always verify that all resources are deleted to avoid unexpected AWS charges!

---

*Design & architecture by Dang Hoang, AI Engineer*
