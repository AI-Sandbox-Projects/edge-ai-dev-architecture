# Hello World2 Access URLs

## NodePort Service Access

The Hello World2 service is now exposed as a **NodePort** service on port **30080**.

## Access URLs

You can access the application using any of the following URLs:

### Master Node:
- **IP**: `http://16.52.77.112:30080/`
- **DNS**: `http://ec2-16-52-77-112.ca-central-1.compute.amazonaws.com:30080/`

### Worker Node 1:
- **IP**: `http://35.182.113.149:30080/`
- **DNS**: `http://ec2-35-182-113-149.ca-central-1.compute.amazonaws.com:30080/`

### Worker Node 2:
- **IP**: `http://3.99.249.239:30080/`
- **DNS**: `http://ec2-3-99-249-239.ca-central-1.compute.amazonaws.com:30080/`

## Available Endpoints

### Root Endpoint
```bash
curl http://ec2-35-182-113-149.ca-central-1.compute.amazonaws.com:30080/
# Returns: Hello World2 from Kubernetes! Running on pod: <pod-name>
```

### Health Check
```bash
curl http://ec2-35-182-113-149.ca-central-1.compute.amazonaws.com:30080/health
# Returns: {"status":"healthy","version":"2.0"}
```

### Info Endpoint
```bash
curl http://ec2-35-182-113-149.ca-central-1.compute.amazonaws.com:30080/info
# Returns: {"app":"Hello World2","hostname":"<pod-name>","namespace":"namespace-dev","version":"2.0"}
```

## Service Configuration

- **Service Type**: NodePort
- **NodePort**: 30080
- **Service Port**: 80
- **Target Port**: 8080
- **Namespace**: namespace-dev

## Security Group

The security groups are configured to allow traffic on ports 30000-32767 (NodePort range) from anywhere (0.0.0.0/0).

## Notes

- NodePort services are accessible on **all nodes** in the cluster
- Traffic is automatically load-balanced across all pods
- You can use either the IP address or the EC2 public DNS name
- The service will route to any available pod, regardless of which node you access
