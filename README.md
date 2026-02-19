# Kubernetes on AWS EC2 with Terraform

This Terraform project provisions a Kubernetes cluster on AWS EC2 instances running Ubuntu 22.04 LTS.

## Features

- **Master Node**: Single Kubernetes master node (control plane)
- **Worker Nodes**: Configurable number of worker nodes (default: 2)
- **Instance Type**: t3.medium (configurable)
- **OS**: Ubuntu 22.04 LTS
- **CNI**: Flannel
- **Security**: Security groups configured for Kubernetes communication
- **Storage**: Encrypted EBS volumes

## Prerequisites

1. **AWS Account** with appropriate permissions
2. **Terraform** >= 1.0 installed
3. **AWS CLI** configured with credentials
4. **SSH Key Pair** in AWS (or provide public key to create one)

## Quick Start

1. **Clone or navigate to this directory**

2. **Configure variables**

   Copy the example variables file:
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

   Edit `terraform.tfvars` with your values:
   ```hcl
   aws_region      = "us-east-1"
   project_name    = "my-k8s-cluster"
   existing_key_name = "your-aws-key-name"
   worker_count    = 2
   ```

3. **Initialize Terraform**

   ```bash
   terraform init
   ```

4. **Review the execution plan**

   ```bash
   terraform plan
   ```

5. **Apply the configuration**

   ```bash
   terraform apply
   ```

6. **Access your cluster**

   After deployment, SSH to the master node:
   ```bash
   ssh -i ~/.ssh/your-key.pem ubuntu@<master-public-ip>
   ```

   Copy kubeconfig to your local machine:
   ```bash
   scp -i ~/.ssh/your-key.pem ubuntu@<master-public-ip>:~/.kube/config ~/.kube/config
   ```

   Verify cluster status:
   ```bash
   kubectl get nodes
   ```

## Configuration Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `aws_region` | AWS region to deploy resources | `us-east-1` |
| `project_name` | Name prefix for resources | `k8s-cluster` |
| `environment` | Environment name | `dev` |
| `instance_type` | EC2 instance type | `t3.medium` |
| `worker_count` | Number of worker nodes | `2` |
| `volume_size` | Root volume size in GB | `20` |
| `create_key_pair` | Whether to create new key pair | `false` |
| `existing_key_name` | Existing AWS key pair name | `""` |
| `ssh_public_key` | SSH public key (if creating new) | `""` |

## Architecture

- **VPC**: Uses default VPC
- **Security Groups**: 
  - Master node: Allows SSH, Kubernetes API (6443), and required ports
  - Worker nodes: Allows SSH, Kubelet API, and NodePort services
- **Networking**: Flannel CNI with 10.244.0.0/16 pod network
- **Storage**: Encrypted GP3 EBS volumes

## Worker Node Joining

The worker nodes are configured to automatically join the cluster. However, if you need to manually join a worker node:

1. SSH to the master node
2. Get the join command:
   ```bash
   kubeadm token create --print-join-command
   ```
3. SSH to the worker node and run the join command

## Outputs

After `terraform apply`, you'll see:
- Master node public/private IPs
- Worker node public/private IPs
- SSH commands
- Kubeconfig copy command

## Connecting from another developer machine

If you're on a **different machine** (new laptop, teammate, CI) and need to use `kubectl` or Helm against this cluster, see **[CONNECT-FROM-ANOTHER-MACHINE.md](CONNECT-FROM-ANOTHER-MACHINE.md)**. It covers prerequisites, SSH tunnel setup, kubeconfig, and both script-based and manual steps.

## ArgoCD (GitOps)

To install ArgoCD on this cluster, see **[README-ARGOCD.md](README-ARGOCD.md)**. Use `./scripts/install-argocd.sh` (with cluster access and tunnel running).

## Cleanup

To destroy all resources:
```bash
terraform destroy
```

## Notes

- The default namespace is used as specified
- The cluster uses Flannel for pod networking
- All nodes are in the default VPC
- Security groups allow SSH from anywhere (0.0.0.0/0) - consider restricting in production
- Worker nodes wait 60 seconds for master to initialize before attempting to join

## Troubleshooting

### Check node status
```bash
kubectl get nodes
```

### Check pods
```bash
kubectl get pods --all-namespaces
```

### View master node logs
```bash
journalctl -u kubelet -f
```

### Reset a node (if needed)
```bash
sudo kubeadm reset
```

### LoadBalancer Service Stuck in Pending

If a LoadBalancer service shows `<pending>` status:

**Cause**: AWS Cloud Controller Manager is not installed (required for self-managed clusters)

**Solutions**:
1. **Use NodePort instead** (recommended for this setup):
   ```yaml
   service:
     type: NodePort
     nodePort: 30080
   ```

2. **Use port forwarding** (most reliable):
   ```bash
   kubectl port-forward -n <namespace> svc/<service-name> 8080:80
   ```

3. **Install AWS Cloud Controller Manager** (for production):
   - See project docs for LoadBalancer/CCM setup
   - Requires IAM role configuration and cloud controller manager installation

## LoadBalancer Service Type Limitation

**Important**: This self-managed Kubernetes cluster (installed with kubeadm) **does not have the AWS Cloud Controller Manager installed by default**. This means:

- **LoadBalancer services will remain in `<pending>` state** and will not provision AWS LoadBalancers automatically
- **NodePort services work** and are accessible via EC2 public IPs on ports 30000-32767
- **Port forwarding works** and is the most reliable method for development

### To Enable LoadBalancer Services

To use LoadBalancer service type, you need to:

1. **Install AWS Cloud Controller Manager** - This allows Kubernetes to create and manage AWS resources
2. **Configure IAM Roles** - EC2 instances need permissions to create LoadBalancers
3. **Attach IAM Roles to Instances** - Link the IAM role to your EC2 instances

**Current Recommendation**: 
- For **development**: Use **NodePort** or **port forwarding** (kubectl port-forward)
- For **production**: Install AWS Cloud Controller Manager first, then use LoadBalancer service type

See project documentation for setting up LoadBalancer support (e.g. AWS Cloud Controller Manager).

## Security Considerations

For production use, consider:
- Restricting SSH access to specific IP ranges
- Using AWS Systems Manager Session Manager instead of SSH
- Implementing proper IAM roles and policies
- Using encrypted EBS volumes (already enabled)
- Setting up VPC peering or VPN for secure access
- Installing AWS Cloud Controller Manager for LoadBalancer support
- Implementing network policies in Kubernetes

## Contributing

Use **ai-engineering-lab** as the commit author when pushing to this repo. See [CONTRIBUTING.md](CONTRIBUTING.md) for Git configuration.

## License

This project is provided as-is for educational and development purposes.

---

*Design & architecture by Dang Hoang, AI Engineer*
