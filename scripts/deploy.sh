#!/bin/bash

echo "=== AKS Homework Deployment Script ==="

# Variables
RESOURCE_GROUP="aks-homework-rg"
CLUSTER_NAME="aks-homework-cluster"
LOCATION="eastus"
NODE_VM_SIZE="Standard_DC2as_v5"
DOCKER_IMAGE="noorkittany/bitcoin-tracker:latest"

# 1. Create Resource Group
echo "Creating Resource Group..."
az group create --name $RESOURCE_GROUP --location $LOCATION

# 2. Create AKS Cluster
echo "Creating AKS Cluster..."
az aks create \
  --resource-group $RESOURCE_GROUP \
  --name $CLUSTER_NAME \
  --node-count 2 \
  --node-vm-size $NODE_VM_SIZE \
  --network-plugin azure \
  --network-policy azure \
  --generate-ssh-keys

# 3. Get credentials
echo "Fetching credentials..."
az aks get-credentials --resource-group $RESOURCE_GROUP --name $CLUSTER_NAME

# 4. Install NGINX Ingress Controller
echo "Installing NGINX Ingress Controller..."
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update
helm install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  --create-namespace

# 5. Create production namespace
echo "Creating production namespace..."
kubectl create namespace production

# 6. Apply all manifests
echo "Deploying services..."
kubectl apply -f ../k8s/service-a-deployment.yaml
kubectl apply -f ../k8s/service-a-service.yaml
kubectl apply -f ../k8s/service-b-deployment.yaml
kubectl apply -f ../k8s/service-b-service.yaml
kubectl apply -f ../k8s/ingress.yaml
kubectl apply -f ../k8s/network-policy.yaml

echo "=== Deployment Complete! ==="
kubectl get pods -n production
kubectl get ingress -n production