# Executive Summary — PoC ML (SOC AI) on NRCan Cloud

**Purpose:** Summarize the cost and platform options for the **PoC ML project** (Proof of Concept — Security Operations Center with AI) on **NRCan Cloud** and provide a clear recommendation.

---

## Summary of supporting documents

| Document | Content |
|----------|---------|
| **[README-ESTIMATE.md](README-ESTIMATE.md)** | Self-managed Kubernetes on EC2: instance options (CPU + NVIDIA GPU), Canada Central pricing (hourly/yearly), and PoC/scale-up cost scenarios for NRCan Cloud. |
| **[README-EKS-ESTIMATE.md](README-EKS-ESTIMATE.md)** | AWS EKS (managed Kubernetes): EKS cluster fee (~$73/mo) + node costs, same scenarios, and a direct **comparison** with self-managed EC2. |
| **[INSTANCE-PRICING-CA-CENTRAL.md](INSTANCE-PRICING-CA-CENTRAL.md)** | Reference pricing for Canada Central (ca-central-1): m5, g4dn (NVIDIA T4), g5 (NVIDIA A10G) with hourly and yearly estimates. |

All figures use **Canada Central (ca-central-1)** and **on-demand** pricing; EBS, data transfer, and other services are not included.

---

## Context

- **Infrastructure:** NRCan Cloud (AWS Canada Central).
- **Project:** PoC SOC AI — Security Operations Center with AI (e.g. threat detection, anomaly detection, ML inference).
- **Platform choices:** (1) **Self-managed Kubernetes on EC2** (Terraform in this repo), or (2) **AWS EKS** (managed control plane) + EC2 node groups.
- **GPU:** NVIDIA T4 (g4dn) or A10G (g5) for ML inference when needed.

---

## Cost at a glance (Canada Central, ~USD/month)

| Scenario | Self-managed EC2 | EKS |
|----------|------------------|-----|
| **PoC minimal** (single node, no GPU) | **~$30** | ~$103 |
| **PoC with GPU (T4)** (1 master + 1 GPU worker) | **~$430** | ~$496 |
| **PoC with GPU (A10G)** | **~$570** | ~$1,066 |
| **Scale-up CPU** (1 master + 2 workers) | ~$460 | **~$380** |
| **Scale-up GPU (T4)** | ~$850 | ~$919 |
| **Scale-up GPU (A10G)** | ~$1,430 | ~$2,059 |

**Takeaway:** Self-managed is cheaper for **small PoC** (minimal or 1 master + 1 GPU). EKS can be cheaper for **multi-node CPU** (no dedicated master EC2). EKS adds ~$73/mo fixed; GPU node costs are the same for both.

---

## Recommendation for the PoC ML project

### Recommended: **Self-managed Kubernetes on EC2** for the PoC phase

| Criterion | Rationale |
|-----------|-----------|
| **Cost** | PoC minimal (~$30/mo) and PoC with one GPU (~$430–570/mo) are **lowest** with self-managed EC2. EKS would add ~$73/mo with no extra capability for a single-cluster PoC. |
| **Scope** | PoC is one cluster, limited nodes. A single master (e.g. t3.medium or m5.xlarge) plus 0–2 workers is easy to operate and already modeled in this repo. |
| **Control** | Full control over control plane and node sizing; no dependency on EKS feature set or quotas. |
| **Path to production** | If the PoC succeeds and you standardize on managed Kubernetes, you can **migrate to EKS** later and reuse the same instance types (m5, g4dn, g5) for node groups. |

### Suggested PoC sizing

- **Phase 1 — Validate platform:** 1× **t3.medium** (single node, K8s + light workloads). **~$30/mo** (~$350/yr).
- **Phase 2 — Add ML inference:** 1× **m5.xlarge** (control plane) + 1× **g4dn.xlarge** (NVIDIA T4 for SOC AI inference). **~$430/mo** (~$5,070/yr).  
  Use **g5.xlarge** (A10G) only if you need higher GPU throughput; **~$570/mo** (~$6,750/yr).

### When to consider EKS instead

- You want **AWS to operate the control plane** (upgrades, availability) and accept **~$73/mo**.
- You plan **multiple node pools** or **larger scale** (e.g. 2+ CPU workers with no dedicated master); EKS can be cost-competitive or cheaper (e.g. scale-up CPU: ~$380 vs ~$460/mo).
- Organizational standard is **managed Kubernetes only**.

---

## Next steps

1. **Confirm** PoC scope (minimal vs GPU) and budget with stakeholders.
2. **Set** `aws_region = "ca-central-1"` and chosen `instance_type` / `worker_count` in Terraform (see [README-ESTIMATE.md](README-ESTIMATE.md) “How to apply”).
3. **Deploy** via existing [README.md](README.md) and Terraform; run PoC SOC AI workloads.
4. **Revisit** EKS vs self-managed for production once PoC results and scaling needs are clear.

---

*Summary of README-ESTIMATE, README-EKS-ESTIMATE, and INSTANCE-PRICING-CA-CENTRAL. Design & architecture by Dang Hoang, AI Engineer.*
