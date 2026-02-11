# Edge AI K8s — Project Cost & Instance Estimates

**Objective:** Cost and instance estimates for running this Kubernetes cluster on **NRCan Cloud infrastructure** for the **PoC SOC AI project** (Proof of Concept — Security Operations Center with AI).

Estimates assume **Canada Central (ca-central-1)** to align with NRCan Cloud and Canadian data residency. Use for PoC sizing and optional scale-up to production.

**→ [EXECUTIVE-SUMMARY.md](EXECUTIVE-SUMMARY.md)** — One-page summary and recommendation for the PoC ML project.

---

## Scope

| Item | Description |
|------|-------------|
| **Infrastructure** | NRCan Cloud (AWS Canada Central) |
| **Project** | PoC SOC AI — Security Operations Center with AI (e.g. threat detection, anomaly detection, ML inference) |
| **Region** | Canada Central (ca-central-1) |
| **Use** | PoC sizing and instance selection; optional production scaling |

---

## Current project layout

| Component | Default (Terraform) | Description |
|-----------|---------------------|-------------|
| **Master** | 1× `t3.medium` | Control plane (API, etcd, scheduler, controller-manager) |
| **Workers** | 0 (configurable) | Workload nodes; set `worker_count` in `terraform.tfvars` |
| **Instance type** | `t3.medium` | Override with `instance_type` in `terraform.tfvars` |
| **Region** | `us-east-1` | Set `aws_region = "ca-central-1"` for NRCan Cloud (Canada Central) |
| **Storage** | 20 GB EBS (encrypted) per node | Set `volume_size` in variables |

See [README.md](README.md) for full setup and [variables.tf](variables.tf) for all options.

---

## Instance options (what you can use)

### PoC SOC AI — minimal (single node)

| Role | Instance | vCPU | Memory | GPU | Use case |
|------|----------|------|--------|-----|----------|
| Master (+ workloads) | **t3.medium** | 2 | 4 GiB | No | PoC single-node; K8s + light SOC workloads |

### PoC SOC AI — with ML inference (GPU)

| Role | Instance | vCPU | Memory | GPU | Use case |
|------|----------|------|--------|-----|----------|
| Master | **m5.xlarge** | 4 | 16 GiB | No | Control plane |
| Workers | **g4dn.xlarge** / **g5.xlarge** | 4 | 16 GiB | 1× T4 / A10G | SOC AI ML inference (threat/anomaly detection) |

### Production — general compute (post-PoC)

| Role | Instance | vCPU | Memory | GPU | Use case |
|------|----------|------|--------|-----|----------|
| Control plane | **m5.large** / **m5.xlarge** | 2–4 | 8–16 GiB | No | API, etcd, scheduler |
| Workers | **m5.large**, **m5.xlarge** | 2–4 | 8–16 GiB | No | CPU-only SOC / edge AI |

### Production — with NVIDIA GPU (SOC AI at scale)

| Role | Instance | vCPU | Memory | GPU | Use case |
|------|----------|------|--------|-----|----------|
| Control plane | **m5.xlarge** | 4 | 16 GiB | No | Control plane |
| Workers | **g4dn.xlarge** / **g4dn.2xlarge** | 4–8 | 16–32 GiB | 1× T4 | Cost-effective ML inference |
| Workers | **g5.xlarge** / **g5.2xlarge** | 4–8 | 16–32 GiB | 1× A10G | Higher GPU performance for SOC AI |

See [INSTANCE-PRICING-CA-CENTRAL.md](INSTANCE-PRICING-CA-CENTRAL.md) for Canada Central pricing and feature notes.

---

## Pricing (on-demand, approximate) — NRCan Cloud / Canada Central

All rates below are for **Canada Central (ca-central-1)** to align with NRCan Cloud.

