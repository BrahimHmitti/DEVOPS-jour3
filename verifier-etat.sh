#!/bin/bash

# Script de vérification rapide - État actuel du TP

echo "🔍 VÉRIFICATION RAPIDE DE L'ÉTAT DU TP"
echo "====================================="

echo ""
echo "📁 Fichiers présents:"
echo "---------------------"
ls -la *.yaml *.js *.sh *.md 2>/dev/null || echo "Aucun fichier trouvé"

echo ""
echo "📦 Chart Helm:"
echo "---------------"
if [ -d "guestbook-chart" ]; then
    echo "✅ guestbook-chart/ présent"
    ls -la guestbook-chart/
else
    echo "❌ guestbook-chart/ manquant"
fi

echo ""
echo "🛠️ Outils disponibles:"
echo "----------------------"
echo -n "kubectl: "; kubectl version --client --short 2>/dev/null || echo "❌ Non installé"
echo -n "helm: "; helm version --short 2>/dev/null || echo "❌ Non installé"
echo -n "k6: "; ./k6 version 2>/dev/null || echo "❌ Non installé/non présent"
echo -n "minikube: "; minikube version 2>/dev/null | head -1 || echo "❌ Non installé"

echo ""
echo "🎯 État du cluster:"
echo "-------------------"
kubectl cluster-info 2>/dev/null | head -2 || echo "❌ Cluster non accessible"

echo ""
echo "📊 Déploiements actuels:"
echo "------------------------"
kubectl get all 2>/dev/null | head -10 || echo "❌ Impossible de lister les ressources"

echo ""
echo "⚓ Charts Helm:"
echo "--------------"
helm list 2>/dev/null || echo "❌ Aucun chart ou Helm non accessible"

echo ""
echo "📈 HPA configuré:"
echo "-----------------"
kubectl get hpa 2>/dev/null || echo "❌ Aucun HPA trouvé"

echo ""
echo "🧪 Metrics Server:"
echo "------------------"
kubectl get pods -n kube-system | grep metrics 2>/dev/null || echo "❌ Metrics server non trouvé"

echo ""
echo "✅ VÉRIFICATION TERMINÉE"
echo ""
echo "Pour lancer le test complet : ./test-tp-complet.sh"
echo "Pour voir les commandes      : ./commandes-essentielles.sh"