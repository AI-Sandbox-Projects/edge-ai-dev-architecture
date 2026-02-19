#!/usr/bin/env python3
# Design & architecture by Dang Hoang, AI Engineer
from flask import Flask
import html as html_module
import os
import socket

app = Flask(__name__)

# Dark theme: dark background, white fonts
PAGE_STYLE = """
<style>
  * { box-sizing: border-box; }
  body { background: #1a1a2e; color: #e6edf3; font-family: system-ui, -apple-system, sans-serif; margin: 0; padding: 1.5rem 2rem; line-height: 1.6; }
  a { color: #58a6ff; }
  pre, .mono { font-family: ui-monospace, monospace; white-space: pre-wrap; word-break: break-word; }
  h1 { color: #fff; font-size: 1.5rem; margin-top: 0; }
  .muted { color: #8b949e; }
</style>
"""

@app.route('/')
def hello():
    hostname = socket.gethostname()
    namespace = os.environ.get('NAMESPACE', 'default')
    html = (
        "<!DOCTYPE html><html><head><meta charset='utf-8'>" + PAGE_STYLE + "</head><body>"
        "<h1>Edge AI Development</h1>"
        f"<p>Running on pod: <strong>{hostname}</strong> in namespace: <strong>{namespace}</strong></p>"
        "<p class='muted'><a href='/info'>/info</a> · <a href='/classify'>/classify</a> · <a href='/health'>/health</a></p>"
        "</body></html>"
    )
    return html

@app.route('/health')
def health():
    return {'status': 'healthy', 'version': '1.0', 'app': 'edge-ai-dev'}, 200

@app.route('/info')
def info():
    return {
        'app': 'Edge AI Development',
        'version': '1.0',
        'hostname': socket.gethostname(),
        'namespace': os.environ.get('NAMESPACE', 'default'),
        'environment': os.environ.get('ENVIRONMENT', 'development'),
        'deployment': 'edge-ai-dev',
        'created_by': 'Dang Hoang, AI Engineer'
    }, 200

