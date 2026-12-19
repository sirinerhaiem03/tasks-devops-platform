# Tasks DevOps Platform — CI/CD, GitOps & Observabilité sur Kubernetes

API REST Spring Boot déployée automatiquement sur Kubernetes via un pipeline CI/CD (GitHub Actions) et GitOps (ArgoCD), avec infrastructure as code (Terraform), sécurité (Trivy, SonarCloud) et monitoring (Prometheus, Grafana).

## Architecture

```mermaid
flowchart LR
  Dev[Développeur] -->|git push| GH[GitHub]
  GH --> CI[GitHub Actions<br/>build, tests, Sonar, Trivy]
  CI -->|push image| GHCR[(GHCR)]
  CI -->|maj tag image| GH
  GH -->|surveille helm/| Argo[ArgoCD]
  Argo -->|sync| K8s[Kubernetes<br/>Deployment, HPA, Ingress]
  GHCR -->|pull| K8s
  K8s -->|/actuator/prometheus| Prom[Prometheus]
  Prom --> Graf[Grafana + Alertes]
  TF[Terraform] -->|VPC, EC2, k3s| K8s
```

## Stack
Spring Boot 3 / Java 21 · Docker · GitHub Actions · SonarCloud · Trivy · Terraform (AWS) · Kubernetes · Helm · ArgoCD · Prometheus · Grafana

## Structure
```
app/          API Spring Boot + Dockerfile multi-stage
helm/         Chart Helm (Deployment, Service, Ingress, HPA, ConfigMap, Secret, ServiceMonitor)
argocd/       Application ArgoCD (GitOps)
terraform/    VPC + EC2 + k3s sur AWS
monitoring/   Règles d'alertes Prometheus
scripts/      Environnement local (kind)
.github/      Pipeline CI/CD
```

## Étapes de réalisation

### Étape 1 — Lancer l'API en local
```bash
cd app && mvn spring-boot:run
curl -X POST localhost:8080/api/tasks -H 'Content-Type: application/json' -d '{"title":"test","done":false}'
curl localhost:8080/actuator/health
curl localhost:8080/actuator/prometheus | head
```

### Étape 2 — Docker + Compose (API + Prometheus + Grafana)
```bash
docker compose up --build
# API :8080, Prometheus :9090, Grafana :3000 (admin/admin)
```

### Étape 3 — GitHub
1. Créer le dépôt `tasks-devops-platform` et pousser le code.
2. Settings > Actions > General > Workflow permissions : **Read and write**.
3. (Optionnel) créer un compte SonarCloud, ajouter le secret `SONAR_TOKEN`.
4. Remplacer `sirinerhaiem03` par votre utilisateur dans `helm/tasks-api/values.yaml` et `argocd/application.yaml`.
5. Après le premier push, rendre le package GHCR **public** (ou ajouter un imagePullSecret).

### Étape 4 — Plateforme Kubernetes
**Option A, gratuite (recommandée) : local avec kind**
```bash
./scripts/local-up.sh
```
**Option B : AWS avec Terraform** (~0,05 $/h, penser à `destroy`)
```bash
cd terraform
terraform init
terraform apply -var="my_ip_cidr=VOTRE_IP/32"
ssh ubuntu@$(terraform output -raw public_ip) 'sudo cat /etc/rancher/k3s/k3s.yaml'
# copier le kubeconfig en local en remplaçant 127.0.0.1 par l'IP publique, puis reprendre
# les installations (ingress-nginx, kube-prometheus-stack, ArgoCD) du script local-up.sh
terraform destroy -var="my_ip_cidr=VOTRE_IP/32"   # à la fin !
```

### Étape 5 — GitOps
Chaque push sur `main` : CI → image `ghcr.io/<user>/tasks-api:<sha>` → le workflow met à jour `helm/tasks-api/values.yaml` → ArgoCD détecte le commit et synchronise.
Test : modifier un message dans le code, pusher, observer ArgoCD.

