J'ai découvert comment get les resources des clusters
aussi on a vu que les namesspace implimenté par défaut,
kube-node-lease : namespace pour la communication entre nodes
kube-system : services système (DNS, réseau)
kube-public : accessible à tous
default : le namespace ou on va travailler
Vous savez lister les ressources principales du cluster
 Vous savez afficher les détails d'un nœud ou d'un pod
 Vous savez trouver le contexte courant et les namespaces



J'ai découvert comment get les resources des clusters
aussi on a vu que les namesspace implimenté par défaut,
kube-node-lease : namespace pour la communication entre nodes
kube-system : services système (DNS, réseau)
kube-public : accessible à tous
default : le namespace ou on va travailler

## Commandes essentielles maîtrisées

### ✅ Lister les ressources principales du cluster
```bash
kubectl get all                    # Toutes les ressources du namespace actuel
kubectl get pods                   # Tous les pods
kubectl get nodes                  # Tous les nœuds
kubectl get namespaces             # Tous les namespaces
```

### ✅ Afficher les détails d'un nœud ou d'un pod
```bash
kubectl describe node minikube     # Détails complets du nœud
kubectl describe pod nom-du-pod    # Détails complets d'un pod
```

### ✅ Trouver le contexte courant et les namespaces
```bash
kubectl config current-context     # Contexte actuel
kubectl get namespaces             # Liste des namespaces
```

## Analyse du nœud minikube (kubectl describe node minikube)

