# 🚀 Scripts de Test TP DevOps Kubernetes

Ce dossier contient des scripts pour tester automatiquement toutes les parties du TP DevOps Kubernetes.

## 📁 Fichiers créés

### 📋 Scripts principaux

- **`test-tp-complet.sh`** - Script complet qui exécute automatiquement toutes les parties du TP
- **`commandes-essentielles.sh`** - Affiche toutes les commandes importantes organisées par partie

### 🔧 Fichiers de configuration

- **`guestbook-chart/`** - Chart Helm complet avec templates configurables
- **`hpa.yaml`** - Configuration du Horizontal Pod Autoscaler
- **`redis-simple.yaml`** - Déploiement Redis simple
- **`load-test.js`** - Script k6 pour test de charge normal
- **`stress-test.js`** - Script k6 pour test de charge intensive
- **`k6`** - Binaire k6 pour les tests de charge

### 📚 Documentation

- **`apprentissage.md`** - Documentation complète des apprentissages
- **`how-to-start.md`** - Guide détaillé des commandes par partie

## 🎯 Utilisation

### Test complet automatique

```bash
# Exécuter le test complet (toutes les parties 2-7)
./test-tp-complet.sh
```

Ce script :
1. 🧹 Nettoie les anciens déploiements
2. 📦 Teste la partie 2 (Pod simple)
3. 🔄 Teste la partie 3 (Deployment + Service)
4. ⚓ Teste la partie 4 (Chart Helm)
5. 🗄️ Teste la partie 5 (Redis)
6. ❤️‍🩹 Teste la partie 6 (Probes de santé)
7. 📈 Teste la partie 7 (HPA et scaling)

### Voir les commandes essentielles

```bash
# Afficher le résumé des commandes par partie
./commandes-essentielles.sh
```

### Tests manuels par partie

```bash
# Partie 2: Pod simple
kubectl apply -f pod.yaml
kubectl port-forward pod/guestbook-pod 8081:80

# Partie 3: Deployment + Service
kubectl apply -f deployment.yaml service.yaml
kubectl port-forward service/guestbook-service 8082:80

# Partie 4: Chart Helm
helm install guestbook ./guestbook-chart
kubectl port-forward service/guestbook-guestbook-chart 8083:80

# Partie 5: Redis
kubectl apply -f redis-simple.yaml
helm upgrade guestbook ./guestbook-chart

# Partie 6: Probes
# (Configurées automatiquement dans le chart)
kubectl describe deployment guestbook-guestbook-chart

# Partie 7: HPA
kubectl apply -f hpa.yaml
./k6 run stress-test.js
kubectl get hpa -w
```

## ✅ Vérifications attendues

Après exécution du script complet, vous devriez voir :

- ✅ **Partie 2** : Pod en état "Running" et accessible
- ✅ **Partie 3** : Deployment avec 3 replicas et service fonctionnel
- ✅ **Partie 4** : Chart Helm déployé et paramétrable
- ✅ **Partie 5** : Redis connecté au guestbook
- ✅ **Partie 6** : Probes configurées et fonctionnelles
- ✅ **Partie 7** : HPA opérationnel avec scaling automatique

## 🛠️ Prérequis

- Minikube démarré avec metrics-server activé
- Helm installé
- kubectl configuré
- Tous les fichiers YAML présents dans le dossier

## 🔍 Débogage

```bash
# Voir l'état général
kubectl get all

# Voir les événements récents
kubectl get events --sort-by=.metadata.creationTimestamp

# Voir les logs d'un pod
kubectl logs <nom-du-pod>

# Voir les métriques
kubectl top pods
kubectl top nodes
```

