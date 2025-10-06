#!/bin/bash

# Script pour tester Kubeshark avec génération de trafic réseau
# Usage: ./test-kubeshark.sh

set -e

echo "=== Test de Kubeshark - Observation du trafic réseau ==="

# Vérifier que Kubeshark est installé
if ! kubectl get namespace kubeshark >/dev/null 2>&1; then
    echo "❌ Kubeshark n'est pas installé"
    echo "Utilisez './kubeshark-manager.sh install' pour l'installer"
    exit 1
fi

# Vérifier que nos applications sont déployées
echo "1. Vérification des applications déployées..."
kubectl get deployments -l app=guestbook --no-headers | head -5

# Démarrer Kubeshark en arrière-plan pour quelques minutes
echo ""
echo "2. Démarrage de Kubeshark pour l'observation..."
echo "   Interface sera accessible sur: http://localhost:8899"

# Démarrer le port-forward en arrière-plan
kubectl port-forward -n kubeshark service/kubeshark-front 8899:80 &
PORT_FORWARD_PID=$!

# Attendre que le port-forward soit prêt
sleep 5

echo "✅ Kubeshark interface démarrée (PID: $PORT_FORWARD_PID)"
echo ""

# Générer du trafic réseau pour l'observation
echo "3. Génération de trafic réseau à observer..."

# Trafic HTTP vers nos services
echo "   - Test du service guestbook normal..."
for i in {1..3}; do
    kubectl run test-pod-$i --image=busybox --rm -i --restart=Never -- \
        wget -q -O- http://guestbook-service.default.svc.cluster.local/
    sleep 2
done

echo "   - Test du service Blue-Green..."
for i in {1..3}; do
    kubectl run test-bluegreen-$i --image=busybox --rm -i --restart=Never -- \
        wget -q -O- http://guestbook-bluegreen.default.svc.cluster.local/
    sleep 2
done

# Trafic Redis si disponible
if kubectl get service redis-service >/dev/null 2>&1; then
    echo "   - Test de connexion Redis..."
    kubectl run redis-test --image=redis:7-alpine --rm -i --restart=Never -- \
        redis-cli -h redis-service.default.svc.cluster.local ping || true
fi

# Trafic DNS
echo "   - Test de résolution DNS..."
for service in "guestbook-service" "guestbook-bluegreen" "kubernetes"; do
    kubectl run dns-test-$service --image=busybox --rm -i --restart=Never -- \
        nslookup $service.default.svc.cluster.local || true
    sleep 1
done

# Trafic inter-pods avec basculement Blue-Green
echo "   - Test du basculement Blue-Green pour observer les changements..."
echo "     Version actuelle: $(kubectl get service guestbook-bluegreen -o jsonpath='{.spec.selector.version}')"

# Basculer et générer du trafic
./blue-green-switch.sh green >/dev/null 2>&1
sleep 3

echo "     Génération de trafic vers la version GREEN..."
for i in {1..2}; do
    kubectl run traffic-green-$i --image=busybox --rm -i --restart=Never -- \
        wget -q -O- http://guestbook-bluegreen.default.svc.cluster.local/
    sleep 2
done

# Basculer vers blue et générer du trafic
./blue-green-switch.sh blue >/dev/null 2>&1
sleep 3

echo "     Génération de trafic vers la version BLUE..."
for i in {1..2}; do
    kubectl run traffic-blue-$i --image=busybox --rm -i --restart=Never -- \
        wget -q -O- http://guestbook-bluegreen.default.svc.cluster.local/
    sleep 2
done

echo ""
echo "4. Observation terminée !"
echo ""
echo "🎯 Que pouvez-vous observer dans Kubeshark ?"
echo "   ✅ Requêtes HTTP GET vers les services guestbook"
echo "   ✅ Requêtes DNS pour la résolution de noms"
echo "   ✅ Connexions Redis (si activé)"
echo "   ✅ Changements de trafic lors du basculement Blue-Green"
echo "   ✅ Communication inter-pods"
echo "   ✅ Flux réseau entre namespaces"
echo ""
echo "📊 Interface Kubeshark: http://localhost:8899"
echo "   - Allez dans l'onglet 'Service Map' pour voir la topologie"
echo "   - Utilisez les filtres pour isoler le trafic par service"
echo "   - Examinez les détails des requêtes dans 'Traffic'"
echo ""
echo "🔧 Commandes utiles:"
echo "   - Voir le statut: ./kubeshark-manager.sh status"
echo "   - Arrêter: ./kubeshark-manager.sh stop"
echo "   - Redémarrer: ./kubeshark-manager.sh start"
echo ""

# Garder Kubeshark ouvert pour 2 minutes pour l'observation
echo "Kubeshark restera actif pendant 2 minutes pour l'observation..."
echo "Appuyez sur Ctrl+C pour arrêter maintenant, sinon il s'arrêtera automatiquement."

# Attendre 2 minutes ou jusqu'à interruption
timeout 120 sleep 120 || true

echo ""
echo "Arrêt de Kubeshark..."
kill $PORT_FORWARD_PID 2>/dev/null || true
sleep 2

echo "✅ Test terminé ! Kubeshark peut être redémarré avec './kubeshark-manager.sh start'"