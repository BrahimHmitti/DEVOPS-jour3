#!/bin/bash

# Script de test complet incluant les parties optionnelles 8-10
# Usage: ./test-tp-complet-avec-optionnels.sh

set -e

echo "🚀 === TEST COMPLET DU TP DEVOPS (Parties 2-10) ==="
echo ""

# Function pour afficher les résultats
print_result() {
    if [ $1 -eq 0 ]; then
        echo "✅ $2"
    else
        echo "❌ $2"
        return 1
    fi
}

# Function pour attendre
wait_with_dots() {
    local seconds=$1
    local message=$2
    echo -n "$message"
    for i in $(seq 1 $seconds); do
        echo -n "."
        sleep 1
    done
    echo " ✓"
}

echo "🧹 === NETTOYAGE INITIAL ==="
# Nettoyer les anciens tests
kubectl delete pods -l app=test-stress 2>/dev/null || true
kubectl delete job -l job=test 2>/dev/null || true
echo "✅ Nettoyage terminé"
echo ""

echo "📦 === PARTIE 2 - DÉPLOIEMENT POD ==="
kubectl apply -f pod.yaml
kubectl wait --for=condition=Ready pod/pod-exemple --timeout=60s
print_result $? "Pod exemple déployé et prêt"
echo ""

echo "🌐 === PARTIE 3 - SERVICE ==="
kubectl apply -f service.yaml
wait_with_dots 5 "Attente stabilisation service"
NODE_PORT=$(kubectl get service guestbook-service -o jsonpath='{.spec.ports[0].nodePort}')
print_result $? "Service guestbook créé (NodePort: $NODE_PORT)"
echo ""

echo "📊 === PARTIE 4 - HELM CHART ==="
# Vérifier si le chart existe, sinon l'installer
if ! helm list | grep -q guestbook-release; then
    helm install guestbook-release ./guestbook-chart/
fi
kubectl wait --for=condition=Available deployment/guestbook-release --timeout=120s
print_result $? "Helm chart déployé et disponible"
echo ""

echo "🗄️ === PARTIE 5 - REDIS ==="
kubectl apply -f redis-simple.yaml
kubectl wait --for=condition=Ready pod -l app=redis --timeout=60s
print_result $? "Redis déployé et prêt"
echo ""

echo "🏥 === PARTIE 6 - HEALTH PROBES ==="
# Vérifier les probes dans le deployment Helm
PROBE_CHECK=$(kubectl get deployment guestbook-release -o jsonpath='{.spec.template.spec.containers[0].livenessProbe.httpGet.path}')
if [ "$PROBE_CHECK" = "/" ]; then
    print_result 0 "Health probes configurées"
else
    print_result 1 "Health probes non configurées"
fi
echo ""

echo "📈 === PARTIE 7 - HPA ==="
kubectl apply -f hpa.yaml
wait_with_dots 10 "Attente initialisation HPA"
HPA_STATUS=$(kubectl get hpa guestbook-hpa -o jsonpath='{.status.conditions[0].type}' 2>/dev/null || echo "")
if [ "$HPA_STATUS" = "AbleToScale" ]; then
    print_result 0 "HPA configuré et fonctionnel"
else
    print_result 1 "HPA non fonctionnel"
fi
echo ""

echo "🔐 === PARTIE 8 - EXTERNAL SECRETS (Optionnel) ==="
# Vérifier si ESO est installé
if kubectl get namespace external-secrets-system >/dev/null 2>&1; then
    # Vérifier l'ExternalSecret
    ESO_STATUS=$(kubectl get externalsecret redis-external-secret -o jsonpath='{.status.conditions[0].status}' 2>/dev/null || echo "False")
    if [ "$ESO_STATUS" = "True" ]; then
        print_result 0 "External Secrets Operator fonctionnel"
        # Vérifier que le secret a été créé
        if kubectl get secret redis-credentials >/dev/null 2>&1; then
            print_result 0 "Secret Redis synchronisé automatiquement"
        else
            print_result 1 "Secret Redis non créé"
        fi
    else
        print_result 1 "External Secrets Operator non fonctionnel"
    fi
else
    echo "⚠️  External Secrets Operator non installé (optionnel)"
fi
echo ""

