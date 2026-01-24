# Security Best Practices

This document outlines security considerations and best practices for this Kubernetes/Terraform project.

## 🔒 Pre-Commit Security Checklist

Before committing to GitHub, ensure:

### 1. Sensitive Files Are Ignored
- ✅ `terraform.tfvars` - Contains AWS region and key names
- ✅ `*.tfstate` - Contains infrastructure state and sensitive data
- ✅ `*.pem`, `*.key` - SSH private keys
- ✅ `kubeconfig*` - Kubernetes cluster credentials
- ✅ `backup-*` - Backup directories may contain sensitive data
- ✅ `.env*` - Environment files with secrets
- ✅ `*.log` - Log files may contain sensitive information

### 2. No Hardcoded Credentials
- ❌ No AWS access keys in code
- ❌ No API tokens in code
- ❌ No passwords in code
- ❌ No SSH private keys
- ✅ Use environment variables or AWS IAM roles
- ✅ Use Terraform variables with `sensitive = true`

### 3. Repository Settings
- ✅ Set repository to **Private**
- ✅ Enable branch protection rules
- ✅ Require pull request reviews
- ✅ Enable secret scanning (GitHub Advanced Security)
- ✅ Enable dependency scanning

## 🛡️ GitHub Security Features

### Enable Secret Scanning
GitHub automatically scans for:
- API keys
- Tokens
- Passwords
- Private keys
- AWS credentials

**How to enable:**
1. Go to repository Settings → Security
2. Enable "Secret scanning"
3. Enable "Push protection" (blocks commits with secrets)

### Enable Dependency Scanning
Scans for vulnerabilities in dependencies:
1. Go to repository Settings → Security
2. Enable "Dependency scanning"
3. Review Dependabot alerts

### Branch Protection Rules
Recommended settings:
1. Go to Settings → Branches
2. Add rule for `main`/`master` branch:
   - ✅ Require pull request reviews
   - ✅ Require status checks
   - ✅ Require branches to be up to date
   - ✅ Include administrators

## 🔐 AWS Security Best Practices

### IAM Roles and Policies
- ✅ Use IAM roles for EC2 instances (not access keys)
- ✅ Follow principle of least privilege
- ✅ Rotate credentials regularly
- ✅ Use separate AWS accounts for dev/staging/prod

### SSH Key Management
- ✅ Store SSH keys securely (not in repository)
- ✅ Use AWS Systems Manager Session Manager as alternative
- ✅ Rotate SSH keys periodically
- ✅ Use different keys for different environments

### Terraform State Security
- ✅ Store Terraform state in encrypted S3 bucket
- ✅ Enable versioning on state bucket
- ✅ Use DynamoDB for state locking
- ✅ Never commit `.tfstate` files

## 🐳 Docker Security

### Image Security
- ✅ Scan images for vulnerabilities
- ✅ Use specific image tags (not `latest`)
- ✅ Keep base images updated
- ✅ Use minimal base images (e.g., `python:3.11-slim`)

### Docker Hub Credentials
- ❌ Never commit Docker Hub passwords
- ✅ Use `docker login` interactively
- ✅ Consider using Docker credential helpers
- ✅ Use GitHub Actions secrets for CI/CD

## ☸️ Kubernetes Security

### Cluster Security
- ✅ Use RBAC (Role-Based Access Control)
- ✅ Enable Pod Security Policies
- ✅ Use network policies
- ✅ Encrypt secrets at rest
- ✅ Rotate certificates regularly

### Secrets Management
- ❌ Never commit Kubernetes secrets
- ✅ Use Kubernetes Secrets or external secret managers
- ✅ Use sealed-secrets for GitOps
- ✅ Encrypt secrets in transit and at rest

## 📝 Code Security

### Environment Variables
- ❌ Never hardcode secrets in code
- ✅ Use environment variables
- ✅ Use `.env.example` files (without real values)
- ✅ Document required environment variables

### Configuration Files
- ✅ Use `terraform.tfvars.example` (without real values)
- ✅ Document all required variables
- ✅ Mark sensitive variables with `sensitive = true`

## 🔍 Regular Security Audits

### Monthly Tasks
- [ ] Review and rotate credentials
- [ ] Update dependencies
- [ ] Review access logs
- [ ] Audit IAM permissions
- [ ] Review security alerts

### Quarterly Tasks
- [ ] Security penetration testing
- [ ] Review and update security policies
- [ ] Train team on security best practices
- [ ] Review incident response plan

## 🚨 Incident Response

If secrets are accidentally committed:

1. **Immediately rotate the exposed credentials**
2. **Remove from Git history:**
   ```bash
   git filter-branch --force --index-filter \
     "git rm --cached --ignore-unmatch <file>" \
     --prune-empty --tag-name-filter cat -- --all
   ```
3. **Force push** (coordinate with team)
4. **Review GitHub security alerts**
5. **Document the incident**

## 📚 Additional Resources

- [GitHub Security Best Practices](https://docs.github.com/en/code-security)
- [AWS Security Best Practices](https://aws.amazon.com/security/best-practices/)
- [Kubernetes Security](https://kubernetes.io/docs/concepts/security/)
- [Terraform Security](https://www.terraform.io/docs/cloud/guides/security.html)

## ✅ Security Checklist Before First Commit

- [ ] Repository is set to **Private**
- [ ] `.gitignore` includes all sensitive file patterns
- [ ] No `terraform.tfvars` in repository
- [ ] No `.tfstate` files in repository
- [ ] No SSH keys in repository
- [ ] No hardcoded credentials in code
- [ ] All sensitive variables use `sensitive = true`
- [ ] Example files (`.example`) don't contain real values
- [ ] GitHub secret scanning is enabled
- [ ] Branch protection rules are configured
- [ ] Team members are aware of security practices

---

**Last Updated**: January 2026
**Maintained by**: AI Engineering Lab

---

*Design & architecture by Dang Hoang, AI Engineer*