### Étape 6 — Tester l'autoscaling
```bash
kubectl -n tasks get hpa
kubectl run load --rm -it --image=busybox -- /bin/sh -c "while true; do wget -q -O- http://tasks-api.tasks/api/tasks; done"
```

### Étape 7 — Monitoring
Grafana : importer le dashboard **JVM (Micrometer) ID 4701**, filtrer `application="tasks-api"`. Capturer des screenshots pour le README.
Alertes : `monitoring/alerts.yaml` (taux 5xx, CPU, instance down).

## Ce que le projet démontre
CI/CD, IaC, conteneurisation, orchestration, GitOps, DevSecOps, observabilité, autoscaling.

### Infrastructure as Code (Terraform sur Azure)
Le dossier `terraform-azure/` provisionne sur Azure : groupe de ressources, réseau virtuel, groupe de sécurité (SSH et API Kubernetes limités à l'IP de l'utilisateur), VM Ubuntu avec cluster k3s. L'application est ensuite déployée avec le chart Helm du projet.

```bash
source ~/azure-env.sh && cd terraform-azure
terraform init && terraform apply
terraform destroy   # à la fin, pour libérer le crédit
```

## Résultats

### Monitoring en local (Docker Compose : API + Prometheus + Grafana)
![Grafana Docker Compose](docs/01-grafana-docker-compose.png)

### Déploiement GitOps (ArgoCD) : application Synced et Healthy
![ArgoCD](docs/02-argocd-gitops.png)

### Autoscaling (HPA) sous charge : de 2 à 5 pods
![HPA](docs/03-hpa-autoscaling.png)

### Monitoring sur Kubernetes (Prometheus et Grafana)
![Grafana Kubernetes](docs/04-grafana-kubernetes.png)

### Alerte Prometheus : service indisponible (état Firing)
![Alerte](docs/05-alert-firing.png)

### Infrastructure Azure provisionnée avec Terraform
![Ressources Azure](docs/06-azure-resources.png)

### Application exposée publiquement sur Azure (cluster k3s)
![Page publique](docs/07-azure-public-page.png)

> Les captures Azure ont été prises pendant une démonstration ; l’infrastructure a ensuite été détruite avec `terraform destroy` pour préserver le crédit étudiant.

### Infrastructure as Code (Terraform sur Azure)
Le dossier `terraform-azure/` provisionne : groupe de ressources, réseau virtuel, groupe de sécurité (SSH et API Kubernetes limités à l’IP de l’utilisateur), IP publique et VM Ubuntu avec cluster k3s. L’application est ensuite déployée avec le chart Helm du projet et exposée par ingress-nginx.

```bash
source ~/azure-env.sh && cd terraform-azure
terraform init && terraform apply
terraform destroy   # à la fin, pour libérer le crédit
```

## Difficultés rencontrées et solutions

- **Scan Trivy bloquant** : 9 vulnérabilités CRITICAL (Tomcat, spring-webmvc) détectées dans Spring Boot 3.3.5. Correction : migration vers Spring Boot 4.1.3 et adaptation des dépendances de test.
- **Conteneur non-root refusé par Kubernetes** : `runAsNonRoot` exige un identifiant numérique. Correction : `runAsUser: 10001` dans le chart Helm.
- **Alerte « service arrêté » muette** : `up == 0` ne voit pas la disparition complète des séries. Correction : `absent(up{job="tasks-api"} == 1)`.
- **Boucle de pipeline** : le commit automatique du tag d’image relançait la CI. Correction : `paths-ignore` sur `helm/**`.
- **Région et taille de VM Azure** : l’abonnement étudiant n’autorise que certaines régions. Correction : vérification des régions autorisées et des tailles disponibles avant `terraform apply`.

## Limites connues et améliorations possibles

- Les tâches sont stockées en mémoire (pas de base de données partagée entre les pods).
- Le Secret Kubernetes est en clair dans le dépôt (démo) : à remplacer par Sealed Secrets ou External Secrets.
- Pas d’environnements staging et production séparés.
- Pas de HTTPS sur la démonstration Azure.