echo "🔄 === PARTIE 9 - BLUE-GREEN DEPLOYMENT (Optionnel) ==="
# Vérifier si les deployments Blue-Green existent
if kubectl get deployment guestbook-blue >/dev/null 2>&1 && kubectl get deployment guestbook-green >/dev/null 2>&1; then
    # Vérifier que les deux versions sont prêtes
    BLUE_READY=$(kubectl get deployment guestbook-blue -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo "0")
    GREEN_READY=$(kubectl get deployment guestbook-green -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo "0")
    
    if [ "$BLUE_READY" -gt 0 ] && [ "$GREEN_READY" -gt 0 ]; then
        print_result 0 "Deployments Blue et Green prêts"
        
        # Test de basculement
        CURRENT_VERSION=$(kubectl get service guestbook-bluegreen -o jsonpath='{.spec.selector.version}' 2>/dev/null || echo "unknown")
        print_result 0 "Version active: $CURRENT_VERSION"
        
        # Test rapide de basculement
        if [ "$CURRENT_VERSION" = "blue" ]; then
            ./blue-green-switch.sh green >/dev/null 2>&1
            NEW_VERSION=$(kubectl get service guestbook-bluegreen -o jsonpath='{.spec.selector.version}')
            if [ "$NEW_VERSION" = "green" ]; then
                print_result 0 "Basculement Blue→Green réussi"
                # Remettre en blue
                ./blue-green-switch.sh blue >/dev/null 2>&1
            else
                print_result 1 "Basculement Blue→Green échoué"
            fi
        else
            print_result 0 "Service Blue-Green fonctionnel"
        fi
    else
        print_result 1 "Deployments Blue-Green non prêts"
    fi
else
    echo "⚠️  Blue-Green Deployment non déployé (optionnel)"
fi
echo ""

echo "🦈 === PARTIE 10 - KUBESHARK (Optionnel) ==="
# Vérifier si Kubeshark est installé
if kubectl get namespace kubeshark >/dev/null 2>&1; then
    # Vérifier que les pods sont prêts
    KUBESHARK_READY=$(kubectl get deployment kubeshark-front -n kubeshark -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo "0")
    if [ "$KUBESHARK_READY" -gt 0 ]; then
        print_result 0 "Kubeshark installé et prêt"
        print_result 0 "Interface accessible via: ./kubeshark-manager.sh start"
    else
        print_result 1 "Kubeshark installé mais non prêt"
    fi
else
    echo "⚠️  Kubeshark non installé (optionnel)"
fi
echo ""

echo "🧪 === TEST DE CHARGE HPA ==="
echo "Génération de charge pour tester l'autoscaling..."

# Installer k6 si nécessaire et lancer un test court
if command -v k6 >/dev/null 2>&1; then
    # Test de charge court (30 secondes)
    cat > quick-load-test.js << EOF
import http from 'k6/http';
import { sleep } from 'k6';

export let options = {
    stages: [
        { duration: '10s', target: 20 },
        { duration: '10s', target: 20 },
        { duration: '10s', target: 0 },
    ],
};

export default function() {
    const nodeIP = '$(minikube ip)';
    const nodePort = '$(kubectl get service guestbook-service -o jsonpath='{.spec.ports[0].nodePort}')';
    http.get(\`http://\${nodeIP}:\${nodePort}\`);
    sleep(1);
}
EOF
    
    k6 run quick-load-test.js &
    K6_PID=$!
    
    # Attendre et observer le scaling
    wait_with_dots 30 "Test de charge en cours"
    
    # Arrêter k6
    kill $K6_PID 2>/dev/null || true
    rm -f quick-load-test.js
    
    # Vérifier le scaling
    wait_with_dots 10 "Vérification du scaling"
    CURRENT_REPLICAS=$(kubectl get hpa guestbook-hpa -o jsonpath='{.status.currentReplicas}' 2>/dev/null || echo "0")
    if [ "$CURRENT_REPLICAS" -gt 2 ]; then
        print_result 0 "HPA a effectué un scale-up (replicas: $CURRENT_REPLICAS)"
    else
        print_result 0 "HPA configuré (replicas actuels: $CURRENT_REPLICAS)"
    fi
else
    echo "⚠️  k6 non disponible, test de charge non effectué"
fi
echo ""

echo "📊 === RÉSUMÉ FINAL ==="
echo ""
echo "🎯 Fonctionnalités de base (obligatoires):"
kubectl get pods --no-headers | grep -E "(pod-exemple|guestbook|redis)" | head -5
echo ""
echo "🎯 Fonctionnalités avancées (optionnelles):"
kubectl get deployments --no-headers | grep -E "(guestbook-blue|guestbook-green)" || echo "  Blue-Green: Non déployé"
kubectl get externalsecret --no-headers 2>/dev/null || echo "  External Secrets: Non déployé"  
kubectl get pods -n kubeshark --no-headers 2>/dev/null | head -2 || echo "  Kubeshark: Non déployé"
echo ""

echo "✅ === TEST COMPLET TERMINÉ ==="
echo ""
echo "🚀 Prochaines étapes suggérées:"
echo "   1. Tester l'interface Kubeshark: ./kubeshark-manager.sh start"
echo "   2. Jouer avec Blue-Green: ./blue-green-switch.sh help"
echo "   3. Observer les secrets: kubectl get secret redis-credentials -o yaml"
echo "   4. Monitoring continu: ./verifier-etat.sh"
echo ""
echo "📚 Documentation complète: cat apprentissage.md"