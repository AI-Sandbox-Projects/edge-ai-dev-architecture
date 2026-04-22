# ArgoCD on This Cluster

ArgoCD is a GitOps continuous delivery tool for Kubernetes. This doc describes how to install and access it on the cluster provisioned by this project.

---

## Prerequisites

- Cluster is up (Terraform applied, K8s ready).
- Local access: `KUBECONFIG` set (e.g. `~/.kube/config-aws-k8s`) and **SSH tunnel running** (`./connect-k8s.sh` in another terminal).

---

## Install

From the project root:

```bash
cd /Users/dang.hoang/AI-Projects/edge-ai-dev-architecture
export KUBECONFIG=~/.kube/config-aws-k8s
./scripts/install-argocd.sh
```

This will:

1. Apply the [official ArgoCD install manifest](https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml) in namespace `argocd`.
2. Wait for ArgoCD deployments to be available.
3. Patch `argocd-server` to **NodePort 30080** so you can reach the UI via the master node IP.
4. Print the **initial admin password** (username: `admin`).

**Install without NodePort** (use port-forward only):

```bash
./scripts/install-argocd.sh --no-nodeport
```

Then access UI with:

```bash
kubectl port-forward svc/argocd-server -n argocd 8443:443
# Open https://localhost:8443
```

**Custom NodePort** (e.g. 30880):

```bash
ARGOCD_SERVER_NODEPORT=30880 ./scripts/install-argocd.sh
```

---

## Access the UI

**With NodePort (default):**

1. Get master IP: `terraform output -raw master_node_public_ip`
2. Open in browser: **https://\<MASTER_IP\>:30080**
3. Accept the self-signed certificate warning.
4. Login: username **admin**, password from the install script output.

**Get admin password again:**

```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
echo
```

---

## Next Steps

- **Change admin password:** Install [ArgoCD CLI](https://argo-cd.readthedocs.io/en/stable/cli_installation/) and run `argocd account update-password`.
- **Add a Git repo:** In the UI, add your repo (e.g. this repo) and create an Application to sync Helm/Kustomize from Git.
- **Same cluster:** ArgoCD is installed on the same cluster it manages; you can point Applications at the in-cluster API server or other clusters.

---

## Troubleshooting

**`kubectl port-forward` → "timed out waiting for the condition"**  
Port-forward waits for the service to have at least one ready endpoint. Often:

1. **SSH tunnel not running** – In a separate terminal run `./connect-k8s.sh` and leave it open. In the terminal where you run `kubectl`, set `export KUBECONFIG=~/.kube/config-aws-k8s`.
2. **No endpoints** – The `argocd-server` service has no backend pods. Check pods:  
   `kubectl get pods -n argocd -l app.kubernetes.io/name=argocd-server`  
   If pods are missing or not Running, wait for them or re-run `./scripts/install-argocd.sh`.
3. **Service missing** – If the service was never created:  
   `kubectl apply -f scripts/argocd-server-service.yaml`

**Quick diagnostic:**  
`export KUBECONFIG=~/.kube/config-aws-k8s && ./scripts/argocd-check.sh`  
This prints the argocd-server Service, Endpoints, and Pods. Port-forward and NodePort only work when there is at least one ready endpoint.

**NodePort (e.g. 30080) – "Couldn't connect to server"**  
- Security group allows 30000–32767; 30080 is in range.  
- Ensure the service exists and has endpoints (run `./scripts/argocd-check.sh`).  
- If the service was just applied, wait a few seconds for endpoints to appear.

**Endpoints \<none\> / no ArgoCD pods**  
If the argocd-server Service has no endpoints and there are no (or few) pods in `argocd`, the install may be incomplete or workloads failed to start.

1. Run `./scripts/argocd-check.sh` again; it now shows Deployments, StatefulSets, and recent events.
2. If **Deployments/StatefulSets are missing**, re-apply the install:  
   `kubectl apply -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml --server-side --force-conflicts`
3. If they exist but **pods are Pending or failing**, check:  
   `kubectl describe deployment argocd-server -n argocd`  
   `kubectl get events -n argocd --sort-by='.lastTimestamp'`  
   Common causes: image pull errors (registry access), resource limits, or node not ready.

**"CustomResourceDefinition ... metadata.annotations: Too long"**  
The install script uses `kubectl apply --server-side` to avoid Kubernetes’ 256KB annotation limit on large CRDs. If you ran an older version of the script and hit this error:

1. Remove the partial install: `kubectl delete namespace argocd --ignore-not-found --wait`
2. Re-run: `./scripts/install-argocd.sh`

## Uninstall

From the project root (with `KUBECONFIG` set and tunnel running):

```bash
./scripts/uninstall-argocd.sh
```

This deletes the `argocd` namespace and all resources in it. To also remove ArgoCD CRDs (Application, ApplicationSet, AppProject, etc.):

```bash
./scripts/uninstall-argocd.sh --crds
```

Manual alternative:

```bash
kubectl delete namespace argocd --ignore-not-found --wait
```

---

*Design & architecture by Dang Hoang, AI Engineer*
