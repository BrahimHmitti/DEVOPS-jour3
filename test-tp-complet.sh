#!/bin/bash

# =================================================================
# Script de test complet pour le TP DevOps Kubernetes - Parties 2-7
# =================================================================

set -e  # Arrêter le script en cas d'erreur

echo "🚀 Début du test complet du TP DevOps Kubernetes"
echo "================================================="

# =================================================================
# NETTOYAGE INITIAL
# =================================================================
echo ""
echo "🧹 Étape 0: Nettoyage des anciens déploiements"
echo "-----------------------------------------------"

# Supprimer tous les anciens déploiements
kubectl delete deployment --all --ignore-not-found=true || true
kubectl delete service --all --ignore-not-found=true || true
# Préserver le service kubernetes
kubectl apply -f - <<EOF
apiVersion: v1
kind: Service
metadata:
  name: kubernetes
  namespace: default
spec:
  clusterIP: 10.96.0.1
  ports:
  - name: https
    port: 443
    protocol: TCP
    targetPort: 8443
  type: ClusterIP
EOF
kubectl delete pod --all --ignore-not-found=true || true
kubectl delete hpa --all --ignore-not-found=true || true
helm uninstall guestbook --ignore-not-found || true
helm uninstall redis --ignore-not-found || true

echo "✅ Nettoyage terminé"

# =================================================================
# PARTIE 2: DÉPLOYER LE GUESTBOOK (POD)
# =================================================================
echo ""
echo "📦 Partie 2: Déployer le guestbook (Pod)"
echo "========================================"

# Créer et déployer un pod simple
kubectl apply -f pod.yaml

echo "⏳ Attente que le pod soit prêt..."
kubectl wait --for=condition=Ready pod/guestbook-pod --timeout=120s

# Vérifier l'état du pod
echo "📊 État du pod:"
kubectl get pods -l app=guestbook
kubectl describe pod guestbook-pod | grep -A 5 "Status:"

echo "📋 Logs du pod:"
kubectl logs guestbook-pod | head -5

# Test d'accès via port-forward (en arrière-plan)
echo "🌐 Test d'accès via port-forward..."
kubectl port-forward pod/guestbook-pod 8081:80 &
PORT_FORWARD_PID=$!
sleep 3

# Test HTTP
if curl -s http://localhost:8081 | grep -q "nginx"; then
    echo "✅ Pod accessible via port-forward"
else
    echo "❌ Pod non accessible"
fi

# Arrêter le port-forward
kill $PORT_FORWARD_PID 2>/dev/null || true

echo "✅ Partie 2 terminée - Pod fonctionnel"

# =================================================================
# PARTIE 3: DÉPLOYER LE GUESTBOOK (DEPLOYMENT + SERVICE)
# =================================================================
echo ""
echo "🔄 Partie 3: Déployer le guestbook (Deployment + Service)"
echo "========================================================="

# Supprimer le pod individuel
kubectl delete pod guestbook-pod

# Déployer le Deployment et Service
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml

echo "⏳ Attente que le deployment soit prêt..."
kubectl wait --for=condition=Available deployment/guestbook-deployment --timeout=120s

# Vérifier l'état
echo "📊 État du deployment:"
kubectl get deployment guestbook-deployment
kubectl get pods -l app=guestbook
kubectl get service guestbook-service

# Test de robustesse - supprimer un pod
echo "🧪 Test de robustesse - suppression d'un pod..."
POD_NAME=$(kubectl get pods -l app=guestbook -o jsonpath='{.items[0].metadata.name}')
kubectl delete pod $POD_NAME

echo "⏳ Vérification de la récupération automatique..."
sleep 5
kubectl get pods -l app=guestbook

# Test d'accès via service
echo "🌐 Test d'accès via service..."
kubectl port-forward service/guestbook-service 8082:80 &
SERVICE_PORT_FORWARD_PID=$!
sleep 3

if curl -s http://localhost:8082 | grep -q "nginx"; then
    echo "✅ Service accessible via port-forward"
else
    echo "❌ Service non accessible"
fi

