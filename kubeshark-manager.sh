#!/bin/bash

# Script pour gérer Kubeshark
# Usage: ./kubeshark-manager.sh [start|stop|status|url]

set -e

NAMESPACE="kubeshark"
SERVICE_NAME="kubeshark-front"
PORT=8899

function show_status() {
    echo "=== Kubeshark Status ==="
    
    # Vérifier que le namespace existe
    if ! kubectl get namespace $NAMESPACE >/dev/null 2>&1; then
        echo "❌ Namespace $NAMESPACE n'existe pas"
        echo "Utilisez './kubeshark-manager.sh install' pour installer Kubeshark"
        return 1
    fi
    
    # Statut des pods
    echo "Pods dans le namespace $NAMESPACE:"
    kubectl get pods -n $NAMESPACE 2>/dev/null || echo "  Aucun pod"
    
    # Statut du service
    echo ""
    echo "Services:"
    kubectl get service -n $NAMESPACE 2>/dev/null || echo "  Aucun service"
    
    # Vérifier si le port-forward est actif
    echo ""
    if pgrep -f "kubectl.*port-forward.*$SERVICE_NAME.*$PORT" >/dev/null; then
        echo "✅ Port-forward actif sur le port $PORT"
        echo "📱 Interface accessible sur: http://localhost:$PORT"
    else
        echo "⚠️  Port-forward non actif"
        echo "   Utilisez './kubeshark-manager.sh start' pour démarrer"
    fi
}

function start_port_forward() {
    echo "Vérification que Kubeshark est prêt..."
    
    # Attendre que le service soit disponible
    kubectl wait --for=condition=Available deployment/kubeshark-front -n $NAMESPACE --timeout=120s
    
    # Vérifier si le port-forward est déjà actif
    if pgrep -f "kubectl.*port-forward.*$SERVICE_NAME.*$PORT" >/dev/null; then
        echo "⚠️  Port-forward déjà actif sur le port $PORT"
        return 0
    fi
    
    echo "Démarrage du port-forward vers Kubeshark..."
    echo "Interface sera accessible sur: http://localhost:$PORT"
    echo ""
    echo "Appuyez sur Ctrl+C pour arrêter le port-forward"
    
    # Démarrer le port-forward
    kubectl port-forward -n $NAMESPACE service/$SERVICE_NAME $PORT:80
}

function stop_port_forward() {
    echo "Arrêt du port-forward Kubeshark..."
    
    # Trouver et tuer les processus port-forward pour Kubeshark
    PIDS=$(pgrep -f "kubectl.*port-forward.*$SERVICE_NAME.*$PORT" || true)
    
    if [ -z "$PIDS" ]; then
        echo "⚠️  Aucun port-forward actif trouvé"
        return 0
    fi
    
    for PID in $PIDS; do
        echo "Arrêt du processus $PID..."
        kill $PID 2>/dev/null || true
    done
    
    sleep 2
    echo "✅ Port-forward arrêté"
}

function show_url() {
    if pgrep -f "kubectl.*port-forward.*$SERVICE_NAME.*$PORT" >/dev/null; then
        echo "🌐 Kubeshark Interface: http://localhost:$PORT"
        echo ""
        echo "📊 Fonctionnalités disponibles:"
        echo "   - Capture du trafic réseau en temps réel"
        echo "   - Analyse des protocoles (HTTP, gRPC, Redis, etc.)"
        echo "   - Visualisation des flux de communication"
        echo "   - Filtrage et recherche avancés"
    else
        echo "❌ Port-forward non actif"
        echo "   Utilisez './kubeshark-manager.sh start' pour démarrer"
    fi
}

function install_kubeshark() {
    echo "Installation de Kubeshark..."
    
    if kubectl get namespace $NAMESPACE >/dev/null 2>&1; then
        echo "⚠️  Kubeshark semble déjà installé"
        show_status
        return 0
    fi
    
    helm repo add kubeshark https://helm.kubeshark.co
    helm repo update
    helm install kubeshark kubeshark/kubeshark -n $NAMESPACE --create-namespace
    
    echo "✅ Installation terminée"
    echo "   Utilisez './kubeshark-manager.sh start' pour démarrer l'interface"
}

# Gestion des arguments
case ${1:-status} in
    "start")
        start_port_forward
        ;;
    "stop")
        stop_port_forward
        ;;
    "status")
        show_status
        ;;
    "url")
        show_url
        ;;
    "install")
        install_kubeshark
        ;;
    "help"|"-h"|"--help")
        echo "Usage: $0 [start|stop|status|url|install|help]"
        echo ""
        echo "Commandes:"
        echo "  start    - Démarrer le port-forward vers Kubeshark"
        echo "  stop     - Arrêter le port-forward"
        echo "  status   - Afficher le statut de Kubeshark (défaut)"
        echo "  url      - Afficher l'URL d'accès"
        echo "  install  - Installer Kubeshark avec Helm"
        echo "  help     - Afficher cette aide"
        echo ""
        echo "Une fois démarré, l'interface sera accessible sur:"
        echo "  http://localhost:$PORT"
        ;;
    *)
        echo "Commande inconnue: $1"
        echo "Utilisez '$0 help' pour voir les commandes disponibles"
        exit 1
        ;;
esac