| Instance | vCPU | Memory | GPU | ~USD/hr | ~USD/yr |
|----------|------|--------|-----|---------|---------|
| t3.medium | 2 | 4 GiB | No | ~$0.04 | ~$350 |
| m5.large | 2 | 8 GiB | No | ~$0.11 | ~$960 |
| **m5.xlarge** | 4 | 16 GiB | No | **~$0.21** | **~$1,840** |
| **g4dn.xlarge** | 4 | 16 GiB | 1× T4 | **~$0.58** | **~$5,080** |
| g4dn.2xlarge | 8 | 32 GiB | 1× T4 | ~$0.82 | ~$7,180 |
| **g5.xlarge** | 4 | 16 GiB | 1× A10G | **~$1.36** | **~$11,910** |
| g5.2xlarge | 8 | 32 GiB | 1× A10G | ~$1.65 | ~$14,450 |

*Yearly = hourly × 8,760. Rates approximate. Verify: [AWS EC2 Pricing](https://aws.amazon.com/ec2/pricing/on-demand/) → region Canada (Central).*

---

## Example estimates (PoC SOC AI) — Canada Central

Assumes **on-demand** Linux; no Reserved Instances or Savings Plans. All figures **ca-central-1** for NRCan Cloud.

### Monthly (~730 hrs/month)

| Scenario | Nodes | Instance types | ~USD/month |
|----------|-------|----------------|------------|
| **PoC SOC AI — minimal** | 1 master, 0 workers | 1× t3.medium | **~$30** |
| **PoC SOC AI — with GPU (T4)** | 1 master, 1 worker | 1× m5.xlarge + 1× g4dn.xlarge | **~$430** |
| **PoC SOC AI — with GPU (A10G)** | 1 master, 1 worker | 1× m5.xlarge + 1× g5.xlarge | **~$570** |
| **Scale-up — CPU only** | 1 master, 2 workers | 1× m5.xlarge + 2× m5.xlarge | **~$460** |
| **Scale-up — GPU (T4)** | 1 master, 2 workers | 1× m5.xlarge + 2× g4dn.xlarge | **~$850** |
| **Scale-up — GPU (A10G)** | 1 master, 2 workers | 1× m5.xlarge + 2× g5.xlarge | **~$1,430** |

### Yearly (~8,760 hrs/year)

| Scenario | ~USD/year |
|----------|-----------|
| **PoC SOC AI — minimal** | **~$350** |
| **PoC SOC AI — with GPU (T4)** | **~$5,070** |
| **PoC SOC AI — with GPU (A10G)** | **~$6,750** |

*Add EBS (e.g. 20 GB × nodes), data transfer, and other NRCan Cloud services for full cost.*

---

## How to apply in this project (NRCan Cloud / PoC SOC AI)

1. **Region:** In `terraform.tfvars`, set `aws_region = "ca-central-1"` for NRCan Cloud (Canada Central).
2. **PoC minimal:** `instance_type = "t3.medium"`, `worker_count = 0` — single-node PoC.
3. **PoC with GPU:** Use `m5.xlarge` for master and add workers (e.g. `worker_count = 1`, `instance_type = "g4dn.xlarge"` for T4, or extend Terraform for mixed master/worker instance types).
4. **Worker count:** Set `worker_count = 1` or `2` for PoC SOC AI with GPU; increase for scale-up.
5. **GPU workers:** For GPU-based SOC AI (ML inference), set `instance_type = "g4dn.xlarge"` or `"g5.xlarge"` and `worker_count` as needed; or extend the module for separate control-plane vs GPU worker instance types.

---

## Links

- [EXECUTIVE-SUMMARY.md](EXECUTIVE-SUMMARY.md) — **Executive summary and PoC ML recommendation**
- [README.md](README.md) — Project overview, quick start, Terraform steps
- [README-EKS-ESTIMATE.md](README-EKS-ESTIMATE.md) — **AWS EKS** cost estimate and comparison with self-managed EC2
- [INSTANCE-PRICING-CA-CENTRAL.md](INSTANCE-PRICING-CA-CENTRAL.md) — Canada Central instance pricing (NRCan Cloud)
- [AWS EC2 On-Demand Pricing](https://aws.amazon.com/ec2/pricing/on-demand/)
- [AWS Pricing Calculator](https://calculator.aws/)

---

*Estimate for NRCan Cloud infrastructure — PoC SOC AI project. Design & architecture by Dang Hoang, AI Engineer*
