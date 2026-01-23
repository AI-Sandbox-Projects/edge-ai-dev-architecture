# LoadBalancer Service Setup

## Current Status

The service has been changed to `LoadBalancer` type, but the LoadBalancer is showing as `<pending>`.

## Why LoadBalancer Might Be Pending

### Issue: AWS Cloud Controller Manager Not Installed

A self-managed Kubernetes cluster (installed with kubeadm) **does not automatically have the AWS Cloud Controller Manager** installed. This is required for Kubernetes to create AWS LoadBalancers.

### Solutions

#### Option 1: Install AWS Cloud Controller Manager (Recommended)

The AWS Cloud Controller Manager allows Kubernetes to create and manage AWS resources like LoadBalancers.

**Installation Steps:**

1. **Create IAM Policy for Cloud Controller Manager**

```bash
# Create IAM policy file
cat > ccm-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ec2:DescribeInstances",
        "ec2:DescribeRegions",
        "ec2:DescribeRouteTables",
        "ec2:DescribeSecurityGroups",
        "ec2:DescribeSubnets",
        "ec2:DescribeVolumes",
        "ec2:CreateSecurityGroup",
        "ec2:CreateTags",
        "ec2:CreateLoadBalancer",
        "ec2:CreateLoadBalancerListeners",
        "ec2:DeleteLoadBalancer",
        "ec2:DeleteLoadBalancerListeners",
        "ec2:ModifyLoadBalancerAttributes",
        "ec2:RegisterInstancesWithLoadBalancer",
        "ec2:DeregisterInstancesFromLoadBalancer",
        "ec2:DescribeLoadBalancers",
        "ec2:DescribeLoadBalancerAttributes",
        "elasticloadbalancing:DescribeLoadBalancers",
        "elasticloadbalancing:DescribeLoadBalancerAttributes",
        "elasticloadbalancing:ModifyLoadBalancerAttributes",
        "elasticloadbalancing:RegisterInstancesWithLoadBalancer",
        "elasticloadbalancing:DeregisterInstancesFromLoadBalancer",
        "elasticloadbalancing:CreateLoadBalancer",
        "elasticloadbalancing:DeleteLoadBalancer",
        "elasticloadbalancing:CreateLoadBalancerListeners",
        "elasticloadbalancing:DeleteLoadBalancerListeners"
      ],
      "Resource": "*"
    }
  ]
}
EOF

# Create IAM policy
aws iam create-policy \
  --policy-name KubernetesCloudControllerManager \
  --policy-document file://ccm-policy.json \
  --region ca-central-1
```

2. **Create IAM Role and Attach to EC2 Instances**

```bash
# Create IAM role (if not exists)
# Attach policy to role
# Attach role to EC2 instances
```

3. **Install Cloud Controller Manager**

```bash
# Download and apply the cloud controller manager manifest
kubectl apply -f https://raw.githubusercontent.com/kubernetes/cloud-provider-aws/master/examples/existing-cluster/cloud-controller-manager/rbac.yaml
kubectl apply -f https://raw.githubusercontent.com/kubernetes/cloud-provider-aws/master/examples/existing-cluster/cloud-controller-manager/daemonset.yaml
```

#### Option 2: Use NodePort (Current Working Solution)

Since NodePort is already working (though with intermittent connectivity), you can keep using it:

```yaml
# values.yaml
service:
  type: NodePort
  port: 80
  targetPort: 8080
  nodePort: 30080
```

#### Option 3: Use Ingress Controller

Install an Ingress controller (like nginx-ingress) which can provide:
- Stable DNS-based access
- SSL/TLS termination
- Better load balancing
- Standard HTTP/HTTPS ports

#### Option 4: Use Port Forwarding (Most Reliable for Development)

For development, port forwarding is the most reliable:

```bash
kubectl port-forward -n namespace-dev svc/hello-world2 8080:80
# Access: http://localhost:8080
```

## Current Recommendation

For **immediate use**, stick with **NodePort** or use **port forwarding**.

For **production**, you should:
1. Install AWS Cloud Controller Manager
2. Configure proper IAM roles
3. Then use LoadBalancer service type

## Check LoadBalancer Status

```bash
# Check service
kubectl get svc -n namespace-dev hello-world2

# Check events
kubectl get events -n namespace-dev --sort-by='.lastTimestamp' | grep hello-world2

# Check if LoadBalancer exists in AWS
aws elbv2 describe-load-balancers --region ca-central-1
```

## Revert to NodePort

If you want to revert back to NodePort:

```bash
# Update values.yaml
service:
  type: NodePort
  port: 80
  targetPort: 8080
  nodePort: 30080

# Upgrade
helm upgrade hello-world2 . --namespace namespace-dev -f values.yaml
```
