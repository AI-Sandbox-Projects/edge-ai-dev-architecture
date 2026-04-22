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
  description = "EC2 instance type (t3.xlarge recommended for 1 master + ArgoCD + apps)"
  type        = string
  default     = "t3.xlarge"
}

variable "worker_count" {
  description = "Number of worker nodes"
  type        = number
  default     = 0
}

variable "worker_instance_type" {
  description = "EC2 instance type for worker nodes (defaults to instance_type if not set)"
  type        = string
  default     = ""
}

variable "volume_size" {
  description = "Size of the root volume in GB (master node)"
  type        = number
  default     = 20
}

variable "worker_volume_size" {
  description = "Root volume size in GB for worker nodes; set to 0 to use volume_size for workers as well"
  type        = number
  default     = 0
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