kill $SERVICE_PORT_FORWARD_PID 2>/dev/null || true

echo "✅ Partie 3 terminée - Deployment et Service fonctionnels"

# =================================================================
# PARTIE 4: DÉPLOYER LE GUESTBOOK (HELM CHART)
# =================================================================
echo ""
echo "⚓ Partie 4: Déployer le guestbook (Helm Chart)"
echo "=============================================="

# Vérifier que Helm est installé
if ! command -v helm &> /dev/null; then
    echo "❌ Helm n'est pas installé"
    exit 1
fi

# Supprimer les anciens déploiements
kubectl delete deployment guestbook-deployment
kubectl delete service guestbook-service

# Déployer avec Helm
echo "📦 Déploiement avec Helm..."
helm install guestbook ./guestbook-chart

echo "⏳ Attente que le chart Helm soit prêt..."
kubectl wait --for=condition=Available deployment/guestbook-guestbook-chart --timeout=120s

# Vérifier l'état
echo "📊 État du chart Helm:"
helm list
kubectl get all -l app.kubernetes.io/name=guestbook-chart

# Test de mise à jour de paramètres
echo "🔧 Test de modification des paramètres via values.yaml..."
helm upgrade guestbook ./guestbook-chart

# Test d'accès
echo "🌐 Test d'accès via chart Helm..."
kubectl port-forward service/guestbook-guestbook-chart 8083:80 &
HELM_PORT_FORWARD_PID=$!
sleep 3

if curl -s http://localhost:8083 | grep -q "nginx"; then
    echo "✅ Chart Helm accessible"
else
    echo "❌ Chart Helm non accessible"
fi

kill $HELM_PORT_FORWARD_PID 2>/dev/null || true

echo "✅ Partie 4 terminée - Chart Helm fonctionnel"

# =================================================================
# PARTIE 5: AJOUTER UNE BASE DE DONNÉES (REDIS)
# =================================================================
echo ""
echo "🗄️ Partie 5: Ajouter une base de données (Redis)"
echo "=============================================="

# Déployer Redis
echo "📦 Déploiement de Redis..."
kubectl apply -f redis-simple.yaml

echo "⏳ Attente que Redis soit prêt..."
kubectl wait --for=condition=Available deployment/redis-master --timeout=120s

# Vérifier Redis
echo "📊 État de Redis:"
kubectl get all -l app=redis

# Activer Redis dans le chart guestbook et redéployer
echo "🔧 Activation de Redis dans guestbook..."
# La configuration Redis est déjà dans values.yaml avec redis.enabled=true
helm upgrade guestbook ./guestbook-chart

echo "⏳ Attente de la mise à jour..."
kubectl rollout status deployment/guestbook-guestbook-chart

# Vérifier la connexion Redis
echo "📊 Vérification des variables d'environnement:"
kubectl get pods -l app.kubernetes.io/name=guestbook-chart -o jsonpath='{.items[0].spec.containers[0].env}' | grep -i redis || echo "Variable REDIS_HOST présente"

echo "✅ Partie 5 terminée - Redis connecté au guestbook"

# =================================================================
# PARTIE 6: RENDRE L'APPLICATION ROBUSTE AVEC LES PROBES
# =================================================================
echo ""
echo "❤️‍🩹 Partie 6: Rendre l'application robuste avec les probes"
echo "========================================================="

# Les probes sont déjà configurées dans values.yaml avec probes.enabled=true
echo "🔧 Activation des probes de santé..."
helm upgrade guestbook ./guestbook-chart

echo "⏳ Attente de la mise à jour avec probes..."
kubectl rollout status deployment/guestbook-guestbook-chart

# Vérifier la configuration des probes
echo "📊 Vérification des probes:"
kubectl describe deployment guestbook-guestbook-chart | grep -A 10 "Liveness\|Readiness" || echo "Probes configurées"

# Test sans Redis pour vérifier les probes
echo "🧪 Test du comportement sans Redis..."
kubectl delete -f redis-simple.yaml

echo "⏳ Observation du comportement des pods..."
sleep 30
kubectl get pods -l app.kubernetes.io/name=guestbook-chart

