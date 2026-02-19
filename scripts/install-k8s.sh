#!/bin/bash
# Design & architecture by Dang Hoang, AI Engineer
set -e

# Variables from Terraform
NODE_TYPE="${node_type}"
MASTER_IP="${master_ip}"

# Update system
sudo apt-get update
sudo apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release

# Add Kubernetes repository (using the new repository format)
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.28/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.28/deb/ /' | sudo tee /etc/apt/sources.list.d/kubernetes.list

# Install Kubernetes components
sudo apt-get update
sudo apt-get install -y kubelet kubeadm kubectl
sudo apt-mark hold kubelet kubeadm kubectl

# Disable swap
sudo swapoff -a
sudo sed -i '/ swap / s/^\(.*\)$/#\1/g' /etc/fstab

# Configure sysctl
cat <<EOF | sudo tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF

sudo modprobe overlay
sudo modprobe br_netfilter

cat <<EOF | sudo tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF

sudo sysctl --system

# Install containerd
sudo apt-get update
sudo apt-get install -y containerd
sudo mkdir -p /etc/containerd
containerd config default | sudo tee /etc/containerd/config.toml
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
sudo systemctl restart containerd
sudo systemctl enable containerd

# Configure kubelet
sudo systemctl daemon-reload
sudo systemctl enable kubelet

if [ "$NODE_TYPE" = "master" ]; then
    # Initialize Kubernetes master
    echo "Initializing Kubernetes master node..."
    sudo kubeadm init --pod-network-cidr=10.244.0.0/16 --ignore-preflight-errors=Swap
    
    # Configure kubectl for current user and for ubuntu (cloud-init runs as root, $HOME=/root)
    mkdir -p $HOME/.kube
    sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
    sudo chown $(id -u):$(id -g) $HOME/.kube/config
    if [ -d /home/ubuntu ] && [ "$(id -u)" -eq 0 ]; then
        mkdir -p /home/ubuntu/.kube
        cp -i /etc/kubernetes/admin.conf /home/ubuntu/.kube/config
        chown ubuntu:ubuntu /home/ubuntu/.kube/config
    fi
    
    # Install Flannel CNI
    kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml

    # Allow workloads on master (single-node cluster)
    kubectl taint nodes --all node-role.kubernetes.io/control-plane- 2>/dev/null || true

    # Generate join command and save it
    kubeadm token create --print-join-command > /tmp/join-command.sh
    chmod +x /tmp/join-command.sh
    
    # Start a simple HTTP server to serve the join command (port 8080)
    # This allows worker nodes to fetch the join command
    nohup python3 -m http.server 8080 --directory /tmp > /tmp/http-server.log 2>&1 &
    
    echo "Master node initialized successfully!"
    echo "Join command available at http://$(hostname -I | awk '{print $1}'):8080/join-command.sh"
else
    # Wait for master to be ready and cluster to initialize
    echo "Waiting for master node to be ready..."
    max_attempts=30
    attempt=0
    
    while [ $attempt -lt $max_attempts ]; do
        if curl -s --connect-timeout 5 "http://$MASTER_IP:8080/join-command.sh" > /tmp/join-command.sh; then
            echo "Join command retrieved successfully!"
            chmod +x /tmp/join-command.sh
            break
        fi
        attempt=$((attempt + 1))
        echo "Attempt $attempt/$max_attempts: Master not ready yet, waiting..."
        sleep 10
    done
    
    if [ -f /tmp/join-command.sh ] && [ -s /tmp/join-command.sh ]; then
        echo "Joining worker node to cluster..."
        sudo bash /tmp/join-command.sh
        echo "Worker node joined successfully!"
    else
        echo "ERROR: Could not retrieve join command from master."
        echo "Please manually join this node using the join command from the master node."
        echo "Master IP: $MASTER_IP"
    fi
fi

# Enable kubelet
sudo systemctl start kubelet
sudo systemctl enable kubelet

echo "Kubernetes installation completed for $NODE_TYPE node!"
