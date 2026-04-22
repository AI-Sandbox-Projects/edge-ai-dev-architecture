# Create GitHub Repository - Quick Instructions

## Repository Details
- **Name**: `ai-dev-sandbox-k8s`
- **Organization**: `ai-engineering-lab`
- **Visibility**: **Private**
- **Description**: "Secure AI development sandbox on Kubernetes - Edge AI deployment with developer-local and cloud sandbox separation"

## Step 1: Create Repository on GitHub

1. Go to: https://github.com/organizations/ai-engineering-lab/repositories/new

2. Fill in the form:
   - **Repository name**: `ai-dev-sandbox-k8s`
   - **Description**: `Secure AI development sandbox on Kubernetes - Edge AI deployment with developer-local and cloud sandbox separation`
   - **Visibility**: Select **Private** ⚠️
   - **DO NOT** check "Initialize this repository with:"
     - ❌ Don't add README
     - ❌ Don't add .gitignore (we already have one)
     - ❌ Don't choose a license

3. Click **Create repository**

## Step 2: Push Your Code

After creating the repository, run these commands:

```bash
cd /Users/admin/project-ai/project-zero/k8s-terraform

# Add remote (replace with your actual repo URL if different)
git remote add origin https://github.com/ai-engineering-lab/ai-dev-sandbox-k8s.git

# Push to GitHub
git push -u origin main
```

## Alternative: If Repository Already Exists

If you've already created the repository, just run:

```bash
cd /Users/admin/project-ai/project-zero/k8s-terraform
git remote add origin https://github.com/ai-engineering-lab/ai-dev-sandbox-k8s.git
git push -u origin main
```

## Verification

After pushing, verify:
- Repository is private
- All files are pushed (except those in .gitignore)
- Sensitive files (terraform.tfvars, *.tfstate, backup-*) are NOT in repository

---

*Design & architecture by Dang Hoang, AI Engineer*
