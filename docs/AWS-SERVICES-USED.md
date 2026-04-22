# AWS Services Used in This Project

All Amazon Web Services (and APIs) referenced or used by this repository. Region is **ca-central-1** (Canada Central) unless overridden.

---

## 1. Terraform-provisioned (main.tf)

| AWS Service | Terraform resource / data | Purpose |
|-------------|---------------------------|---------|
| **EC2** | `aws_instance.k8s_master`, `aws_instance.k8s_worker` | Kubernetes master and worker nodes (Ubuntu 22.04). |
| **EC2** | `data.aws_ami.ubuntu` | Latest Ubuntu 22.04 LTS AMI (Canonical). |
| **EC2** | `aws_key_pair.k8s_key` (optional) | SSH key pair for node access. |
| **VPC** | `data.aws_vpc.default` | Default VPC. |
| **VPC** | `data.aws_availability_zones.available` | Available AZs. |
| **VPC** | `data.aws_subnets.default` | Default subnets in the VPC. |
| **EC2 – Security Groups** | `aws_security_group.k8s_master`, `aws_security_group.k8s_worker` | Firewall rules for SSH, K8s API, NodePort, kubelet, etc. |

**Implicit:** EBS (root volumes for EC2; gp3, encrypted) is created with the instances.

---

## 2. AWS CLI / scripts and docs (not created by Terraform)

These are used for **listing**, **cleanup**, or **teardown** only.

| AWS Service | API / CLI | Where used |
|-------------|-----------|------------|
| **EC2** | `describe-instances`, `terminate-instances`, `describe-instance-attribute`, `modify-instance-attribute` | `list-aws-resources.sh`, TEARDOWN.md, AWS-RESOURCES.md |
| **EC2** | `describe-security-groups`, `delete-security-group`, `revoke-security-group-ingress` | `list-aws-resources.sh`, TEARDOWN.md, AWS-RESOURCES.md |
| **EC2** | `describe-volumes`, `delete-volume` | `list-aws-resources.sh`, TEARDOWN.md, AWS-RESOURCES.md |
| **EC2** | `describe-addresses`, `release-address` | `list-aws-resources.sh`, TEARDOWN.md, AWS-RESOURCES.md |
| **EC2** | `describe-key-pairs`, `delete-key-pair` | `list-aws-resources.sh`, TEARDOWN.md, AWS-RESOURCES.md |
| **Elastic Load Balancing v2 (ALB/NLB)** | `describe-load-balancers`, `delete-load-balancer` | `list-aws-resources.sh`, TEARDOWN.md, AWS-RESOURCES.md |
| **Elastic Load Balancing (Classic)** | `describe-load-balancers`, `delete-load-balancer` | `list-aws-resources.sh`, TEARDOWN.md, AWS-RESOURCES.md |
| **ELB v2 – Target Groups** | `describe-target-groups`, `delete-target-group` | TEARDOWN.md |

---

## 3. Referenced in docs (not implemented in this repo)

| AWS Service | Context |
|-------------|---------|
| **EKS** | README-EKS-ESTIMATE.md – cost comparison with self-managed EC2. |
| **IAM** | README.md, SECURITY.md, GITHUB-SETUP.md – recommended roles for EC2 / future use. |
| **S3** | SECURITY.md – recommended for Terraform state backend. |

---

## 4. Summary table

| Service | Provisioned by Terraform? | Used in scripts/docs? |
|---------|----------------------------|------------------------|
| EC2 (instances, AMI, key pair) | Yes | Yes (list/teardown) |
| VPC (default, subnets, AZs) | Data only | — |
| EC2 Security Groups | Yes | Yes (list/teardown) |
| EBS (root volumes) | Yes (with EC2) | Yes (list/teardown) |
| Elastic IPs | No | Yes (list/teardown) |
| ELB (Classic) | No | Yes (list/teardown) |
| ELB v2 (ALB/NLB + target groups) | No | Yes (list/teardown) |
| EKS | No | Referenced (cost docs) |
| IAM | No | Referenced (best practices) |
| S3 | No | Referenced (state backend) |

---

## 5. Quick check commands (region: ca-central-1)

From the project root, after configuring AWS CLI:

```bash
./list-aws-resources.sh
```

Or manually:

```bash
export REGION=ca-central-1
aws ec2 describe-instances --region $REGION --filters "Name=tag:Name,Values=*k8s*" --query 'Reservations[*].Instances[*].[InstanceId,State.Name]' --output table
aws ec2 describe-security-groups --region $REGION --filters "Name=group-name,Values=*k8s*" --output table
aws elbv2 describe-load-balancers --region $REGION --output table
aws ec2 describe-volumes --region $REGION --filters "Name=tag:Name,Values=*k8s*" --output table
aws ec2 describe-addresses --region $REGION --output table
aws ec2 describe-key-pairs --region $REGION --output table
```

---

*Design & architecture by Dang Hoang, AI Engineer*
