# Enabling GPU (g4dn.xlarge) for ai-poc-container

Using a **g4dn.xlarge** instance gives the node an **NVIDIA T4 GPU**. That can speed up ML inference and training in the ai-poc-container app, but several pieces must be in place.

---

## 1. Does g4dn.xlarge help?

- **Yes.** g4dn.xlarge has one NVIDIA T4 GPU (16 GiB VRAM). Switching from t3.xlarge to g4dn.xlarge gives the node a GPU and more GPU-oriented CPU/memory.
- **Only if you use it.** The app must (a) run on a GPU node, (b) request the GPU in Kubernetes, and (c) use a **GPU-capable image** (CUDA + GPU-enabled PyTorch/TensorFlow). The current ai-poc-container image is **CPU-only** (see Dockerfile: `torch` from CPU wheel).

---

## 2. How to switch to g4dn.xlarge: two options

You **cannot** change an existing EC2 instance from t3.xlarge to g4dn.xlarge in place (different instance families). So you have two approaches.

### Method A: Teardown and rebuild (single node becomes GPU)

Replace the current cluster with one whose **master** is g4dn.xlarge.

1. **Back up** anything you need from the cluster (e.g. kubeconfig, ArgoCD app definitions).
2. **Destroy** the current infrastructure:
   ```bash
   terraform destroy
   ```
3. Set the **master** instance type to GPU (e.g. in `terraform.tfvars`):
   ```hcl
   instance_type = "g4dn.xlarge"
   worker_count  = 0
   ```
4. **Apply** to create a new master node:
   ```bash
   terraform apply
   ```
5. **Reconnect** (e.g. run `connect-k8s.sh` or update kubeconfig from Terraform outputs).
6. **Reinstall ArgoCD** and re-apply the ai-poc-container Application (see main README).
7. On the new node, install **NVIDIA driver + nvidia-container-toolkit** and the **NVIDIA device plugin** (sections 4 and 5 below).

**Pros:** Single node, simpler. **Cons:** Downtime; you must reinstall K8s, ArgoCD, and apps.

---

### Method B: Add a GPU worker (no teardown)

Keep the current **t3.xlarge master** and add a **g4dn.xlarge worker**. No destruction of the existing node.

1. **Generate a fresh join command** on the master (kubeadm tokens expire). SSH to the master and run:
   ```bash
   kubeadm token create --print-join-command > /tmp/join-command.sh
   chmod +x /tmp/join-command.sh
   ```
   (The master’s HTTP server serves this so the new worker can fetch it.)

2. In **terraform.tfvars** (or CLI):
   ```hcl
   instance_type         = "t3.xlarge"      # keep current master type
   worker_count          = 1
   worker_instance_type  = "g4dn.xlarge"    # GPU worker
   ```

3. **Apply** to create the new worker:
   ```bash
   terraform apply
   ```
   The new worker will boot, fetch the join command from the master, and join the cluster.

4. **Label the GPU node** (optional, for scheduling):
   ```bash
   kubectl label node <g4dn-worker-name> node.kubernetes.io/instance-type=g4dn.xlarge
   ```

5. On the **worker node only**, install **NVIDIA driver + nvidia-container-toolkit** (section 4). Then install the **NVIDIA device plugin** (section 5) so the worker advertises `nvidia.com/gpu`.

6. Deploy ai-poc-container with **values-gpu.yaml** and a **nodeSelector** so the pod runs on the GPU worker (see section 6).

**Pros:** No teardown; master and ArgoCD keep running. **Cons:** Two nodes; you must install driver/toolkit/plugin on the worker and schedule the app there.

---

## 3. What you need end-to-end

