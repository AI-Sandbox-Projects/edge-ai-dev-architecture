#!/bin/bash
# Install NVIDIA driver + nvidia-container-toolkit on a Kubernetes worker (Ubuntu 22.04, g4dn).
# Run on the worker node (e.g. via SSH). May require reboot after for driver to load.
# Design & architecture by Dang Hoang, AI Engineer
set -e

echo "=========================================="
echo "NVIDIA driver + nvidia-container-toolkit"
echo "=========================================="

# 1. NVIDIA driver (Ubuntu 22.04: use distro package for T4/g4dn)
sudo apt-get update
sudo apt-get install -y linux-headers-$(uname -r) || true
sudo apt-get install -y nvidia-driver-535 || sudo apt-get install -y nvidia-driver-525 || sudo ubuntu-drivers install --no-install-recommends -y

# 2. If driver not yet loaded, need reboot then re-run this script for steps 3–6
if ! nvidia-smi &>/dev/null; then
  echo "Driver installed. Reboot the worker node to load the NVIDIA kernel module, then re-run this script to install nvidia-container-toolkit and configure containerd."
  echo "  Example: ssh ubuntu@<worker-ip> 'bash -s' < scripts/install-nvidia-worker.sh"
  exit 0
fi

# 3. NVIDIA Container Toolkit repo
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

# 4. Install toolkit
sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit

# 5. Configure containerd
sudo nvidia-ctk runtime configure --runtime=containerd

# 5b. Ensure main config imports conf.d (so 99-nvidia.toml is loaded)
if ! grep -q 'conf\.d' /etc/containerd/config.toml 2>/dev/null; then
  echo "Adding imports to /etc/containerd/config.toml for conf.d"
  sudo sed -i '1a imports = ["/etc/containerd/conf.d/*.toml"]' /etc/containerd/config.toml
fi

# 6. Restart containerd and kubelet
sudo systemctl restart containerd
sudo systemctl restart kubelet

echo "=========================================="
echo "Done. Verify: nvidia-smi"
echo "=========================================="
nvidia-smi
