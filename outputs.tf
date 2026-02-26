# Design & architecture by Dang Hoang, AI Engineer


output "master_node_public_ip" {
  description = "Public IP address (Elastic IP) of the Kubernetes master node"
  value       = aws_eip.master.public_ip
}

output "master_node_private_ip" {
  description = "Private IP address of the Kubernetes master node"
  value       = aws_instance.k8s_master.private_ip
}

output "master_node_ssh_command" {
  description = "SSH command to connect to the master node"
  value       = "ssh -i ~/.ssh/${var.ssh_key_filename} ubuntu@${aws_eip.master.public_ip}"
}

output "worker_nodes_public_ips" {
  description = "Public IP addresses (Elastic IPs) of the Kubernetes worker nodes"
  value       = aws_eip.worker[*].public_ip
}

output "worker_nodes_private_ips" {
  description = "Private IP addresses of the Kubernetes worker nodes"
  value       = aws_instance.k8s_worker[*].private_ip
}

output "kubeconfig_command" {
  description = "Command to get kubeconfig from master node"
  value       = "scp -i ~/.ssh/${var.ssh_key_filename} ubuntu@${aws_eip.master.public_ip}:~/.kube/config ~/.kube/config"
}

output "cluster_info" {
  description = "Cluster information"
  value = {
    master_ip     = aws_eip.master.public_ip
    worker_count  = var.worker_count
    instance_type = var.instance_type
  }
}
