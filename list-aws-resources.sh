#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer
# List all AWS resources for this Kubernetes project

REGION="ca-central-1"

echo "=========================================="
echo "AWS Resources for Kubernetes Project"
echo "=========================================="
echo ""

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
LBS=$(aws elbv2 describe-load-balancers --region $REGION --query 'LoadBalancers[*].LoadBalancerArn' --output text 2>/dev/null)
if [ -z "$LBS" ]; then
  echo "No Application/Network Load Balancers found"
else
  aws elbv2 describe-load-balancers --region $REGION \
    --query 'LoadBalancers[*].[LoadBalancerName,DNSName,State.Code,Type]' \
    --output table
fi

echo ""
echo "=== Classic Load Balancers ==="
CLASSIC_LBS=$(aws elb describe-load-balancers --region $REGION --query 'LoadBalancerDescriptions[*].LoadBalancerName' --output text 2>/dev/null)
if [ -z "$CLASSIC_LBS" ]; then
  echo "No Classic Load Balancers found"
else
  aws elb describe-load-balancers --region $REGION \
    --query 'LoadBalancerDescriptions[*].[LoadBalancerName,DNSName]' \
    --output table
fi

echo ""
echo "=== EBS Volumes ==="
aws ec2 describe-volumes --region $REGION \
  --filters "Name=tag:Name,Values=*k8s*" \
  --query 'Volumes[*].[VolumeId,State,Size,VolumeType,Attachments[0].InstanceId]' \
  --output table

echo ""
echo "=== Elastic IPs ==="
EIPS=$(aws ec2 describe-addresses --region $REGION --query 'Addresses[*].AllocationId' --output text 2>/dev/null)
if [ -z "$EIPS" ]; then
  echo "No Elastic IPs found"
else
  aws ec2 describe-addresses --region $REGION \
    --query 'Addresses[*].[PublicIp,AllocationId,AssociationId,InstanceId]' \
    --output table
fi

echo ""
echo "=== Key Pairs ==="
aws ec2 describe-key-pairs --region $REGION \
  --query 'KeyPairs[?contains(KeyName, `k8s`) || contains(KeyName, `terraform`)].KeyName' \
  --output table

echo ""
echo "=== Kubernetes Services ==="
if [ -f ~/.kube/config-aws-k8s ]; then
  export KUBECONFIG=~/.kube/config-aws-k8s
  kubectl get svc --all-namespaces 2>/dev/null || echo "Kubernetes cluster not accessible"
else
  echo "Kubeconfig not found at ~/.kube/config-aws-k8s"
fi

echo ""
echo "=== Helm Releases ==="
if command -v helm &> /dev/null && [ -f ~/.kube/config-aws-k8s ]; then
  export KUBECONFIG=~/.kube/config-aws-k8s
  helm list --all-namespaces 2>/dev/null || echo "Helm not accessible"
else
  echo "Helm not installed or kubeconfig not found"
fi

echo ""
echo "=== Terraform State ==="
if [ -f terraform.tfstate ]; then
  terraform state list 2>/dev/null | head -20
else
  echo "Terraform state file not found"
fi

echo ""
echo "=========================================="
echo "Summary Complete"
echo "=========================================="