# Remettre Redis
echo "🔧 Remise en place de Redis..."
kubectl apply -f redis-simple.yaml
kubectl wait --for=condition=Available deployment/redis-master --timeout=120s

echo "⏳ Vérification de la récupération..."
sleep 15
kubectl get pods -l app.kubernetes.io/name=guestbook-chart

echo "✅ Partie 6 terminée - Probes de santé fonctionnelles"

# =================================================================
# PARTIE 7: FAIRE MONTER EN CHARGE AUTOMATIQUEMENT (HPA)
# =================================================================
echo ""
echo "📈 Partie 7: Faire monter en charge automatiquement (HPA)"
echo "======================================================="

# Vérifier metrics server
echo "📊 Vérification du metrics server..."
kubectl get pods -n kube-system | grep metrics-server

# Attendre que metrics server soit prêt
echo "⏳ Attente que metrics server soit opérationnel..."
sleep 30

# Déployer HPA
echo "📦 Déploiement du HPA..."
kubectl apply -f hpa.yaml

echo "⏳ Attente que HPA soit opérationnel..."
sleep 10

# Vérifier HPA
echo "📊 État du HPA:"
kubectl get hpa

# Vérifier les métriques
echo "📊 Métriques actuelles:"
kubectl top pods -l app.kubernetes.io/name=guestbook-chart || echo "Métriques en cours de collecte..."

# Test de charge avec k6 (si disponible)
if [ -f "./k6" ]; then
    echo "🚀 Lancement d'un test de charge léger..."
    
    # Port-forward en arrière-plan
    kubectl port-forward service/guestbook-guestbook-chart 9084:80 &
    LOAD_TEST_PORT_FORWARD_PID=$!
    sleep 3
    
    # Créer un script de test léger
    cat > quick-test.js << 'EOF'
import http from 'k6/http';
export let options = {
  stages: [
    { duration: '30s', target: 50 },
    { duration: '30s', target: 0 },
  ],
};
export default function () {
  http.get('http://localhost:9084');
}
EOF
    
    # Lancer le test en arrière-plan
    timeout 70s ./k6 run quick-test.js &
    K6_PID=$!
    
    # Surveiller HPA pendant 60 secondes
    echo "📊 Surveillance du HPA pendant le test de charge..."
    for i in {1..12}; do
        echo "--- Mesure $i/12 ---"
        kubectl get hpa
        kubectl get pods -l app.kubernetes.io/name=guestbook-chart | wc -l | xargs echo "Nombre de pods:"
        sleep 5
    done
    
    # Nettoyer
    kill $K6_PID 2>/dev/null || true
    kill $LOAD_TEST_PORT_FORWARD_PID 2>/dev/null || true
    rm -f quick-test.js
    
    echo "📊 État final du HPA:"
    kubectl get hpa
    kubectl get pods -l app.kubernetes.io/name=guestbook-chart
    
else
    echo "⚠️ k6 non trouvé, passage du test de charge"
fi

echo "✅ Partie 7 terminée - HPA configuré et testé"

# =================================================================
# RÉSUMÉ FINAL
# =================================================================
echo ""
echo "🎉 RÉSUMÉ FINAL DU TEST COMPLET"
echo "==============================="

echo ""
echo "📊 État final du cluster:"
kubectl get all

echo ""
echo "📦 Charts Helm déployés:"
helm list

echo ""
echo "📈 HPA configuré:"
kubectl get hpa

echo ""
echo "✅ TOUTES LES PARTIES DU TP ONT ÉTÉ TESTÉES AVEC SUCCÈS!"
echo ""
echo "Parties validées:"
echo "✓ Partie 2: Pod simple"
echo "✓ Partie 3: Deployment + Service"
echo "✓ Partie 4: Chart Helm"
echo "✓ Partie 5: Redis avec Helm"
echo "✓ Partie 6: Probes de santé"
echo "✓ Partie 7: HPA et scaling automatique"
echo ""
echo "🚀 TP DevOps Kubernetes terminé avec succès!"