| Step | What |
|------|------|
| **A. Instance** | Terraform: `instance_type = "g4dn.xlarge"` so the node has a T4. |
| **B. Node setup** | NVIDIA driver + nvidia-container-toolkit on the VM (or use a GPU AMI that has them). |
| **C. Kubernetes** | [NVIDIA device plugin](https://github.com/NVIDIA/k8s-device-plugin) so the node advertises `nvidia.com/gpu`. |
| **D. Pod** | Deployment requests `nvidia.com/gpu: 1` (and optionally `nodeSelector` for GPU nodes). |
| **E. Image** | Container built with CUDA base and GPU-enabled PyTorch (separate Dockerfile or build target). |

---

## 4. Terraform variables (reference)

- **Method A (teardown and rebuild):** `instance_type = "g4dn.xlarge"`, `worker_count = 0`.
- **Method B (add GPU worker):** `instance_type = "t3.xlarge"`, `worker_count = 1`, `worker_instance_type = "g4dn.xlarge"`.

Then `terraform plan` and `terraform apply` as in section 2.

---

## 5. Node: NVIDIA driver and container toolkit

The EC2 node must have:

1. **NVIDIA driver** (for the T4).
2. **nvidia-container-toolkit** (so containerd/CRI can run GPU containers).

Options:

- **Use an AWS GPU AMI** that already includes the driver (e.g. “NVIDIA”-qualified AMIs in the AMI picker), and in user_data install only the nvidia-container-toolkit and restart containerd; or  
- **Use your current Ubuntu AMI** and in `scripts/install-k8s.sh` (or a separate script) add steps to install the NVIDIA driver and nvidia-container-toolkit after K8s/containerd are in place.  
  - Example (driver on Ubuntu): [NVIDIA Cloud Repository](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/install-guide.html).  
  - Then configure containerd to use the NVIDIA runtime and restart containerd/kubelet.

After this, `nvidia-smi` on the node should show the T4.

---

## 6. Kubernetes: NVIDIA device plugin

So that Kubernetes can schedule pods that request a GPU:

```bash
kubectl create -f https://raw.githubusercontent.com/NVIDIA/k8s-device-plugin/v0.14.1/nvidia-device-plugin.yml
```

(Or use the latest manifest from [NVIDIA/k8s-device-plugin](https://github.com/NVIDIA/k8s-device-plugin).)

Then:

```bash
kubectl get nodes -o jsonpath='{.items[0].status.allocatable}' | jq .
```

You should see `nvidia.com/gpu: "1"` (or similar).

---

## 7. Helm: request GPU in the deployment

The chart can request one GPU when you deploy with GPU values. Use a values override (e.g. `values-gpu.yaml`) or set these in ArgoCD.

**Option A – values override file** (e.g. `helm/ai-poc-container/values-gpu.yaml`):

```yaml
# Use with: helm upgrade --install ... -f values.yaml -f values-gpu.yaml
# Requires: GPU node + NVIDIA device plugin + GPU-capable image

resources:
  limits:
    nvidia.com/gpu: 1
  # keep existing cpu/memory limits as needed
```

**Option B – ArgoCD**  
In the Application spec, add an extra value file or inline values so the deployment has `resources.limits["nvidia.com/gpu"]: 1`.

If you have a dedicated GPU node, you can add a **nodeSelector** so the pod lands on it:

```yaml
nodeSelector:
  node.kubernetes.io/instance-type: g4dn.xlarge
```

(Or a label you set on the GPU node.)

---

## 8. GPU-capable container image

The current **Dockerfile** builds a CPU-only image (`torch` from CPU wheel). To use the GPU you need a **separate build** (or a multi-stage target) that:

1. Uses a **CUDA base image** (e.g. `nvidia/cuda:12.1-runtime-ubuntu22.04` or a PyTorch CUDA image).
2. Installs **PyTorch with CUDA**:  
   `pip install torch --index-url https://download.pytorch.org/whl/cu121`  
   (or the CUDA version that matches the base image and driver).
3. Keeps the rest of the app the same.

Example (conceptual only; adjust to your Dockerfile layout):

```dockerfile
FROM nvidia/cuda:12.1-runtime-ubuntu22.04
# ... install Python, then:
RUN pip install torch --index-url https://download.pytorch.org/whl/cu121
# ... rest of app
```

Build, tag (e.g. `.../ai-poc-container:gpu`), push, and set the Helm `image.tag` (or `image.repository`) to that image. The app code can detect GPU with `torch.cuda.is_available()` and use `.cuda()` or device='cuda' when true.

---

## 9. Summary

| Change | Purpose |
|--------|--------|
| `instance_type = "g4dn.xlarge"` | Node has NVIDIA T4 GPU. |
| NVIDIA driver + nvidia-container-toolkit on node | GPU works in containers. |
| NVIDIA device plugin in cluster | `nvidia.com/gpu` is allocatable. |
| Helm: `nvidia.com/gpu: 1` (+ optional nodeSelector) | Pod gets a GPU. |
| GPU image (CUDA + GPU PyTorch) | App can actually use the GPU. |

Without the **GPU image**, switching to g4dn.xlarge still gives the node more CPU/memory and a GPU for future use, but the current ai-poc-container app will not use the GPU until the image and code (e.g. `torch.cuda`) are updated.
