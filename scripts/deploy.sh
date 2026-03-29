#!/bin/bash

echo "=== AKS Homework Deployment Script ==="

# Variables
RESOURCE_GROUP="aks-homework-rg"
CLUSTER_NAME="aks-homework-cluster"
LOCATION="eastus"
NODE_VM_SIZE="Standard_DC2as_v5"
MC_RESOURCE_GROUP="MC_${RESOURCE_GROUP}_${CLUSTER_NAME}_${LOCATION}"

# 1. Create Resource Group
echo "Creating Resource Group..."
az group create --name $RESOURCE_GROUP --location $LOCATION

# 2. Register AKS provider
echo "Registering AKS provider..."
az provider register --namespace Microsoft.ContainerService
az provider show --namespace Microsoft.ContainerService --query "registrationState" --output tsv

# 3. Create AKS Cluster
echo "Creating AKS Cluster (this takes 5-10 mins)..."
az aks create \
  --resource-group $RESOURCE_GROUP \
  --name $CLUSTER_NAME \
  --node-count 2 \
  --node-vm-size $NODE_VM_SIZE \
  --network-plugin azure \
  --network-policy azure \
  --generate-ssh-keys

# 4. Get credentials
echo "Fetching credentials..."
az aks get-credentials --resource-group $RESOURCE_GROUP --name $CLUSTER_NAME

# 5. Dynamically get NSG name (must be after cluster creation)
echo "Detecting NSG name..."
NSG_NAME=$(az network nsg list \
  --resource-group $MC_RESOURCE_GROUP \
  --query "[0].name" -o tsv)
echo "Using NSG: $NSG_NAME"

# 6. Install NGINX Ingress Controller
echo "Installing NGINX Ingress Controller..."
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update
helm install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  --create-namespace

# 7. Wait for ingress controller to be ready
echo "Waiting for ingress controller..."
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=120s

# 8. Fix Azure LB health probe
echo "Configuring Azure Load Balancer health probe..."
kubectl annotate service ingress-nginx-controller -n ingress-nginx \
  "service.beta.kubernetes.io/azure-load-balancer-health-probe-request-path=/healthz" \
  --overwrite
kubectl patch service ingress-nginx-controller -n ingress-nginx \
  --type merge \
  -p '{"spec":{"externalTrafficPolicy":"Local"}}'

# 9. Open NSG ports
echo "Configuring NSG rules..."
az network nsg rule create \
  --resource-group $MC_RESOURCE_GROUP \
  --nsg-name $NSG_NAME \
  --name allow-http \
  --priority 100 \
  --protocol Tcp \
  --destination-port-range 80 \
  --access Allow \
  --direction Inbound

az network nsg rule create \
  --resource-group $MC_RESOURCE_GROUP \
  --nsg-name $NSG_NAME \
  --name allow-nodeports \
  --priority 110 \
  --protocol Tcp \
  --destination-port-range 30000-32767 \
  --access Allow \
  --direction Inbound

az network nsg rule create \
  --resource-group $MC_RESOURCE_GROUP \
  --nsg-name $NSG_NAME \
  --name allow-azure-lb-probe \
  --priority 120 \
  --protocol Tcp \
  --source-address-prefix AzureLoadBalancer \
  --destination-port-range "*" \
  --access Allow \
  --direction Inbound

# 10. Create production namespace
echo "Creating production namespace..."
kubectl create namespace production

# 11. Apply all manifests
echo "Deploying services..."
kubectl apply -f ../k8s/service-a-deployment.yaml
kubectl apply -f ../k8s/service-a-service.yaml
kubectl apply -f ../k8s/service-b-deployment.yaml
kubectl apply -f ../k8s/service-b-service.yaml
kubectl apply -f ../k8s/ingress.yaml
kubectl apply -f ../k8s/network-policy.yaml

echo ""
echo "=== Deployment Complete! ==="
kubectl get pods -n production
kubectl get ingress -n production