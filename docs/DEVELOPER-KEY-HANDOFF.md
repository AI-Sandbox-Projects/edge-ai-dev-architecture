# Developer SSH Key — Handoff Instructions

This doc is for **handing off** the developer SSH key to another developer so they can connect to the Edge AI K8s cluster. The key pair was created for developer access; the **public** key is already installed on the master node.

---

## For the person doing the handoff (team lead / infra)

### Where the private key is

- **Path:** `ssh_keys/edge-ai-developer` (in this repo; `ssh_keys/` is gitignored)
- **Public key (already on master):** `ssh_keys/edge-ai-developer.pub`

### How to share it securely

**Do not** commit the key, email it in plain text, or send it over public channels.

1. **Encrypted transfer (no extra install)**

   **Option A — OpenSSL** (usually preinstalled on macOS/Linux):
   - Encrypt:  
     `openssl enc -aes-256-cbc -salt -in ssh_keys/edge-ai-developer -out ssh_keys/edge-ai-developer.enc`  
     (you’ll be prompted for a passphrase)
   - Send `ssh_keys/edge-ai-developer.enc` and the passphrase through a different channel (e.g. 1Password, separate chat).
   - Developer decrypts:  
     `openssl enc -d -aes-256-cbc -in edge-ai-developer.enc -out ~/.ssh/edge-ai-developer-key && chmod 600 ~/.ssh/edge-ai-developer-key`

   **Option B — GPG** (install on macOS: `brew install gnupg`):
   - Encrypt:  
     `gpg -c ssh_keys/edge-ai-developer`  
   - Send `ssh_keys/edge-ai-developer.gpg` and the passphrase through a different channel.
   - Developer decrypts:  
     `gpg -d ssh_keys/edge-ai-developer.gpg > ~/.ssh/edge-ai-developer-key && chmod 600 ~/.ssh/edge-ai-developer-key`

2. **Secrets manager**
   - Put the **contents** of `ssh_keys/edge-ai-developer` into 1Password / HashiCorp Vault / AWS Secrets Manager as a secret.
   - Developer creates `~/.ssh/edge-ai-developer-key`, pastes the content, then runs:  
     `chmod 600 ~/.ssh/edge-ai-developer-key`

3. **In-person or trusted channel**
   - Copy to a USB drive or use a pre-shared secure channel, then have the developer save it as `~/.ssh/edge-ai-developer-key` and run `chmod 600 ~/.ssh/edge-ai-developer-key`.

### What to tell the developer

Send them:

- This file: **[CONNECT-FROM-ANOTHER-MACHINE.md](CONNECT-FROM-ANOTHER-MACHINE.md)** (link or attach).
- The **private key file** via one of the secure methods above.
- The **master node public IP** (e.g. from `terraform output -raw master_node_public_ip`, or your current value).
- This short note:

  > Use the private key you received. Save it as `~/.ssh/edge-ai-developer-key` and run `chmod 600 ~/.ssh/edge-ai-developer-key`.  
  > In CONNECT-FROM-ANOTHER-MACHINE.md, use `SSH_KEY="$HOME/.ssh/edge-ai-developer-key"` (or the path where you saved it) and the master IP we gave you.

---

## For the developer receiving the key

### 1. Save the private key

- Save the file you received as:  
  **`~/.ssh/edge-ai-developer-key`**
- Set permissions:
  ```bash
  chmod 600 ~/.ssh/edge-ai-developer-key
  ```

### 2. Get the master IP

- Ask your team for the **master node public IP**, or  
- If you have the repo and Terraform state:  
  `terraform output -raw master_node_public_ip`

### 3. Connect using your key

Follow **[CONNECT-FROM-ANOTHER-MACHINE.md](CONNECT-FROM-ANOTHER-MACHINE.md)** and use:

- **SSH key:** `~/.ssh/edge-ai-developer-key`
- **Master IP:** value from your team or Terraform

**If you use the project script** (`./connect-k8s.sh`):

- Either copy/link your key to the path the script expects:
  ```bash
  cp ~/.ssh/edge-ai-developer-key ~/.ssh/k8s-cluster-key
  chmod 600 ~/.ssh/k8s-cluster-key
  ```
- Or edit the first lines of `connect-k8s.sh` and set:
  ```bash
  SSH_KEY="$HOME/.ssh/edge-ai-developer-key"
  ```

**If you do it manually** (Option B in CONNECT-FROM-ANOTHER-MACHINE.md):

- Use your key path in the `scp` and `ssh` commands, e.g.:
  ```bash
  SSH_KEY="$HOME/.ssh/edge-ai-developer-key"
  MASTER_IP="<ip-from-team>"
  scp -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@$MASTER_IP:~/.kube/config ~/.kube/config-aws-k8s
  # ... then tunnel and KUBECONFIG as in the doc
  ```

### 4. Verify

```bash
ssh -i ~/.ssh/edge-ai-developer-key -o StrictHostKeyChecking=no ubuntu@<MASTER_IP> "echo OK"
```

If that works, continue with kubeconfig + tunnel steps in CONNECT-FROM-ANOTHER-MACHINE.md.

---

## Revoking this developer’s access

Remove their public key from the master:

```bash
# From a machine that can SSH to the master with the main key:
MASTER_IP=$(terraform output -raw master_node_public_ip 2>/dev/null || echo "<master-ip>")
ssh -i ~/.ssh/k8s-cluster-key ubuntu@$MASTER_IP \
  "sed -i '/edge-ai-k8s-developer-access/d' ~/.ssh/authorized_keys"
```

The comment in the key line is `edge-ai-k8s-developer-access`. After removal, this developer key can no longer log in.
