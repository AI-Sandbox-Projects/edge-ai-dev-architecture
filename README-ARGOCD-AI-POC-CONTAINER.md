# ArgoCD: ai-poc-container Deployment

Summary of steps to deploy **ai-poc-container** (SOC ML Hub – Streamlit) via ArgoCD and how to access it.

---

## 1. Repo and path

- **Repo:** `https://github.com/ai-engineering-lab/edge-ai-dev-architecture.git`
- **Path:** `helm/ai-poc-container` (Helm chart lives in the **main repo**, not in the `ai-poc-container` submodule)
- **Branch:** `feature/g4dn-xlarge-instance` (configurable via `targetRevision` in the Application)

The chart was placed under `helm/ai-poc-container` in the main repo so that:
- GitHub URLs work (e.g. `.../tree/feature/g4dn-xlarge-instance/helm/ai-poc-container`)
- ArgoCD does not need to clone the submodule

---

## 2. Prerequisites

- Kubernetes cluster with ArgoCD installed
- `kubectl` configured (e.g. `KUBECONFIG=~/.kube/config-aws-k8s`)

---

## 3. Deploy the Application

Use the same namespace as your ArgoCD installation. If ArgoCD runs in **default** (as in this setup), the Application is applied to **default**:

```bash
export KUBECONFIG=~/.kube/config-aws-k8s   # or your kubeconfig
kubectl apply -f scripts/argocd-application-ai-poc-container.yaml
```

- Application is created in the **default** namespace (must match where ArgoCD is installed).
- ArgoCD deploys the Helm chart into **namespace-dev** (Deployment + Service).

---

## 4. Repository access (public vs private)

### Public repo (recommended for simplicity)

- Make **edge-ai-dev-architecture** public (GitHub → Settings → Danger Zone → Change visibility).
- No credentials needed; ArgoCD can clone without a secret.
- In the ArgoCD UI, open the app and use **Hard Refresh** if it was previously failing.

### Private repo

Create a repository secret in the **same namespace as ArgoCD** (e.g. **default**):

```bash
export KUBECONFIG=~/.kube/config-aws-k8s
export GITHUB_USER=your-github-username    # account that owns the PAT, not the org name
export GITHUB_PAT=your-personal-access-token
ARGOCD_NAMESPACE=default ./scripts/argocd-setup-repo-credentials.sh
```

- Use your **GitHub username** (PAT owner), not the org name.
- PAT needs **repo** (classic) or **Contents read** + **Metadata read** (fine-grained); for org repos, authorize the token for the org.
- Then in the ArgoCD UI: **Hard Refresh** on the ai-poc-container app.

---

## 5. ArgoCD namespace must match

ArgoCD only lists Applications in **its own** namespace. If the UI shows no apps:

- Check where ArgoCD is installed: `kubectl get pods -A | grep argocd`
- Ensure the Application is in that namespace. In this repo the manifest uses `namespace: default`; if your ArgoCD is in `argocd`, change the Application’s `metadata.namespace` to `argocd` and apply again.

---

## 6. Delete and recreate the Application (if needed)

To clear cached errors or start fresh, without deleting the workload:

```bash
# Remove finalizer so delete does not remove the deployment/service
kubectl patch application ai-poc-container -n default -p '{"metadata":{"finalizers":null}}' --type=merge

# Delete the Application
kubectl delete application ai-poc-container -n default

# Recreate
kubectl apply -f scripts/argocd-application-ai-poc-container.yaml
```

Use the same namespace as in step 5 (e.g. `default` or `argocd`).

---

## 7. Access the app

The chart exposes the service as **NodePort 30199**.

### Quick access (one command)

With your **SSH tunnel running** in another terminal (`./connect-k8s.sh`):

```bash
./scripts/access-ai-poc-container.sh
```

Then open **http://localhost:30199**. (Ctrl+C stops the port-forward.)

**Options:**

| Command | Effect |
|--------|--------|
| `./scripts/access-ai-poc-container.sh` | Port-forward in foreground; open the URL in your browser |
| `./scripts/access-ai-poc-container.sh --url` | Print the NodePort URL only (e.g. `http://<node-ip>:30199`) |
| `./scripts/access-ai-poc-container.sh --open` | Port-forward in background and open browser (macOS/Linux) |

### Manual access

**NodePort URL:** `http://<NODE_IP>:30199`

Get a node IP: `kubectl get nodes -o wide` — use **EXTERNAL-IP** if nodes are public, or **INTERNAL-IP** from the same network.

**Port-forward (when nodes are not directly reachable):**

```bash
kubectl port-forward -n namespace-dev svc/ai-poc-container 30199:80
```

Then open: **http://localhost:30199**

---

## 7b. Build with GitHub Actions (optional)

The repo has a workflow that builds and pushes the CPU and/or GPU image to **GitHub Container Registry (ghcr.io)**. No Docker Hub (or other) secrets are required; the workflow uses the built-in `GITHUB_TOKEN` to push.

**Triggers:**

- **Push:** Pushes to `main` or `feature/g4dn-xlarge-instance` that touch `ai-poc-container/**` or `helm/ai-poc-container/**` build **both** CPU and GPU images.
- **Manual:** **Actions** → **Build and push ai-poc-container** → **Run workflow** → choose **cpu**, **gpu**, or **both**.

