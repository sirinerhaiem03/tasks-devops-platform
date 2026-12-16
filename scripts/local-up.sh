#!/usr/bin/env bash
# Plateforme complète en local (gratuit) : kind + ingress-nginx + metrics-server + ArgoCD + Prometheus/Grafana
set -euo pipefail

kind get clusters | grep -qx tasks || kind create cluster --name tasks --config scripts/kind-config.yaml

# Ingress NGINX
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
sleep 30; kubectl -n ingress-nginx wait --for=condition=ready pod -l app.kubernetes.io/component=controller --timeout=180s

# metrics-server (nécessaire pour le HPA)
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm upgrade --install metrics-server metrics-server/metrics-server -n kube-system \
  --set args={--kubelet-insecure-tls}

# Prometheus + Grafana
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace \
  --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false
kubectl apply -f monitoring/alerts.yaml

# ArgoCD
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd --server-side -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl -n argocd wait --for=condition=available deploy/argocd-server --timeout=300s

# Application GitOps
kubectl apply -f argocd/application.yaml

echo
echo "Ajoutez '127.0.0.1 tasks.local' dans /etc/hosts puis testez : curl http://tasks.local/api/tasks"
echo "ArgoCD   : kubectl -n argocd port-forward svc/argocd-server 8081:443"
echo "  mot de passe : kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
echo "Grafana  : kubectl -n monitoring port-forward svc/kube-prometheus-stack-grafana 3000:80  (admin / prom-operator)"