### 📊 État de santé du cluster
- **MemoryPressure:** False ✅ (Assez de mémoire)
- **DiskPressure:** False ✅ (Assez d'espace disque)
- **PIDPressure:** False ✅ (Assez de processus)
- **Ready:** True ✅ (Nœud prêt)

### 💾 Capacités de mon PC
- **CPU:** 16 cœurs
- **Memory:** ~7.6 Go de RAM
- **Pods max:** 110 pods

### 🖥️ Informations système détectées
- **OS:** Ubuntu 22.04.5 LTS
- **Kernel:** WSL2 détecté automatiquement
- **Container Runtime:** Docker 28.4.0
- **Kubelet Version:** v1.34.0

### 🚀 Composants système en fonctionnement (7 pods)
1. **coredns** - DNS interne du cluster
2. **etcd** - Base de données qui stocke l'état du cluster
3. **kube-apiserver** - API qui reçoit mes commandes kubectl
4. **kube-controller-manager** - Gère deployments, services, etc.
5. **kube-scheduler** - Décide où placer les nouveaux pods
6. **kube-proxy** - Gère le réseau entre pods
7. **storage-provisioner** - Gère le stockage persistent

### 📊 Utilisation actuelle des ressources
- **CPU utilisé:** 750m (4%) sur 16 cœurs disponibles
- **Mémoire utilisée:** 170Mi (2%) sur ~7.6Go disponibles
- **96% de CPU et 98% de mémoire encore libres** ✅

## Vérifications réussies
- [x] Je sais lister les ressources principales avec `kubectl get all`
- [x] Je sais voir les détails avec `kubectl describe node minikube`
- [x] Je connais mon contexte actuel avec `kubectl config current-context`
- [x] Je peux lister les namespaces avec `kubectl get namespaces`
- [x] J'ai analysé l'état complet de mon cluster (santé, capacités, composants)

**Mon cluster est en parfaite santé et prêt pour déployer des applications !** 🚀


### Réussites :
- Pod créé et fonctionnel avec nginx
- Maîtrise des commandes : apply, get, describe, logs
- Résolution d'un problème d'image Docker
- Pod en état "Running" avec logs normaux

### Image utilisée :
- `nginx` au lieu de `gcr.io/google-samples/gb-frontend:v4` car indisponsable
- 16 worker processes détectés (correspond à mes 16 CPU)





# 📚 Résumé de toutes tes questions et découvertes

## 🤔 **Question 1 : Hiérarchie Kubernetes**

### **Ma question :**
> "Est-ce que la hiérarchie est worker → pod → node → namespace → cluster ?"

### **Résultat trouvé :**
❌ **Incorrect !** La vraie hiérarchie est :
```
CLUSTER (plus grand)
├── NODES (serveurs physiques/virtuels)
│   ├── NAMESPACES (départements logiques)  
│   │   ├── PODS (unités de déploiement)
│   │   │   └── CONTAINERS (applications)
│   │   │       └── WORKER PROCESSES (processus internes)
```

**Les worker processes nginx ne font PAS partie de la hiérarchie Kubernetes !**



## 🤔 **Question 2 : PID et workers nginx**

### **Ma question :**
> "Pourquoi on commence au worker 30 ? Et pourquoi 16 workers correspondent aux 16 CPU ?"

### **Résultat trouvé :**
✅ **Explications :**
- **PID 1-29** = Processus système du conteneur (init, scripts, cleanup)
- **PID 30-45** = 16 nginx workers (1 par CPU pour optimiser les performances)
- **nginx** détecte automatiquement le nombre de CPU et crée 1 worker par CPU
- **Calcul :** 45 - 30 + 1 = 16 workers

---

## 🤔 **Question 4 : Règle "1 worker par CPU"**

### **Ma question :**
> "Est-ce que tous les processus PID 1-29 suivent aussi la règle '1 worker par CPU' ?"

### **Résultat trouvé :**
❌ **Non !** Seuls les **nginx workers** (PID 30-45) suivent cette règle.
- **PID 1-29** = Processus système variés (pas liés aux CPU)
- **Règle "1 worker par CPU"** = spécifique à nginx, pas à tous les processus !

---

## 🤔 **Question 5 : Réservation vs Utilisation CPU**

### **Ma question :**
> "Si nginx utilise déjà les 16 CPU, comment déployer un autre nginx ?"

### **Résultat trouvé :**
🎯 **Confusion entre réservation et utilisation !**

### **Réservation ≠ Utilisation :**
- **nginx crée 16 workers** mais ne **consomme pas** 16 CPU !
- **Workers = threads en attente**, pas utilisation active
- **Utilisation réelle :** seulement 4% des CPU (750m/16000m)

### **Time-sharing :**
```
16 CPU physiques peuvent héberger :
├── nginx-1: 16 workers (dorment la plupart du temps)
├── nginx-2: 16 workers (dorment la plupart du temps)
├── nginx-3: 16 workers (dorment la plupart du temps)
└── Il reste encore ~90% de CPU libre !
```


---









## ✅ Étape 3 terminée : Deployment + Service

### Concepts clés :
- **Deployment** : 3 replicas + auto-réparation + rolling updates
- **Service** : Load balancer interne (`app: guestbook` selector)
- **Labels** : Lien Service ↔ Pods via `app: guestbook`

### Architecture :
```
Service (guestbook-service) → 3 Pods nginx
```

### Commandes maîtrisées :
```bash
kubectl apply -f deployment.yaml / service.yaml
kubectl get deployments / kubectl describe deployment
kubectl port-forward service/guestbook-service 8080:80
kubectl scale deployment guestbook-deployment --replicas=X
```

### Tests réussis :
- [x] Auto-réparation (pod supprimé → recréé)
- [x] Scaling (3→5→3 replicas)
- [x] Rolling update (nginx:latest → nginx:1.25)
- [x] Debugging (mauvais label → réparé)

**Application robuste et scalable déployée !** 🚀

## ✅ Partie 4 : Déploiement avec Helm Chart

### Concepts clés :
- **Helm** : Gestionnaire de packages Kubernetes (comme npm/pip pour K8s)
- **Chart** : Package Helm contenant templates + configuration
- **Templates** : Manifests Kubernetes avec variables `{{ .Values.* }}`
- **Values.yaml** : Fichier de configuration central

### Structure chart créée :
```
guestbook-chart/
├── Chart.yaml          # Métadonnées du chart
├── values.yaml         # Configuration par défaut
└── templates/
    ├── deployment.yaml # Template avec variables
    └── service.yaml    # Template avec variables
```

### Variables utilisées :
```yaml
replicaCount: 3
image:
  repository: nginx
  tag: latest
service:
  port: 80
```

### Commandes maîtrisées :
```bash
helm create guestbook-chart
helm template ./guestbook-chart
helm install guestbook ./guestbook-chart
helm upgrade guestbook ./guestbook-chart
helm uninstall guestbook
```

### Avantages Helm découverts :
- [x] Paramétrage facile via values.yaml
- [x] Templating avec Go templates
- [x] Gestion de versions
- [x] Installation/mise à jour simplifiée

**Déploiement Helm maîtrisé !** 📦

## ✅ Partie 5 : Ajout de Redis avec Helm

### Concepts clés :
- **Chart officiel Bitnami** : Redis prêt à l'emploi
- **Repository Helm** : Catalogue de charts publics
- **Service Redis** : `redis-master` par défaut
- **Variable d'environnement** : REDIS_HOST pour connecter l'app

### Repository ajouté :
```bash
helm repo add bitnami https://charts.bitnami.com/bitnami
```

### Redis déployé :
```bash
helm install redis bitnami/redis
```

### Connexion guestbook-Redis :
```yaml
env:
- name: REDIS_HOST
  value: "redis-master"
```

### Tests de persistance :
- [x] Message ajouté dans l'interface
- [x] Pod guestbook redémarré
- [x] Message toujours présent après redémarrage

**Persistance Redis fonctionnelle !** 🗄️

## ✅ Partie 6 : Probes de santé

### Types de probes maîtrisées :
- **Liveness probe** : Redémarre le pod si app "morte"
- **Readiness probe** : Retire du trafic si app "pas prête"
- **Startup probe** : Vérifie démarrage lent

### Configuration ajoutée :
```yaml
livenessProbe:
  httpGet:
    path: /healthz
    port: 3000
readinessProbe:
  httpGet:
    path: /healthz
    port: 3000
```

### Comportements observés :
- Sans Redis : Pod "Not Ready" (probe /healthz retourne 500)
- Avec Redis : Pod "Ready" (probe /healthz retourne 200)
- Auto-récupération quand Redis revient

### Commandes de diagnostic :
```bash
kubectl get events
kubectl describe pod nom-pod
```

**Application auto-réparante avec probes !** ❤️‍🩹

## ✅ Partie 7 : Horizontal Pod Autoscaler (HPA)

### Concepts clés :
- **HPA** : Scaling automatique basé sur les métriques CPU/mémoire
- **Metrics Server** : Composant requis pour collecter les métriques
- **Resource requests** : Obligatoires pour que HPA puisse calculer les pourcentages
- **Seuils et comportements** : Configuration fine du scaling up/down

### Prérequis activés :
```bash
minikube addons enable metrics-server
```

### Configuration HPA :
```yaml
minReplicas: 2
maxReplicas: 10
targetCPUUtilization: 50%
```

### Resource requests ajoutées :
```yaml
resources:
  requests:
    cpu: 100m
    memory: 128Mi
  limits:
    cpu: 500m
    memory: 512Mi
```

### Tests de charge réalisés :
- **k6** installé et configuré
- **Scripts de test** : load-test.js et stress-test.js
- **Charge générée** : 200 utilisateurs virtuels simultanés

### Résultats observés :
- [x] **Scale up** : 2 → 10 pods lors de la charge (CPU 271%)
- [x] **Auto-détection** : HPA réagit automatiquement
- [x] **Performance maintenue** : Distribution de charge sur 10 pods
- [x] **Seuils respectés** : CPU au-dessus de 50% déclenche le scaling

### Commandes de surveillance :
```bash
kubectl get hpa -w
kubectl top pods
k6 run stress-test.js
```

**Scaling automatique maîtrisé !** 📈



### 📋 Scripts de test créés
- **`test-tp-complet.sh`** : Test automatique complet des parties 2-7
- **`commandes-essentielles.sh`** : Résumé des commandes par partie
- **`verifier-etat.sh`** : Vérification rapide de l'état du TP
- **`README-scripts.md`** : Documentation complète des scripts

### ✅ Toutes les parties maîtrisées

#### **Partie 2 - Pod simple** 📦
- Pod nginx déployé et accessible
- Port-forward fonctionnel
- Logs consultables

#### **Partie 3 - Deployment + Service** 🔄
- 3 replicas avec auto-réparation
- Service avec load balancing
- Rolling updates testés

#### **Partie 4 - Chart Helm** ⚓
- Templates configurables
- Variables dans values.yaml
- Déploiement et mise à jour via Helm

#### **Partie 5 - Redis avec Helm** 🗄️
- Redis déployé et connecté
- Variable d'environnement REDIS_HOST
- Persistance testée

#### **Partie 6 - Probes de santé** ❤️‍🩹
- Liveness et Readiness probes
- Auto-récupération testée
- Comportement sans Redis validé

#### **Partie 7 - HPA (Scaling automatique)** 📈
- Metrics server activé
- Resource requests configurées
- HPA avec seuil 50% CPU
- Tests de charge avec k6
- Scaling 2→10→2 pods validé

#### **Partie 8 - External Secrets Operator ** 🔐
- ESO installé avec Helm dans namespace `external-secrets-system`
- SecretStore configuré avec provider Kubernetes
- RBAC configuré pour accès aux secrets
- ExternalSecret synchronise automatiquement les secrets Redis
- Refresh interval de 30 secondes
- Template personnalisé pour transformation des données

#### **Partie 9 - Blue-Green Deployment ** 🔄
- Deux versions parallèles : blue (nginx:1.20) et green (nginx:1.21)
- Service unique commutant entre les versions
- Script `blue-green-switch.sh` pour gestion automatique
- Basculement instantané sans downtime
- Validation des pods avant basculement
- Rollback possible vers version précédente

#### **Partie 10 - Kubeshark ** 🦈
- Installé avec Helm dans namespace `kubeshark`
- Interface web sur port 8899
- Capture en temps réel du trafic réseau
- Analyse des protocoles (HTTP, DNS, Redis)
- Visualisation des flux inter-services
- Script `kubeshark-manager.sh` pour gestion

### 🛠️ Commandes de test rapide
```bash
# Vérifier l'état
./verifier-etat.sh

# Lancer le test complet (parties 2-7)
./test-tp-complet.sh

# Tests des parties optionnelles
./blue-green-switch.sh status        # État Blue-Green
./kubeshark-manager.sh status        # État Kubeshark
./test-kubeshark.sh                  # Test complet avec observation

# Voir toutes les commandes
./commandes-essentielles.sh
```

### 🎯 Nouvelles compétences acquises 

#### **External Secrets Operator**
```bash
# Installation et gestion
helm repo add external-secrets https://charts.external-secrets.io
helm install external-secrets external-secrets/external-secrets -n external-secrets-system --create-namespace

# Vérification
kubectl get externalsecret
kubectl get secretstore
kubectl get secret redis-credentials -o yaml
```

#### **Blue-Green Deployment**
```bash
# Gestion des versions
./blue-green-switch.sh deploy-blue     # Déployer version blue
./blue-green-switch.sh deploy-green    # Déployer version green
./blue-green-switch.sh blue            # Basculer vers blue
./blue-green-switch.sh green           # Basculer vers green
./blue-green-switch.sh status          # Voir l'état

# Vérification manuelle
kubectl get deployments -l deployment-strategy=blue-green
kubectl get service guestbook-bluegreen -o jsonpath='{.spec.selector.version}'
```

#### **Kubeshark - Observation réseau**
```bash
# Gestion de l'interface
./kubeshark-manager.sh start           # Démarrer (port 8899)
./kubeshark-manager.sh stop            # Arrêter
./kubeshark-manager.sh status          # État

# Test avec génération de trafic
./test-kubeshark.sh                    # Test complet automatique

# Port-forward manuel
kubectl port-forward -n kubeshark service/kubeshark-front 8899:80
```



