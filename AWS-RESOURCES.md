# AWS Resources Summary for Kubernetes Project

This document lists all AWS services and resources currently running for this project.

## How to List All Resources

Run the following commands to get a complete list:

```bash
# Set AWS region
export AWS_REGION=ca-central-1

# List all resources
./list-aws-resources.sh
```

Or use individual commands below.

## EC2 Instances

```bash
aws ec2 describe-instances --region ca-central-1 \
  --filters "Name=tag:Name,Values=*k8s*" \
  --query 'Reservations[*].Instances[*].[InstanceId,State.Name,InstanceType,PublicIpAddress,PrivateIpAddress,Tags[?Key==`Name`].Value|[0]]' \
  --output table
```

**Expected Resources:**
- 1 Master node (control-plane)
- 2 Worker nodes (default)

## Security Groups

```bash
aws ec2 describe-security-groups --region ca-central-1 \
  --filters "Name=group-name,Values=*k8s*" \
  --query 'SecurityGroups[*].[GroupId,GroupName,Description]' \
  --output table
```

**Expected Resources:**
- `*-k8s-master-sg` - Security group for master node
- `*-k8s-worker-sg` - Security group for worker nodes

## Load Balancers

### Application/Network Load Balancers (ALB/NLB)

```bash
aws elbv2 describe-load-balancers --region ca-central-1 \
  --query 'LoadBalancers[*].[LoadBalancerName,DNSName,State.Code,Type]' \
  --output table
```

**Note**: LoadBalancers are only created if:
- Kubernetes services use `type: LoadBalancer`
- AWS Cloud Controller Manager is installed

### Classic Load Balancers (ELB)

```bash
aws elb describe-load-balancers --region ca-central-1 \
  --query 'LoadBalancerDescriptions[*].[LoadBalancerName,DNSName]' \
  --output table
```

## EBS Volumes

```bash
aws ec2 describe-volumes --region ca-central-1 \
  --filters "Name=tag:Name,Values=*k8s*" \
  --query 'Volumes[*].[VolumeId,State,Size,VolumeType,Attachments[0].InstanceId]' \
  --output table
```

**Expected Resources:**
- Root volumes for each EC2 instance (encrypted GP3 volumes)

## Elastic IPs

```bash
aws ec2 describe-addresses --region ca-central-1 \
  --query 'Addresses[*].[PublicIp,AllocationId,AssociationId,InstanceId]' \
  --output table
```

**Note**: This project uses dynamic public IPs (not Elastic IPs) unless configured otherwise.

## Key Pairs

```bash
aws ec2 describe-key-pairs --region ca-central-1 \
  --query 'KeyPairs[?contains(KeyName, `k8s`) || contains(KeyName, `terraform`)].KeyName' \
  --output table
```

## Kubernetes Resources

### Services

```bash
export KUBECONFIG=~/.kube/config-aws-k8s
kubectl get svc --all-namespaces
```

### Pods

```bash
kubectl get pods --all-namespaces
```

### Helm Releases

```bash
helm list --all-namespaces
```

## Terraform State

```bash
terraform state list
```

This shows all resources managed by Terraform.

## Complete Resource Listing Script

Create a script to list everything:

```bash
#!/bin/bash
# list-aws-resources.sh

REGION="ca-central-1"

echo "=== EC2 Instances ==="
aws ec2 describe-instances --region $REGION \
  --filters "Name=tag:Name,Values=*k8s*" \
  --query 'Reservations[*].Instances[*].[InstanceId,State.Name,InstanceType,PublicIpAddress,PrivateIpAddress,Tags[?Key==`Name`].Value|[0]]' \
  --output table

echo ""
echo "=== Security Groups ==="
aws ec2 describe-security-groups --region $REGION \
  --filters "Name=group-name,Values=*k8s*" \
  --query 'SecurityGroups[*].[GroupId,GroupName,Description]' \
  --output table

echo ""
echo "=== Load Balancers (ALB/NLB) ==="
aws elbv2 describe-load-balancers --region $REGION \
  --query 'LoadBalancers[*].[LoadBalancerName,DNSName,State.Code,Type]' \
  --output table 2>/dev/null || echo "No ALB/NLB found"

echo ""
echo "=== Classic Load Balancers ==="
aws elb describe-load-balancers --region $REGION \
  --query 'LoadBalancerDescriptions[*].[LoadBalancerName,DNSName]' \
  --output table 2>/dev/null || echo "No Classic ELB found"

echo ""
echo "=== EBS Volumes ==="
aws ec2 describe-volumes --region $REGION \
  --filters "Name=tag:Name,Values=*k8s*" \
  --query 'Volumes[*].[VolumeId,State,Size,VolumeType,Attachments[0].InstanceId]' \
  --output table

echo ""
echo "=== Elastic IPs ==="
aws ec2 describe-addresses --region $REGION \
  --query 'Addresses[*].[PublicIp,AllocationId,AssociationId,InstanceId]' \
  --output table

echo ""
echo "=== Key Pairs ==="
aws ec2 describe-key-pairs --region $REGION \
  --query 'KeyPairs[?contains(KeyName, `k8s`) || contains(KeyName, `terraform`)].KeyName' \
  --output table

echo ""
echo "=== Kubernetes Services ==="
export KUBECONFIG=~/.kube/config-aws-k8s
kubectl get svc --all-namespaces 2>/dev/null || echo "Kubernetes not accessible"

echo ""
echo "=== Helm Releases ==="
helm list --all-namespaces 2>/dev/null || echo "Helm not accessible"

echo ""
echo "=== Terraform State ==="
terraform state list 2>/dev/null || echo "Terraform state not found"
```

## Cost Estimation

To estimate costs:

```bash
# Check AWS Cost Explorer (requires AWS Console access)
# Or use AWS Cost and Billing API

# List running instances and their types
aws ec2 describe-instances --region ca-central-1 \
  --filters "Name=tag:Name,Values=*k8s*" "Name=instance-state-name,Values=running" \
  --query 'Reservations[*].Instances[*].[InstanceType,State.Name]' \
  --output table
```

## Quick Summary Command

```bash
# One-liner to see all resources
echo "Instances:" && aws ec2 describe-instances --region ca-central-1 --filters "Name=tag:Name,Values=*k8s*" --query 'Reservations[*].Instances[*].InstanceId' --output text | wc -w && \
echo "Security Groups:" && aws ec2 describe-security-groups --region ca-central-1 --filters "Name=group-name,Values=*k8s*" --query 'SecurityGroups[*].GroupId' --output text | wc -w && \
echo "Load Balancers:" && aws elbv2 describe-load-balancers --region ca-central-1 --query 'LoadBalancers[*].LoadBalancerArn' --output text | wc -w
```

---

*Design & architecture by Dang Hoang, AI Engineer*