**Image location:** Images are stored at  
`ghcr.io/<owner>/ai-poc-container:<tag>`  
(e.g. `ghcr.io/ai-engineering-lab/ai-poc-container:gpu-abc123def456`).  
If the repo is under an org, make the package **public** (repo → **Packages** → the package → **Package settings** → **Change visibility**) so the cluster can pull without extra auth, or configure imagePullSecrets for private.

**After the run:** In the workflow summary you’ll see the tag and image. Then:

The workflow can **update Helm values automatically** (default for push; for manual run you can uncheck "Commit updated image tag to Helm values"). The **update-helm** job commits updated `image.repository` (GHCR) and `image.tag` to the values files and pushes, so ArgoCD syncs on the next refresh. If you disabled auto-update, set **image.repository** to `ghcr.io/<owner>/ai-poc-container` and **image.tag** to the printed tag, then commit and push.

**Next steps to fully automate:**

1. **Run the workflow once:** Actions → Build and push ai-poc-container → Run workflow → choose **both** (or cpu/gpu). Wait for green; images are pushed to GHCR and Helm values are updated and pushed.
2. **Make the package public** (if the cluster has no GHCR auth): GitHub → **Packages** → **ai-poc-container** → Package settings → **Change visibility** → Public.
3. **ArgoCD:** Refresh/sync the ai-poc-container app so it uses the new image.
4. For **private** GHCR images, add an imagePullSecret to the cluster and to the Helm chart.

---

## 8. Files involved

| File | Purpose |
|------|--------|
| `scripts/argocd-application-ai-poc-container.yaml` | ArgoCD Application (repo, path, branch, destination namespace) |
| `scripts/argocd-setup-repo-credentials.sh` | Create repo secret for private GitHub (set `ARGOCD_NAMESPACE` to match ArgoCD) |
| `helm/ai-poc-container/` | Helm chart (Chart.yaml, values.yaml, values-gpu.yaml, templates/) |
| `README-GPU-G4DN.md` | Enabling GPU with g4dn.xlarge (Terraform, driver, device plugin, image) |

---

## 8b. Using the GPU (CUDA) image so the app shows "Device: cuda"

The default image is built with **PyTorch CPU-only**, so the app shows `Device: cpu` and `PyTorch 2.x.x+cpu` even when the pod runs on the GPU node. To use the T4 GPU:

1. **Build and push a CUDA image** (on your laptop or CI):
   ```bash
   BUILD_GPU=1 ./scripts/build-and-push-ai-poc-container.sh
   ```
   This builds with PyTorch CUDA 12.1 and pushes tag **`gpu-<IMAGE_ID>`** (e.g. `gpu-62101250cb53`). CPU builds use **`cpu-<IMAGE_ID>`**.

2. **Set the new tag in Helm** — in `helm/ai-poc-container/values-gpu.yaml` set `image.tag` to the GPU tag (e.g. `gpu-62101250cb53`), commit and push. ArgoCD will sync and roll the deployment.

3. After the new pod is running on the GPU worker, the app UI should show **Device: cuda**, **PyTorch 2.x.x+cu121**, and GPU name/memory.

---

## 9. Improving app speed

**Cluster / Helm (already applied in this repo):**

- **More CPU and memory:** Chart uses 1 CPU and 2Gi memory (limits), 500m / 1Gi requests, so the pod is less likely to be throttled.
- **Faster readiness:** Probe `initialDelaySeconds` reduced (readiness 30s, liveness 45s) so the app is marked Ready sooner.
- **Streamlit env:** `STREAMLIT_BROWSER_GATHER_USAGE_STATS=false` and `STREAMLIT_SERVER_HEADLESS=true` to reduce overhead.

**To give even more resources**, override in values or a custom values file:

```yaml
resources:
  limits:
    cpu: "2"
    memory: 4Gi
  requests:
    cpu: "1"
    memory: 2Gi
```

**App-level (Streamlit code):**

- Use **`@st.cache_data`** (or `@st.cache_resource` for heavy objects) for expensive loads (dataframes, model load, API calls) so reruns don’t recompute.
- Avoid rerunning the whole script: use **`st.session_state`** for user choices and only recompute when inputs change.
- Lazy-load heavy pages or use **`st.fragment`** (Streamlit 1.33+) to limit what reruns when interacting.
- For ML: load models once in `@st.cache_resource` and reuse; keep datasets small or sample for the UI.

After changing `helm/ai-poc-container/values.yaml`, commit and push; ArgoCD will sync and roll the deployment. If you override values via ArgoCD (e.g. values override in the Application), update there and refresh.

**PyTorch `torch.classes` error:** If you see `Tried to instantiate class '__path__._path', but it does not exist! Ensure that it is registered via torch::class_`, it is usually triggered by Streamlit’s file watcher inspecting PyTorch internals. The chart sets `STREAMLIT_SERVER_ENABLE_FILE_WATCHER=false` to avoid this; ensure that env is applied and restart the pod if the error persists.

---

## 10. Quick checklist

- [ ] Repo **edge-ai-dev-architecture** is public, or repo secret exists in ArgoCD’s namespace
- [ ] Application is in the **same namespace** as ArgoCD (e.g. default)
- [ ] `targetRevision` matches your branch (e.g. `feature/g4dn-xlarge-instance`)
- [ ] After apply or credential change: **Hard Refresh** the app in the ArgoCD UI
- [ ] Access at `http://<node-ip>:30199` or via port-forward to `localhost:30199`
