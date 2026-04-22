# EC2 Instance Pricing — Canada (ca-central-1)

**Use:** NRCan Cloud infrastructure — **PoC SOC AI project** (Proof of Concept, Security Operations Center with AI).

On-demand Linux pricing for **Canada Central (ca-central-1)**. Use for cost estimates when deploying the Edge AI K8s cluster on NRCan Cloud.  
Verify current rates: [AWS EC2 On-Demand Pricing](https://aws.amazon.com/ec2/pricing/on-demand/) → select region **Canada (Central)**.

---

## Pricing (ca-central-1, on-demand, approximate)

| Instance         | vCPU | Memory | GPU     | ~USD/hr (approx) | ~USD/yr (approx) |
|-----------------|------|--------|---------|-------------------|-------------------|
| **m5.xlarge**   | 4    | 16 GiB | None    | **~$0.21**        | **~$1,840**       |
| **g4dn.xlarge** | 4    | 16 GiB | 1× T4   | **~$0.58**        | **~$5,080**       |
| **g4dn.2xlarge**| 8    | 32 GiB | 1× T4   | **~$0.82**        | **~$7,180**       |
| **g4dn.4xlarge**| 16   | 64 GiB | 1× T4   | **~$1.32**        | **~$11,560**      |
| **g5.xlarge**   | 4    | 16 GiB | 1× A10G | **~$1.36**        | **~$11,910**      |
| **g5.2xlarge**  | 8    | 32 GiB | 1× A10G | **~$1.65**        | **~$14,450**      |
| **g5.4xlarge**  | 16   | 64 GiB | 1× A10G | **~$2.75**        | **~$24,090**      |

*Yearly = hourly × 8,760. Roughly 8–12% higher than us-east-1; exact rates vary. Check the AWS Pricing Calculator for your config.*

---

## Features (unchanged by region)

| Aspect        | m5.xlarge | G4dn (g4dn.*) | G5 (g5.*) |
|---------------|-----------|----------------|-----------|
| **Use case**  | General compute, control plane | ML inference, light training (T4) | ML inference/training (A10G) |
| **SOC AI**    | Control plane, non-GPU workloads | SOC AI ML inference (threat/anomaly detection) | SOC AI ML inference, higher throughput |
| **GPU**       | None      | NVIDIA **T4** (16 GB) | NVIDIA **A10G** (24 GB) |
| **GPU perf**  | —         | Good for inference | ~3× vs G4dn for inference/training |

---

## Quick comparison (PoC SOC AI)

- **m5.xlarge:** No GPU, lowest cost — control plane or CPU-only SOC workloads.
- **G4dn:** T4 GPU, cheaper than G5 — cost-effective SOC AI ML inference (NRCan Cloud PoC).
- **G5:** A10G GPU, higher price — better GPU performance for SOC AI at scale.

**Verify:** [AWS Pricing Calculator](https://calculator.aws/) → Region: **Canada (Central)** → EC2 → choose instance type and OS.
