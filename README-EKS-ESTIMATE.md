# AWS EKS — Cost Estimate & Comparison with Self-Managed EC2

**Objective:** Cost estimates for running the **PoC SOC AI project** on **NRCan Cloud** using **AWS EKS** (managed Kubernetes), with a direct comparison to the self-managed EC2 Kubernetes option.

All figures assume **Canada Central (ca-central-1)** and on-demand pricing (no Reserved Instances or Savings Plans).

**→ [EXECUTIVE-SUMMARY.md](EXECUTIVE-SUMMARY.md)** — One-page summary and recommendation for the PoC ML project.

---

## Scope

| Item | Description |
|------|-------------|
| **Option A** | Self-managed Kubernetes on EC2 (see [README-ESTIMATE.md](README-ESTIMATE.md)) |
| **Option B** | **AWS EKS** (managed control plane) + EC2 node groups |
| **Project** | PoC SOC AI — Security Operations Center with AI (NRCan Cloud) |
| **Region** | Canada Central (ca-central-1) |

---

## EKS pricing model

| Component | How you pay |
|-----------|-------------|
| **EKS control plane** | **~$0.10/hr per cluster** (~$73/month, ~$876/year). Same in all regions (incl. ca-central-1). |
| **Worker nodes** | Same EC2 instance costs as self-managed (m5, g4dn, g5, etc.). You create **EKS node groups** from those instance types. |
| **Storage** | EBS for node root volumes (and any PVCs); same as self-managed. |

With EKS there is **no “master” EC2** — AWS runs the control plane. You only pay the cluster fee + your chosen worker nodes.

---

## EKS — Example estimates (Canada Central)

Worker node costs use the same [INSTANCE-PRICING-CA-CENTRAL.md](INSTANCE-PRICING-CA-CENTRAL.md) rates.  
**EKS cluster fee:** ~$73/month (~$876/year).

### Monthly (~730 hrs)

| Scenario | EKS cluster | Node group(s) | ~USD/month |
|----------|-------------|----------------|------------|
| **PoC SOC AI — minimal** | $73 | 1× t3.medium | **~$103** |
| **PoC SOC AI — GPU (T4)** | $73 | 1× g4dn.xlarge | **~$496** |
| **PoC SOC AI — GPU (A10G)** | $73 | 1× g5.xlarge | **~$1,066** |
| **Scale-up — CPU only** | $73 | 2× m5.xlarge | **~$380** |
| **Scale-up — GPU (T4)** | $73 | 2× g4dn.xlarge | **~$919** |
| **Scale-up — GPU (A10G)** | $73 | 2× g5.xlarge | **~$2,059** |

### Yearly (~8,760 hrs)

| Scenario | ~USD/year |
|----------|-----------|
| **PoC SOC AI — minimal** | **~$1,226** |
| **PoC SOC AI — GPU (T4)** | **~$5,946** |
| **PoC SOC AI — GPU (A10G)** | **~$12,492** |

*Add EBS (e.g. 20 GB per node), data transfer, and other services for full cost.*

---

## Comparison: Self-managed EC2 vs EKS

Same workloads and node types; **ca-central-1**, on-demand.

### Monthly (~USD)

| Scenario | Self-managed EC2 | EKS |
|----------|------------------|-----|
| **PoC SOC AI — minimal** | ~$30 (1× t3.medium master) | **~$103** ($73 + 1× t3.medium) |
| **PoC SOC AI — GPU (T4)** | ~$430 (1× m5.xlarge + 1× g4dn.xlarge) | **~$496** ($73 + 1× g4dn.xlarge) |
| **PoC SOC AI — GPU (A10G)** | ~$570 (1× m5.xlarge + 1× g5.xlarge) | **~$1,066** ($73 + 1× g5.xlarge) |
| **Scale-up — CPU only** | ~$460 (1× m5.xlarge + 2× m5.xlarge) | **~$380** ($73 + 2× m5.xlarge) |
| **Scale-up — GPU (T4)** | ~$850 (1× m5.xlarge + 2× g4dn.xlarge) | **~$919** ($73 + 2× g4dn.xlarge) |
| **Scale-up — GPU (A10G)** | ~$1,430 (1× m5.xlarge + 2× g5.xlarge) | **~$2,059** ($73 + 2× g5.xlarge) |

### Yearly (~USD)

| Scenario | Self-managed EC2 | EKS |
|----------|------------------|-----|
| **PoC SOC AI — minimal** | ~$350 | **~$1,226** |
| **PoC SOC AI — GPU (T4)** | ~$5,070 | **~$5,946** |
| **PoC SOC AI — GPU (A10G)** | ~$6,750 | **~$12,492** |

### Summary

| | Self-managed EC2 | EKS |
|---|------------------|-----|
| **Cheaper at** | PoC minimal (single node); any case where control plane is one small instance (e.g. t3.medium) | Multi-node worker pools where you’d otherwise run a larger dedicated master |
| **Fixed overhead** | None (you size master yourself) | **~$73/mo** per cluster |
| **Ops** | You patch/upgrade control plane and nodes | AWS runs control plane; you manage node groups |
| **Best for PoC** | Lowest cost if one small node is enough | If you want managed control plane and don’t mind the $73/mo fee |

- **PoC minimal:** Self-managed is much cheaper (~$30 vs ~$103/mo) because there’s no EKS cluster fee and one t3.medium is the only cost.  
- **PoC/scale-up with GPU:** EKS adds about **$73/mo**; node costs are the same. Difference narrows when you have several workers (e.g. scale-up CPU: EKS can be lower because you don’t pay for a dedicated master EC2).

---

## When to use which

| Prefer | Use |
|--------|-----|
| **Lowest cost for a tiny PoC** (single node) | Self-managed EC2 ([README.md](README.md), [README-ESTIMATE.md](README-ESTIMATE.md)) |
| **Managed control plane, less ops** | EKS (this doc) |
| **NRCan Cloud / Canada Central** | Both; set region to **ca-central-1** |
| **GPU for SOC AI (T4 / A10G)** | Both; use g4dn/g5 node groups (EKS) or workers (self-managed) |

---

## Links

- [EXECUTIVE-SUMMARY.md](EXECUTIVE-SUMMARY.md) — **Executive summary and PoC ML recommendation**
- [README.md](README.md) — Self-managed K8s on EC2 (Terraform)
- [README-ESTIMATE.md](README-ESTIMATE.md) — Self-managed EC2 cost estimates (NRCan PoC SOC AI)
- [INSTANCE-PRICING-CA-CENTRAL.md](INSTANCE-PRICING-CA-CENTRAL.md) — Instance pricing Canada Central
- [AWS EKS Pricing](https://aws.amazon.com/eks/pricing/)
- [AWS EKS — Create cluster (console)](https://docs.aws.amazon.com/eks/latest/userguide/create-cluster.html)

---

*EKS estimate for NRCan Cloud — PoC SOC AI project. Design & architecture by Dang Hoang, AI Engineer*
