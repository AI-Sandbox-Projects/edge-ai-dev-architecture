# Design & architecture by Dang Hoang, AI Engineer


output "master_node_public_ip" {
  description = "Public IP address of the Kubernetes master node"
  value       = aws_instance.k8s_master.public_ip
}

output "master_node_private_ip" {
  description = "Private IP address of the Kubernetes master node"
  value       = aws_instance.k8s_master.private_ip
}

output "master_node_ssh_command" {
  description = "SSH command to connect to the master node"
  value       = "ssh -i ~/.ssh/${var.create_key_pair ? aws_key_pair.k8s_key[0].key_name : var.existing_key_name}.pem ubuntu@${aws_instance.k8s_master.public_ip}"
}

output "worker_nodes_public_ips" {
  description = "Public IP addresses of the Kubernetes worker nodes"
  value       = aws_instance.k8s_worker[*].public_ip
}

output "worker_nodes_private_ips" {
  description = "Private IP addresses of the Kubernetes worker nodes"
  value       = aws_instance.k8s_worker[*].private_ip
}

output "kubeconfig_command" {
  description = "Command to get kubeconfig from master node"
  value       = "scp -i ~/.ssh/${var.create_key_pair ? aws_key_pair.k8s_key[0].key_name : var.existing_key_name}.pem ubuntu@${aws_instance.k8s_master.public_ip}:~/.kube/config ~/.kube/config"
}

output "cluster_info" {
  description = "Cluster information"
  value = {
    master_ip     = aws_instance.k8s_master.public_ip
    worker_count  = var.worker_count
    instance_type = var.instance_type
  }
}
