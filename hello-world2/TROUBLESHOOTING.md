# Troubleshooting Intermittent Connectivity Issues

## Problem
The service is accessible via curl sometimes, but browsers fail to load the page at:
`http://ec2-35-182-113-149.ca-central-1.compute.amazonaws.com:30080/`

## Root Causes

### 1. **Network Timeout Issues**
- Browsers have shorter timeout settings than curl
- AWS network routing can have intermittent delays
- NodePort services route through kube-proxy which can add latency

### 2. **Security Group Configuration**
- NodePort range (30000-32767) should be open, but verify
- Check if there are any network ACLs blocking traffic

### 3. **kube-proxy Issues**
- kube-proxy handles NodePort routing and can have intermittent issues
- Check kube-proxy pods: `kubectl get pods -n kube-system | grep kube-proxy`

## Solutions

### Option 1: Use LoadBalancer Service (Recommended for Production)

Change the service type to LoadBalancer for more reliable access:

```yaml
# values.yaml
service:
  type: LoadBalancer
  port: 80
  targetPort: 8080
```

Then upgrade:
```bash
helm upgrade hello-world2 . --namespace namespace-dev -f values.yaml
```

This will create an AWS ELB/ALB that provides a stable endpoint.

### Option 2: Increase Browser Timeout

Browsers typically timeout after 20-30 seconds. The intermittent connectivity suggests network delays. Try:
- Using a different browser
- Clearing browser cache
- Using incognito/private mode
- Increasing browser network timeout (if possible)

### Option 3: Use Ingress Controller

For production, consider using an Ingress controller (like nginx-ingress) which provides:
- Stable DNS-based routing
- SSL/TLS termination
- Better load balancing
- Standard HTTP/HTTPS ports (80/443)

### Option 4: Check Network Configuration

```bash
# Check kube-proxy status
kubectl get pods -n kube-system | grep kube-proxy

# Check service endpoints
kubectl get endpoints -n namespace-dev hello-world2

# Test from within cluster
kubectl run -it --rm debug --image=curlimages/curl --restart=Never -- curl http://hello-world2.namespace-dev.svc.cluster.local/
```

### Option 5: Use Port Forwarding (Most Reliable for Development)

For consistent access during development:
```bash
kubectl port-forward -n namespace-dev svc/hello-world2 8080:80
# Then access: http://localhost:8080
```

## Current Status

- **Pods**: 2/2 Running ✅
- **Service**: NodePort on 30080 ✅
- **Endpoints**: 2 pods registered ✅
- **Connectivity**: Intermittent ⚠️

## Quick Test Commands

```bash
# Test connectivity
for i in {1..10}; do 
  echo "Attempt $i:"
  curl -s --connect-timeout 5 --max-time 10 http://ec2-35-182-113-149.ca-central-1.compute.amazonaws.com:30080/ || echo "Failed"
  sleep 1
done

# Check service
kubectl get svc -n namespace-dev hello-world2

# Check pods
kubectl get pods -n namespace-dev -l app.kubernetes.io/name=hello-world2
```

## Recommendation

For **production use**, switch to **LoadBalancer** service type or use an **Ingress controller**.

For **development/testing**, use **port forwarding** for the most reliable access.
