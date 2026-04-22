# SSH Key Setup (when you don't have the private key)

If you get **Permission denied (publickey)** or **Identity file ... not accessible**, the EC2 instance was launched with an AWS key pair whose **private key you don't have**. Use a **new key** and recreate the instance.

## Steps

**1. Generate a new SSH key** (save private key under `~/.ssh/`):

```bash
ssh-keygen -t ed25519 -f ~/.ssh/k8s-cluster-key -N ""
```

This creates:
- `~/.ssh/k8s-cluster-key` (private key — keep this)
- `~/.ssh/k8s-cluster-key.pub` (public key)

**2. Copy the public key into the project** (so Terraform can upload it to AWS):

```bash
cd /Users/dang.hoang/AI-Projects/edge-ai-dev-architecture
cp ~/.ssh/k8s-cluster-key.pub ./k8s-cluster-key.pub
```

**3. Switch Terraform to use the new key**  
Edit `terraform.tfvars` and set:

```hcl
create_key_pair     = true
ssh_public_key_file = "k8s-cluster-key.pub"
# existing_key_name  = "k8s-cluster-key"   # comment out or remove
```

**4. Apply Terraform** (this will **replace** the master instance with a new one that uses your new key):

```bash
terraform apply -replace=aws_instance.k8s_master
# or: terraform plan   then   terraform apply
```

Wait for the new instance to be ready (a few minutes), then:

**5. SSH and connect**

```bash
ssh -i ~/.ssh/k8s-cluster-key ubuntu@$(terraform output -raw master_node_public_ip)
./connect-k8s.sh
```

The new instance will have a **new public IP** (from `terraform output master_node_public_ip`). Kubernetes will be reinstalled by user_data; allow ~5–10 minutes before using the cluster.
