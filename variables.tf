# Design & architecture by Dang Hoang, AI Engineer


variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "ca-central-1"
}

variable "project_name" {
  description = "Name of the project (used for resource naming)"
  type        = string
  default     = "k8s-cluster"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "instance_type" {
  description = "EC2 instance type (t3.xlarge for CPU-only; g4dn.xlarge for GPU / NVIDIA T4)"
  type        = string
  default     = "t3.xlarge"
}

variable "worker_count" {
  description = "Number of worker nodes"
  type        = number
  default     = 0
}

variable "worker_instance_type" {
  description = "EC2 instance type for worker nodes (e.g. g4dn.xlarge for GPU). If unset, uses instance_type."
  type        = string
  default     = null
}

variable "volume_size" {
  description = "Size of the root volume in GB"
  type        = number
  default     = 20
}

variable "create_key_pair" {
  description = "Whether to create a new key pair"
  type        = bool
  default     = false
}

variable "existing_key_name" {
  description = "Name of existing AWS key pair (if create_key_pair is false)"
  type        = string
  default     = ""
}

variable "ssh_public_key" {
  description = "SSH public key for key pair creation (if create_key_pair is true and ssh_public_key_file is not set)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "ssh_public_key_file" {
  description = "Path to SSH public key file (relative to project root). Used when create_key_pair is true. Example: k8s-cluster-key.pub"
  type        = string
  default     = ""
}

variable "ssh_key_filename" {
  description = "Basename of SSH private key in ~/.ssh/ (for Terraform output commands). Use this if your key file is named differently from the AWS key pair name (e.g. k8s-cluster-key.pem instead of k8s-cluster-k8s-key.pem)."
  type        = string
  default     = "k8s-cluster-key.pem"
}
