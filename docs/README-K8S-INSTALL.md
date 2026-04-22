# How to Install Kubernetes on Linux (Manual Installation)

This guide provides step-by-step instructions for manually installing Kubernetes on Linux systems without using Terraform or cloud automation tools.

## Table of Contents

- [Prerequisites](#prerequisites)
- [System Requirements](#system-requirements)
- [Step 1: Prepare All Nodes](#step-1-prepare-all-nodes)
- [Step 2: Install Container Runtime](#step-2-install-container-runtime)
- [Step 3: Install Kubernetes Components](#step-3-install-kubernetes-components)
- [Step 4: Initialize Master Node](#step-4-initialize-master-node)
- [Step 5: Install CNI Plugin (Flannel)](#step-5-install-cni-plugin-flannel)
- [Step 6: Join Worker Nodes](#step-6-join-worker-nodes)
- [Step 7: Verify Installation](#step-7-verify-installation)
- [Troubleshooting](#troubleshooting)

## Prerequisites

- Multiple Linux machines (or VMs) - at least one master and one worker node
- Root or sudo access on all machines
- Network connectivity between all nodes
- SSH access to all nodes (for remote installation)

## System Requirements

### Minimum Requirements

- **OS**: Ubuntu 20.04/22.04, Debian 11/12, CentOS 7/8, or RHEL 7/8
- **CPU**: 2 cores minimum (4+ recommended)
- **RAM**: 2GB minimum (4GB+ recommended)
- **Disk**: 20GB minimum free space
- **Network**: All nodes must be able to communicate with each other

### Port Requirements

Ensure the following ports are open on all nodes:

**Master Node:**
- 6443 (Kubernetes API server)
- 2379-2380 (etcd server client API)
- 10250 (kubelet API)
- 10259 (kube-scheduler)
- 10257 (kube-controller-manager)

**Worker Nodes:**
- 10250 (kubelet API)
- 30000-32767 (NodePort Services)

**All Nodes:**
- 8472 (Flannel VXLAN)
- 51820/51821 (Flannel UDP)

## Step 1: Prepare All Nodes

### 1.1 Update System Packages

```bash
# Ubuntu/Debian
sudo apt-get update && sudo apt-get upgrade -y

# CentOS/RHEL
sudo yum update -y
```

### 1.2 Disable Swap

Kubernetes requires swap to be disabled:

```bash
# Disable swap temporarily
sudo swapoff -a

# Disable swap permanently
sudo sed -i '/ swap / s/^\(.*\)$/#\1/g' /etc/fstab
```

### 1.3 Configure Kernel Parameters

Create or update `/etc/modules-load.d/k8s.conf`:

```bash
cat <<EOF | sudo tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF
```

Load the modules:

```bash
sudo modprobe overlay
sudo modprobe br_netfilter
```

Configure sysctl parameters:

```bash
cat <<EOF | sudo tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF
```

Apply the changes:

```bash
sudo sysctl --system
```

### 1.4 Configure Hostnames (Optional but Recommended)

On each node, set a unique hostname:

```bash
# On master node
sudo hostnamectl set-hostname master-node

# On worker node 1
sudo hostnamectl set-hostname worker-node-1

# On worker node 2
sudo hostnamectl set-hostname worker-node-2
```

Add entries to `/etc/hosts` on all nodes:

```bash
sudo tee -a /etc/hosts <<EOF
<MASTER_IP> master-node
<WORKER1_IP> worker-node-1
<WORKER2_IP> worker-node-2
EOF
```

Replace `<MASTER_IP>`, `<WORKER1_IP>`, `<WORKER2_IP>` with actual IP addresses.

## Step 2: Install Container Runtime

Kubernetes requires a container runtime. This guide uses **containerd**.

### 2.1 Install containerd

**Ubuntu/Debian:**

```bash
# Install prerequisites
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg lsb-release

# Add Docker's official GPG key
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

# Set up repository
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install containerd
sudo apt-get update
sudo apt-get install -y containerd.io
```

**CentOS/RHEL:**

```bash
# Install prerequisites
sudo yum install -y yum-utils

# Add Docker repository
sudo yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo

# Install containerd
sudo yum install -y containerd.io
```

### 2.2 Configure containerd

```bash
# Create default configuration
sudo mkdir -p /etc/containerd
containerd config default | sudo tee /etc/containerd/config.toml

# Enable systemd cgroup driver
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml

# Restart containerd
sudo systemctl restart containerd
sudo systemctl enable containerd
```

### 2.3 Verify containerd Installation

```bash
sudo systemctl status containerd
```

## Step 3: Install Kubernetes Components

### 3.1 Add Kubernetes Repository

**Ubuntu/Debian:**

```bash
# Add Kubernetes GPG key
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.28/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

# Add Kubernetes repository
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.28/deb/ /' | sudo tee /etc/apt/sources.list.d/kubernetes.list

# Update package list
sudo apt-get update
```

**CentOS/RHEL:**

```bash
# Add Kubernetes repository
cat <<EOF | sudo tee /etc/yum.repos.d/kubernetes.repo
[kubernetes]
name=Kubernetes
baseurl=https://pkgs.k8s.io/core:/stable:/v1.28/rpm/
enabled=1
gpgcheck=1
gpgkey=https://pkgs.k8s.io/core:/stable:/v1.28/rpm/repodata/repomd.xml.key
exclude=kubelet kubeadm kubectl cri-tools kubernetes-cni
EOF
```

### 3.2 Install kubeadm, kubelet, and kubectl

**Ubuntu/Debian:**

```bash
sudo apt-get install -y kubelet kubeadm kubectl
sudo apt-mark hold kubelet kubeadm kubectl
```

**CentOS/RHEL:**

```bash
sudo yum install -y kubelet kubeadm kubectl --disableexcludes=kubernetes
sudo systemctl enable --now kubelet
```

### 3.3 Verify Installation

```bash
kubeadm version
kubectl version --client
kubelet --version
```

## Step 4: Initialize Master Node

### 4.1 Initialize the Cluster

On the **master node**, run:

```bash
sudo kubeadm init --pod-network-cidr=10.244.0.0/16
```

**Note:** The `--pod-network-cidr=10.244.0.0/16` is required for Flannel. If using a different CNI, adjust accordingly.

The output will include:
- A `kubeadm join` command (save this for worker nodes)
- Instructions to set up kubectl

### 4.2 Set Up kubectl (as regular user)

```bash
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config
```

### 4.3 Verify Master Node Status

```bash
kubectl get nodes
```

The master node should show as `NotReady` until the CNI plugin is installed.

## Step 5: Install CNI Plugin (Flannel)

### 5.1 Install Flannel

On the **master node**, run:

```bash
kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml
```

### 5.2 Verify Flannel Installation

```bash
# Check Flannel pods
kubectl get pods -n kube-flannel

# Check master node status
kubectl get nodes
```

The master node should now show as `Ready`.

## Step 6: Join Worker Nodes

### 6.1 Get Join Command

On the **master node**, if you need to retrieve the join command:

```bash
kubeadm token create --print-join-command
```

Or use the join command from Step 4.1 output.

### 6.2 Join Worker Nodes

On each **worker node**, run the join command (with sudo):

```bash
sudo kubeadm join <MASTER_IP>:6443 --token <TOKEN> \
  --discovery-token-ca-cert-hash sha256:<HASH>
```

Replace:
- `<MASTER_IP>` with the master node's IP address
- `<TOKEN>` with the token from the join command
- `<HASH>` with the certificate hash from the join command

### 6.3 Verify Worker Nodes

On the **master node**, check node status:

```bash
kubectl get nodes
```

All nodes should show as `Ready` after a few moments.

## Step 7: Verify Installation

### 7.1 Check Cluster Status

```bash
# View all nodes
kubectl get nodes -o wide

# View all pods in kube-system namespace
kubectl get pods --all-namespaces

# View cluster info
kubectl cluster-info
```

### 7.2 Test the Cluster

Create a test deployment:

```bash
kubectl create deployment nginx --image=nginx
kubectl expose deployment nginx --port=80 --type=NodePort
kubectl get pods,svc
```

Access the service:

```bash
# Get the NodePort
kubectl get svc nginx

# Access from any node (replace <NODE_IP> and <NODE_PORT>)
curl http://<NODE_IP>:<NODE_PORT>
```

Clean up test resources:

```bash
kubectl delete deployment nginx
kubectl delete svc nginx
```

## Troubleshooting

### Common Issues

#### 1. Nodes Not Ready

**Check kubelet status:**
```bash
sudo systemctl status kubelet
```

**Check kubelet logs:**
```bash
sudo journalctl -u kubelet -f
```

#### 2. Pods Stuck in Pending

**Check pod events:**
```bash
kubectl describe pod <POD_NAME> -n <NAMESPACE>
```

**Check CNI plugin:**
```bash
kubectl get pods -n kube-flannel
kubectl logs -n kube-flannel <FLANNEL_POD_NAME>
```

#### 3. Cannot Pull Images

**Check containerd:**
```bash
sudo systemctl status containerd
sudo crictl images
```

**Check network connectivity:**
```bash
# Test DNS resolution
nslookup registry.k8s.io
```

#### 4. Reset and Reinitialize

If you need to start over:

**On master node:**
```bash
sudo kubeadm reset
sudo rm -rf /etc/cni/net.d
sudo rm -rf /var/lib/etcd
```

**On worker nodes:**
```bash
sudo kubeadm reset
```

#### 5. Firewall Issues

Ensure all required ports are open:

```bash
# Ubuntu/Debian (UFW)
sudo ufw allow 6443/tcp
sudo ufw allow 2379:2380/tcp
sudo ufw allow 10250/tcp
sudo ufw allow 10259/tcp
sudo ufw allow 10257/tcp
sudo ufw allow 8472/udp

# CentOS/RHEL (firewalld)
sudo firewall-cmd --permanent --add-port=6443/tcp
sudo firewall-cmd --permanent --add-port=2379-2380/tcp
sudo firewall-cmd --permanent --add-port=10250/tcp
sudo firewall-cmd --permanent --add-port=10259/tcp
sudo firewall-cmd --permanent --add-port=10257/tcp
sudo firewall-cmd --permanent --add-port=8472/udp
sudo firewall-cmd --reload
```

### Useful Commands

```bash
# View cluster components
kubectl get componentstatuses

# View node details
kubectl describe node <NODE_NAME>

# View all resources
kubectl get all --all-namespaces

# Check API server
kubectl cluster-info dump

# View kubelet logs
sudo journalctl -u kubelet -n 100

# View container runtime logs
sudo journalctl -u containerd -n 100
```

## Additional Resources

- [Kubernetes Official Documentation](https://kubernetes.io/docs/)
- [kubeadm Installation Guide](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/)
- [Flannel Documentation](https://github.com/flannel-io/flannel)
- [containerd Documentation](https://containerd.io/)

## Notes

- This guide installs Kubernetes version 1.28. To install a different version, adjust the repository URLs accordingly.
- For production environments, consider:
  - Setting up high availability (multiple master nodes)
  - Configuring persistent storage
  - Setting up RBAC and network policies
  - Implementing backup strategies for etcd
  - Configuring monitoring and logging

## License

This guide is provided as-is for educational and reference purposes.

---

*Design & architecture by Dang Hoang, AI Engineer*
