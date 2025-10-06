# Guide de Test - Parties 4, 5 et 6

## 🚀 Partie 4 : Déploiement avec Helm Chart

### Installation Helm (si nécessaire)
```bash
curl https://get.helm.sh/helm-v3.12.0-linux-amd64.tar.gz -o helm.tar.gz
tar -zxvf helm.tar.gz
sudo mv linux-amd64/helm /usr/local/bin/helm
```

### Création et structure du chart
```bash
helm create guestbook-chart
cd guestbook-chart
```

### Remplacement des templates
```bash
rm templates/deployment.yaml templates/service.yaml
cp ../deployment.yaml templates/
cp ../service.yaml templates/
```

### Modification values.yaml
```bash
vi values.yaml
```

### Templating des manifests
```bash
vi templates/deployment.yaml
vi templates/service.yaml
```

### Tests et déploiement
```bash
helm template ./guestbook-chart
helm install guestbook ./guestbook-chart
kubectl get all
helm upgrade guestbook ./guestbook-chart
helm uninstall guestbook
```

---

## 🗄️ Partie 5 : Ajout de Redis avec Helm

### Ajout repository Bitnami
```bash
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update
```

### Déploiement Redis
```bash
helm install redis bitnami/redis
```

### Vérification Redis
```bash
kubectl get all -l app.kubernetes.io/name=redis
kubectl logs -l app.kubernetes.io/name=redis
```

### Modification du guestbook pour Redis
```bash
vi values.yaml
```

### Redéploiement avec connexion Redis
```bash
helm upgrade guestbook ./guestbook-chart
```

### Test de persistance
```bash
kubectl port-forward service/guestbook-service 8080:80
kubectl delete pod -l app=guestbook
kubectl get pods
```

### Nettoyage Redis (pour test)
```bash
helm uninstall redis
kubectl get pods
```

### Remise en place Redis
```bash
helm install redis bitnami/redis
```

---

## ❤️‍🩹 Partie 6 : Probes de santé

### Ajout des probes dans deployment
```bash
vi templates/deployment.yaml
```

### Test sans Redis
```bash
helm uninstall redis
helm upgrade guestbook ./guestbook-chart
kubectl get pods
kubectl describe pod -l app=guestbook
```

### Observation du comportement
```bash
kubectl get events --sort-by=.metadata.creationTimestamp
kubectl logs -l app=guestbook
```

### Test d'accès (doit échouer)
```bash
kubectl port-forward service/guestbook-service 8080:80
curl http://localhost:8080/healthz
```

### Remise en place Redis
```bash
helm install redis bitnami/redis
kubectl get pods
kubectl describe pod -l app=guestbook
```

### Vérification récupération automatique
```bash
kubectl get pods -w
curl http://localhost:8080/healthz
```

### Commandes de diagnostic
```bash
kubectl get events
kubectl describe pod nom-du-pod
kubectl logs nom-du-pod
```

---

## 📈 Partie 7 : Horizontal Pod Autoscaler (HPA)

### Activation metrics server
```bash
minikube addons enable metrics-server
kubectl get pods -n kube-system | grep metrics
```

### Vérification que metrics server fonctionne
```bash
kubectl top nodes
kubectl top pods
```

### Ajout des resource requests dans values.yaml
```bash
vi guestbook-chart/values.yaml
# Ajouter:
# resources:
#   requests:
#     cpu: 100m
#     memory: 128Mi
#   limits:
#     cpu: 500m
#     memory: 512Mi
```

### Mise à jour du deployment avec resources
```bash
helm upgrade guestbook ./guestbook-chart
```

### Création et déploiement HPA
```bash
kubectl apply -f hpa.yaml
kubectl get hpa
```

### Installation et test k6
```bash
wget https://github.com/grafana/k6/releases/download/v1.3.0/k6-v1.3.0-linux-amd64.tar.gz
tar -xzf k6-v1.3.0-linux-amd64.tar.gz
cp k6-v1.3.0-linux-amd64/k6 .
chmod +x k6
```

### Tests de charge
```bash
# Terminal 1: Port-forward
kubectl port-forward service/guestbook-guestbook-chart 9080:80

# Terminal 2: Surveillance HPA
kubectl get hpa -w

# Terminal 3: Test de charge
./k6 run stress-test.js
```

### Observation du scaling
```bash
kubectl get pods -l app.kubernetes.io/name=guestbook-chart
kubectl top pods
kubectl get hpa
```

### Vérification scale down
```bash
# Attendre quelques minutes après arrêt du test
kubectl get hpa
kubectl get pods -l app.kubernetes.io/name=guestbook-chart
```

