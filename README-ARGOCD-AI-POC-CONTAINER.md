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

**URL:** `http://<NODE_IP>:30199`

Get a node IP:

```bash
kubectl get nodes -o wide
```

Use **INTERNAL-IP** from the same network (e.g. VPN) or **EXTERNAL-IP** if nodes are public. Example: `http://3.98.xx.xx:30199`.

**Local port-forward (e.g. when nodes are not directly reachable):**

```bash
kubectl port-forward -n namespace-dev svc/ai-poc-container 30199:80
```

Then open: **http://localhost:30199**

---

## 8. Files involved

| File | Purpose |
|------|--------|
| `scripts/argocd-application-ai-poc-container.yaml` | ArgoCD Application (repo, path, branch, destination namespace) |
| `scripts/argocd-setup-repo-credentials.sh` | Create repo secret for private GitHub (set `ARGOCD_NAMESPACE` to match ArgoCD) |
| `helm/ai-poc-container/` | Helm chart (Chart.yaml, values.yaml, templates/) |

---

## 9. Quick checklist

- [ ] Repo **edge-ai-dev-architecture** is public, or repo secret exists in ArgoCD’s namespace
- [ ] Application is in the **same namespace** as ArgoCD (e.g. default)
- [ ] `targetRevision` matches your branch (e.g. `feature/g4dn-xlarge-instance`)
- [ ] After apply or credential change: **Hard Refresh** the app in the ArgoCD UI
- [ ] Access at `http://<node-ip>:30199` or via port-forward to `localhost:30199`
