# AKS Homework — Production Kubernetes Setup

## Overview
A production-ready AKS cluster with two services, URL-based ingress routing, and network isolation.

## Architecture
- **Service A** — Bitcoin price tracker (Node.js), fetches price every 1 min, averages every 10 mins
- **Service B** — Placeholder nginx service
- **Ingress** — NGINX controller routing `/service-a` and `/service-b`
- **Network Policy** — Blocks Service A from communicating with Service B

## Prerequisites
- Azure CLI (`az`)
- kubectl
- Helm
- Docker

## How to Run

### 1. Login to Azure
az login

### 2. Run the deployment script
cd scripts
bash deploy.sh

### 3. Verify
kubectl get pods -n production
kubectl get ingress -n production

## Project Structure
/app → Bitcoin tracker Node.js app + Dockerfile
/k8s → All Kubernetes YAML manifests
/scripts → Automation deployment script
README.md → This file
```

---

Your final folder structure should look like this:
```
C:\aks-homework
├── app
│   ├── index.js
│   ├── package.json
│   └── Dockerfile
├── k8s
│   ├── service-a-deployment.yaml
│   ├── service-a-service.yaml
│   ├── service-b-deployment.yaml
│   ├── service-b-service.yaml
│   ├── ingress.yaml
│   └── network-policy.yaml
├── scripts
│   └── deploy.sh
└── README.md