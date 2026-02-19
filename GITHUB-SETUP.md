# GitHub Repository Setup Guide

This guide walks you through creating a private GitHub repository for this Kubernetes/Terraform project.

## 📋 Prerequisites

1. GitHub account: [ai-engineering-lab](https://github.com/ai-engineering-lab)
2. GitHub CLI (`gh`) installed, OR access to GitHub web interface
3. Git configured on your local machine

## 🚀 Method 1: Using GitHub CLI (Recommended)

### Step 1: Install GitHub CLI (if not installed)
```bash
# macOS
brew install gh

# Authenticate
gh auth login
```

### Step 2: Create Private Repository
```bash
cd /Users/admin/project-ai/project-zero/k8s-terraform

# Create private repository
gh repo create k8s-terraform \
  --private \
  --description "Kubernetes cluster on AWS EC2 with Terraform - Infrastructure as Code" \
  --source=. \
  --remote=origin \
  --push
```

### Step 3: Verify Repository Settings
```bash
# Check repository visibility
gh repo view ai-engineering-lab/k8s-terraform --json visibility

# Should show: "visibility": "PRIVATE"
```

## 🌐 Method 2: Using GitHub Web Interface

### Step 1: Create Repository on GitHub
1. Go to: https://github.com/organizations/ai-engineering-lab/repositories/new
2. **Repository name**: `k8s-terraform`
3. **Description**: `Kubernetes cluster on AWS EC2 with Terraform - Infrastructure as Code`
4. **Visibility**: Select **Private** ⚠️
5. **DO NOT** initialize with README, .gitignore, or license (we already have these)
6. Click **Create repository**

### Step 2: Initialize Git and Push
```bash
cd /Users/admin/project-ai/project-zero/k8s-terraform

# Initialize git (if not already initialized)
git init

# Add remote
git remote add origin https://github.com/ai-engineering-lab/k8s-terraform.git

# Add all files (respecting .gitignore)
git add .

# Create initial commit
git commit -m "Initial commit: Kubernetes on AWS with Terraform"

# Push to GitHub
git branch -M main
git push -u origin main
```

## 🔒 Post-Creation Security Setup

### 1. Enable Secret Scanning
1. Go to: `https://github.com/ai-engineering-lab/k8s-terraform/settings/security`
2. Under "Code security and analysis"
3. Enable **Secret scanning**
4. Enable **Push protection** (recommended)

### 2. Enable Dependency Scanning
1. Same page as above
2. Enable **Dependency scanning**
3. Enable **Dependabot alerts**

### 3. Set Up Branch Protection
1. Go to: `https://github.com/ai-engineering-lab/k8s-terraform/settings/branches`
2. Click **Add rule**
3. Branch name pattern: `main`
4. Enable:
   - ✅ Require pull request reviews before merging
   - ✅ Require status checks to pass before merging
   - ✅ Require branches to be up to date before merging
   - ✅ Include administrators

### 4. Configure Repository Topics
1. Go to repository main page
2. Click the gear icon next to "About"
3. Add topics:
   - `kubernetes`
   - `terraform`
   - `aws`
   - `infrastructure-as-code`
   - `devops`
   - `helm`

## ✅ Verification Checklist

After setup, verify:

- [ ] Repository is **Private**
- [ ] `.gitignore` is committed and working
- [ ] `terraform.tfvars` is **NOT** in repository
- [ ] No `.tfstate` files in repository
- [ ] No SSH keys in repository
- [ ] Secret scanning is enabled
- [ ] Branch protection is configured
- [ ] Repository description is set
- [ ] Topics are added

## 🔍 Verify No Sensitive Data

Before first push, verify sensitive files are ignored:

```bash
# Check what will be committed
git status

# Verify sensitive files are ignored
git check-ignore terraform.tfvars
git check-ignore *.tfstate
git check-ignore backup-*
git check-ignore *.pem
```

All should return the file path (meaning they're ignored).

## 📝 Recommended First Commit Message

```bash
git commit -m "Initial commit: Kubernetes on AWS with Terraform

- Terraform configuration for AWS EC2 Kubernetes cluster
- Helm charts for edge-ai-dev, unusual-login-detection, demo
- Build and deployment scripts
- Comprehensive documentation
- Security best practices and .gitignore"
```

## 🚨 Important Security Notes

1. **Never commit**:
   - `terraform.tfvars` (contains AWS configuration)
   - `*.tfstate` (contains infrastructure state)
   - SSH keys (`*.pem`, `*.key`)
   - Kubeconfig files
   - Backup directories

2. **Always use**:
   - `terraform.tfvars.example` (without real values)
   - Environment variables for secrets
   - AWS IAM roles (not access keys)

3. **Review before pushing**:
   ```bash
   git status
   git diff --cached
   ```

## 📚 Next Steps

1. Review [SECURITY.md](./SECURITY.md) for comprehensive security practices
2. Set up GitHub Actions for CI/CD (optional)
3. Configure team access and permissions
4. Document deployment procedures

## 🔗 Repository URL

After creation, your repository will be at:
**https://github.com/ai-engineering-lab/k8s-terraform**

---

**Note**: This repository contains infrastructure code. Always review changes before merging to main branch.

---

*Design & architecture by Dang Hoang, AI Engineer*