@app.route('/classify')
def classify():
    """Edge AI data classification endpoint"""
    documentation = """Edge AI data classification endpoint
    
    AI Development Architecture and Edge AI Security Briefing

    Executive Summary
    This document outlines a hybrid architecture for AI development and the associated security posture required to manage Edge AI and Shadow AI risks. 

    The core strategy utilizes a dual-environment approach:  Local Edge AI Sandboxes  for rapid iteration and  Cloud Kubernetes (K8s) Sandboxes  for secure, scalable testing with sensitive data.By treating corporate endpoints—such as laptops and desktops—as edge compute nodes rather than simple clients, the organization can support high-velocity development while maintaining rigorous governance. 

    This architecture directly mitigates "Shadow AI"—the unmanaged adoption of AI models—by providing a clear, approved path from local experimentation to production via containerization and automated CI/CD pipelines.

    1. Hybrid Architecture: Concept and Separation of Concerns
    The architecture is designed to balance developer freedom with organizational security requirements by bifurcating the development environment.

    1.1 Local Edge AI Sandbox
    Developers and data scientists perform initial work locally on Edge AI laptops or desktops. This environment supports lightweight workloads, Proofs-of-Concept (PoCs), and experimental models.
    Key Benefits:  Fast iteration cycles, ability to work offline or via VPN, and exposure to realistic device constraints (CPU, GPU, memory, latency).

    1.2 Cloud Kubernetes Sandbox
    Once a local build is complete, container images are pushed to a cloud-based Kubernetes cluster. This environment is managed via Helm to ensure environments are repeatable, versioned, and isolated.
    Key Benefits:  Scalability for testing across multiple nodes/GPUs, isolation for compliance, and centralized logging/telemetry.

    1.3 Comparison of Environments
    Feature,Local Sandbox,Cloud K8s Sandbox
    Primary Purpose,Prototyping and rapid iteration,"Security, scaling, and controlled testing"
    Data Usage,Synthetic or non-sensitive data,"Approved, sensitive, or production-like datasets"
    Governance,Local freedom / Zero Trust isolation,"RBAC, network isolation, and monitoring"
    Constraint Focus,Realistic edge device limitations,Reproducibility across teams

    2. Managing Shadow AI and Edge AI Risks
    Shadow AI—the use of AI systems without security or governance approval—often flourishes in edge environments because devices frequently fall outside traditional cloud visibility.

    2.1 Why Edge AI is Vulnerable to Shadow AI
    Visibility Gaps:  Security teams often lack visibility into developer laptops or "temporary" PoC hardware compared to central K8s clusters.
    Bypassing Controls:  Edge AI can run offline, use models copied via USB, and make decisions locally without triggering network alerts or logs.
    Unvetted Models:  Edge development encourages the use of lightweight or community checkpoints that may leak data or have unvetted licenses.
    PoC Persistence:  "Temporary" builds on local machines often transition into production-like use without ever receiving formal approval or hardening.

    2.2 Strategic Mitigation
    The hybrid architecture addresses these challenges by enforcing a controlled workflow:
    Approved Path:  By providing a Cloud K8s sandbox for sensitive runs, the incentive for Shadow AI is removed.
    Data Leakage Prevention:  Sensitive test data is restricted exclusively to the cloud sandbox and is never mounted on local laptops.
    Model Integrity:  Final images must be pushed to an internal registry where they are version-controlled, hashed, and signed.

    3. Practical Development Workflow
    	The architecture promotes a "Local to Production" pipeline that ensures consistency across the lifecycle of an AI model.

    	Local Development:  The developer builds an AI container locally using a base image, local model, and code. Experiments are run using synthetic data.

    	Internal Registry:  The container image is pushed to an internal registry (e.g., Harbor, AWS ECR, Azure ACR). Metadata, including versions and cryptographic hashes, is attached.

    	Cloud Sandbox Deployment:  Helm deploys the container into a dedicated namespace in the Cloud K8s cluster. Approved test datasets are mounted here for final validation.

    	Production Promotion:  After validation, images are promoted to the production K8s cluster, often involving optional auditing and compliance signing.


    4. Security & Governance Principles
    The transition to Edge AI necessitates a shift in security thinking, moving from "user trust" to "device and model trust."
    	Endpoints as Edge Nodes:  Corporate laptops running local LLMs or ML tools are no longer just access points; they are part of the production AI attack surface.
    	Zero Trust Architecture:  Trust is established via device attestation, identity, and model integrity verification, regardless of whether the device is on a VPN.
    	Models as Protected Assets:  Models are treated as first-class assets equivalent to code. They require provenance tracking and protection against theft or tampering.
    	Visibility and Telemetry:  Because processing happens on-device, security teams require local telemetry to detect unauthorized runtimes, as traditional DLP tools may not see local AI processing.


    5. Required Toolsets for Implementation
    To support this architecture, the following toolsets are categorized by their functional role:

    - Function: Recommended Toolsets / Features 
    	Local Development: Docker/Podman, PyTorch, TensorFlow, ONNX Runtime, VS Code, Jupyter, MDM (Intune/JAMF) 
    	Container Registry: Harbor, Artifactory, AWS ECR; must support versioning and image signing 
    	Cloud K8s Sandbox: EKS/AKS/GKE, Helm, Prometheus 
    	CI/CD & DevOps: GitHub Actions, GitLab CI/CD, Jenkins, Snyk/Trivy (security scans) 
    	Security & Governance: Cosign (signing), EDR (CrowdStrike/SentinelOne), VPN with Conditional Access 
    	5.1 Optional Enhancements
    	Local K8s Simulation:  Using kind (K8s-in-docker) or k3s (light-weight k8s / Rancher) to simulate the cloud environment on local hardware.
    	Synthetic Data Generation:  Facilitating safe local experimentation without using real datasets.
    	Artifact Promotion Pipelines:  Creating distinct repositories for "experimental" versus "approved" images.


    6. Edge AI Security Posture Statement
    The organization's security posture is built on the principle of  Secure-by-Default Experimentation .

    6.1 Core Risk Areas
    The posture explicitly addresses four primary risks:
    	Unauthorized or tampered AI models.
    	Shadow AI and unmanaged local inference tools.
    	Data leakage from sensitive on-device processing.
    	Reduced visibility when devices operate off-network.

    6.2 Control Expectations
    Governance:  Mandatory use of an approved model registry and version lifecycle management.
    Execution:  Explicit approval is required for locally executed models; controls must prevent unauthorized model side-loading.
    Accountability:  Security is a shared responsibility between IT/Platform teams (management), Engineering/Data teams (usage), and Security (governance).

    6.3 Position on Edge & Shadow AI
    Unapproved or unmanaged AI models running on endpoints constitute a significant cybersecurity risk, including potential data leakage, model tampering, and regulatory non-compliance. 

    The organization emphasizes proactive visibility, governance, and clearly defined approval pathways over purely punitive measures, ensuring that developer productivity is maintained while safeguarding sensitive data and maintaining operational security.


    By Dang Hoang, AI Eng.
    """
    
    # Add runtime information at the bottom
    hostname = socket.gethostname()
    namespace = os.environ.get('NAMESPACE', 'default')
    runtime_info = f"\n\nEdge AI Development - Running on pod: {hostname} in namespace: {namespace}\n"

    # Escape for HTML and wrap in dark-themed page
    doc_escaped = html_module.escape(documentation + runtime_info)
    html = (
        "<!DOCTYPE html><html><head><meta charset='utf-8'>" + PAGE_STYLE + "</head><body>"
        "<h1>Edge AI – Classify / Documentation</h1>"
        f"<p class='muted'>Pod: {html_module.escape(hostname)} · Namespace: {html_module.escape(namespace)}</p>"
        f"<pre class='mono'>{doc_escaped}</pre>"
        "<p><a href='/'>← Back</a></p>"
        "</body></html>"
    )
    return html, 200, {'Content-Type': 'text/html; charset=utf-8'}

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 8080))
    app.run(host='0.0.0.0', port=port, debug=False)
