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

## 🤔 **Question 3 : Workers système vs namespaces**

### **Ma question :**
> "Les PID 1-29 sont des workers système comme kube-system ?"

### **Résultat trouvé :**
❌ **Confusion totale !** Ce sont 2 choses complètement différentes :
- **PID 1-29** = Processus **DANS** le conteneur nginx
- **kube-system** = Namespace Kubernetes qui contient d'**AUTRES pods** (DNS, API, etc.)
- **Aucun lien** entre les deux !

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

## 🤔 **Question 6 : Commande `ps` non disponible**

### **Ma question :**
> "Pourquoi `kubectl exec guestbook-pod -- ps aux` ne marche pas ?"

### **Résultat trouvé :**
✅ **Image nginx minimaliste :**
- L'image **nginx** ne contient que le strict nécessaire
- **Pas d'outils de debug** comme `ps`, `top`, etc.
- **Alternative :** Utiliser `kubectl logs`, `kubectl describe` ou installer temporairement

---

## 🤔 **Question 7 : Logs d'accès web**

### **Ma question :**
> "Que signifient ces logs quand j'accède au site ?"

### **Résultat trouvé :**
✅ **Preuve que tout fonctionne !**
```bash
127.0.0.1 - - [01/Oct/2025:12:54:41 +0000] "GET / HTTP/1.1" 200 615
```
- **127.0.0.1** = Ton PC (localhost)
- **GET /** = Page d'accueil demandée
- **200** = Succès HTTP ✅
- **615 bytes** = Taille de la réponse nginx

---

## 📋 **Synthèse des apprentissages :**

### ✅ **Concepts maîtrisés :**
1. **Hiérarchie Kubernetes** : Cluster → Nodes → Namespaces → Pods → Containers
2. **Workers nginx** : Processus internes optimisés (1 par CPU)
3. **Namespaces** : Espaces logiques pour organiser les ressources
4. **Réservation vs Utilisation** : nginx crée des workers mais n'utilise CPU que si nécessaire
5. **Images minimalistes** : Contiennent uniquement l'essentiel
6. **Monitoring** : kubectl logs/describe pour surveiller les applications

### 🎯 **Erreurs corrigées :**
- Workers nginx ≠ composants Kubernetes
- PID conteneur ≠ namespaces Kubernetes  
- 16 workers ≠ 16 CPU utilisés à 100%
- Processus internes ≠ services système

**Tu maîtrises maintenant parfaitement les bases de Kubernetes !** 🚀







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

