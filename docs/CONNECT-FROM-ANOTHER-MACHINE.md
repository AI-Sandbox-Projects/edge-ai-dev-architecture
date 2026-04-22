# Connect to the Edge AI K8s Platform from Another Developer Machine

This guide is for developers on a **different machine** who need to use `kubectl` or Helm against the shared Kubernetes cluster on AWS.

---

## Prerequisites

| Requirement | How to get it |
|-------------|----------------|
| **kubectl** | Install: [Install and Set Up kubectl](https://kubernetes.io/docs/tasks/tools/install-kubectl/) |
| **SSH key** | Obtain the cluster's SSH private key from your team lead or infra owner. Save it (e.g. `~/.ssh/k8s-cluster-key`). **Do not commit it to git.** |
| **Master node IP** | From the repo: `terraform output -raw master_node_public_ip` (run in the project root). Or ask your team for the current **master node public IP**. |
| **(Optional) Helm** | [Installing Helm](https://helm.sh/docs/intro/install/) — only if you will deploy/upgrade Helm charts. |

**If your team gave you a dedicated developer SSH key** (private key file + master IP), start with **[DEVELOPER-KEY-HANDOFF.md](DEVELOPER-KEY-HANDOFF.md)** for where to save it and how to use it with this guide.

---

## Overview

The cluster API is not exposed on the public internet. Access is through:

1. **SSH tunnel** from your machine to the master node (port 6443).
2. **Kubeconfig** that points `kubectl` at `https://127.0.0.1:6443` while the tunnel is running.

You need **two terminals** (or one terminal with the tunnel in the background):

- **Terminal 1:** SSH tunnel — leave it open while you use the cluster.
- **Terminal 2:** Your normal work — set `KUBECONFIG` and run `kubectl` / Helm.

---

## Option A: Use the project scripts (if you have the repo)

### 1. Clone the repo and get the master IP

```bash
git clone <repository-url>
cd edge-ai-dev-architecture
```

Get the master IP (if you have Terraform state):

```bash
MASTER_IP=$(terraform output -raw master_node_public_ip 2>/dev/null || echo "")
# If empty, use the IP your team provided.
```

### 2. Put the SSH key in place

Save the private key you received from your team, for example:

```bash
# Example: key saved at ~/.ssh/k8s-cluster-key
chmod 600 ~/.ssh/k8s-cluster-key
```

The script `connect-k8s.sh` expects:

- **Key path:** `$HOME/.ssh/k8s-cluster-key`
- **Master IP:** From `terraform output -raw master_node_public_ip`, or fallback inside the script (e.g. `3.97.91.48` — confirm with your team).

If your key or IP differ, either copy/link the key to `~/.ssh/k8s-cluster-key` or edit the first lines of `connect-k8s.sh`:

```bash
MASTER_IP="<actual-master-ip>"
SSH_KEY="$HOME/.ssh/<your-key-file>"
```

### 3. Start the connection (tunnel + kubeconfig)

**Terminal 1 — leave this running:**

```bash
cd edge-ai-dev-architecture
./connect-k8s.sh
```

The script will:

- Create `~/.kube/config-aws-k8s` by copying from the master (if it doesn’t exist).
- Point that kubeconfig at `https://127.0.0.1:6443` and use insecure skip for TLS over the tunnel.
- Start SSH port forwarding: `localhost:6443` → master `6443`.
- Print instructions; the terminal will stay open until you press Ctrl+C.

**Terminal 2 — your working terminal:**

```bash
export KUBECONFIG=~/.kube/config-aws-k8s
kubectl get nodes
kubectl get pods -n namespace-dev
```

If those succeed, you’re connected.

---

## Option B: Manual setup (no project repo or scripts)

Use this when you only have: **master IP**, **SSH private key**, and **kubectl** installed.

### 1. Set variables

```bash
# Replace with the values from your team
MASTER_IP="<master-public-ip>"          # e.g. 3.97.91.48
SSH_KEY="$HOME/.ssh/k8s-cluster-key"    # or path to the key you were given
KUBECONFIG_PATH="$HOME/.kube/config-aws-k8s"
```

### 2. Copy kubeconfig from the master

```bash
mkdir -p ~/.kube
scp -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@$MASTER_IP:~/.kube/config "$KUBECONFIG_PATH"
```

### 3. Point kubeconfig at localhost (for the tunnel)

**macOS:**

```bash
sed -i '' 's|server: https://.*:6443|server: https://127.0.0.1:6443|g' "$KUBECONFIG_PATH"
sed -i '' 's/certificate-authority-data:.*/insecure-skip-tls-verify: true/' "$KUBECONFIG_PATH"
```

**Linux:**

```bash
sed -i 's|server: https://.*:6443|server: https://127.0.0.1:6443|g' "$KUBECONFIG_PATH"
sed -i 's/certificate-authority-data:.*/insecure-skip-tls-verify: true/' "$KUBECONFIG_PATH"
```

(Or edit `$KUBECONFIG_PATH` by hand: set `server` to `https://127.0.0.1:6443` and add `insecure-skip-tls-verify: true` under the cluster.)

### 4. Start the SSH tunnel

**Terminal 1 — leave this running:**

```bash
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no -L 6443:localhost:6443 -N ubuntu@$MASTER_IP
```

### 5. Use kubectl in another terminal

**Terminal 2:**

```bash
export KUBECONFIG=~/.kube/config-aws-k8s
kubectl get nodes
kubectl get pods -n namespace-dev
```

---

## Verify connection

Run:

```bash
export KUBECONFIG=~/.kube/config-aws-k8s
kubectl get nodes
kubectl get pods -A
```

You should see the control-plane node and pods in `kube-system`, `kube-flannel`, and `namespace-dev` (edge-AI app).

---

## Make it persistent (optional)

To avoid typing `export KUBECONFIG` every time, add to `~/.zshrc` or `~/.bash_profile`:

```bash
# Edge AI K8s cluster (use when tunnel is running)
export KUBECONFIG=$HOME/.kube/config-aws-k8s
```

Then either run `source ~/.zshrc` (or `source ~/.bash_profile`) or open a new terminal. **You still need the SSH tunnel running** in another terminal (or in the background) whenever you use this cluster.

---

## Quick reference

| Item | Value / Command |
|------|------------------|
| Kubeconfig file | `~/.kube/config-aws-k8s` |
| API via tunnel | `https://127.0.0.1:6443` |
| SSH user | `ubuntu` |
| App namespace | `namespace-dev` |
| Edge-AI NodePort | `http://<MASTER_IP>:30088` (in browser; no tunnel needed for HTTP) |

**Start tunnel (manual):**

```bash
ssh -i ~/.ssh/k8s-cluster-key -o StrictHostKeyChecking=no -L 6443:localhost:6443 -N ubuntu@<MASTER_IP>
```

**Use cluster:**

```bash
export KUBECONFIG=~/.kube/config-aws-k8s
kubectl get nodes
kubectl get pods -n namespace-dev
```

---

## Troubleshooting

| Symptom | Fix |
|--------|-----|
| `connection refused` to `127.0.0.1:6443` | Start the SSH tunnel and keep it running (Terminal 1 or background). |
| `Permission denied (publickey)` on SSH | Check key path and `chmod 600` on the key; confirm you’re using the key the team gave you. |
| `Connection timed out` to `MASTER_IP` | Check firewall/VPC/security group allows your IP on port 22; confirm master IP with the team. |
| Wrong or old master IP in scripts | Get current IP with `terraform output -raw master_node_public_ip` or from the team; update `connect-k8s.sh` or your `MASTER_IP` variable. |
| `kubectl` uses wrong cluster | Run `export KUBECONFIG=~/.kube/config-aws-k8s` (or unset `KUBECONFIG` to use default `~/.kube/config` for other clusters). |

---

## Security notes

- Do **not** commit the SSH private key or kubeconfig to version control.
- Prefer passing the key and master IP via a secure channel (e.g. team password manager or secrets store).
- The repo’s `.gitignore` should exclude `kubeconfig*` and key files; verify before sharing the repo.
