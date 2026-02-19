# Demo app – Kubernetes manifests for ArgoCD

These manifests deploy the [Demo](https://github.com/ai-engineering-lab/Demo) app (nginx on port 8080).

## Use from this repo (works immediately)

ArgoCD can use this folder from the **edge-ai-dev-architecture** repo:

```bash
# Apply Application that points to this repo path demo-deploy
./scripts/argocd-add-demo.sh --from-this-repo
```

Ensure `demo-deploy/` is pushed to the branch ArgoCD uses (e.g. `main`).

## Use from the Demo repo (GitOps from Demo repo)

1. Clone the Demo repo and add a `deploy/` folder:
   ```bash
   git clone https://github.com/ai-engineering-lab/Demo.git && cd Demo
   mkdir deploy
   ```
2. Copy these files into `deploy/`: `namespace.yaml`, `deployment.yaml`, `service.yaml`.
3. Commit and push to `main`.
4. Add the Application that points to the Demo repo:
   ```bash
   ./scripts/argocd-add-demo.sh
   ```

## Image

- **Image:** `aiengineeringlab/demo:latest`
- Build from the [Demo](https://github.com/ai-engineering-lab/Demo) Dockerfile and push to Docker Hub when ready. Until then, the Deployment may show `ImagePullBackOff` until the image exists.

## Access

- **NodePort:** 30089 → `http://<master-ip>:30089`
