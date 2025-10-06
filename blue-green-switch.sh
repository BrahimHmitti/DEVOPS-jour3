#!/bin/bash

# Script pour gérer le Blue-Green deployment
# Usage: ./blue-green-switch.sh [blue|green|status]

set -e

NAMESPACE="default"
SERVICE_NAME="guestbook-bluegreen"

function show_status() {
    echo "=== Blue-Green Deployment Status ==="
    
    # Afficher la version active
    ACTIVE_VERSION=$(kubectl get service $SERVICE_NAME -o jsonpath='{.spec.selector.version}' 2>/dev/null || echo "unknown")
    echo "Version active: $ACTIVE_VERSION"
    
    # Statut des deployments
    echo ""
    echo "Blue deployment:"
    kubectl get deployment guestbook-blue --no-headers 2>/dev/null || echo "  Non déployé"
    
    echo "Green deployment:"
    kubectl get deployment guestbook-green --no-headers 2>/dev/null || echo "  Non déployé"
    
    # Statut des pods
    echo ""
    echo "Pods Blue:"
    kubectl get pods -l app=guestbook,version=blue --no-headers 2>/dev/null || echo "  Aucun pod"
    
    echo "Pods Green:"
    kubectl get pods -l app=guestbook,version=green --no-headers 2>/dev/null || echo "  Aucun pod"
    
    # URL du service
    echo ""
    NODE_PORT=$(kubectl get service $SERVICE_NAME -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null || echo "unknown")
    MINIKUBE_IP=$(minikube ip 2>/dev/null || echo "localhost")
    echo "URL d'accès: http://$MINIKUBE_IP:$NODE_PORT"
}

function switch_to_version() {
    local version=$1
    
    if [[ "$version" != "blue" && "$version" != "green" ]]; then
        echo "Erreur: Version doit être 'blue' ou 'green'"
        exit 1
    fi
    
    echo "Basculement vers la version $version..."
    
    # Vérifier que le deployment existe
    if ! kubectl get deployment guestbook-$version >/dev/null 2>&1; then
        echo "Erreur: Le deployment guestbook-$version n'existe pas"
        exit 1
    fi
    
    # Vérifier que les pods sont prêts
    echo "Vérification que les pods $version sont prêts..."
    kubectl wait --for=condition=Ready pod -l app=guestbook,version=$version --timeout=60s
    
    # Basculer le service
    kubectl patch service $SERVICE_NAME -p '{"spec":{"selector":{"version":"'$version'"}}}'
    
    echo "✅ Basculement vers $version réussi !"
    
    # Attendre un peu et afficher le statut
    sleep 2
    show_status
}

function deploy_version() {
    local version=$1
    
    echo "Déploiement de la version $version..."
    kubectl apply -f blue-green-$version.yaml
    
    echo "Attente que les pods soient prêts..."
    kubectl wait --for=condition=Ready pod -l app=guestbook,version=$version --timeout=120s
    
    echo "✅ Version $version déployée avec succès !"
}

# Gestion des arguments
case ${1:-status} in
    "blue")
        switch_to_version blue
        ;;
    "green") 
        switch_to_version green
        ;;
    "deploy-blue")
        deploy_version blue
        ;;
    "deploy-green")
        deploy_version green
        ;;
    "status")
        show_status
        ;;
    "help"|"-h"|"--help")
        echo "Usage: $0 [blue|green|deploy-blue|deploy-green|status|help]"
        echo ""
        echo "Commandes:"
        echo "  blue         - Basculer le trafic vers la version blue"
        echo "  green        - Basculer le trafic vers la version green"
        echo "  deploy-blue  - Déployer la version blue"
        echo "  deploy-green - Déployer la version green"
        echo "  status       - Afficher le statut actuel (défaut)"
        echo "  help         - Afficher cette aide"
        ;;
    *)
        echo "Commande inconnue: $1"
        echo "Utilisez '$0 help' pour voir les commandes disponibles"
        exit 1
        ;;
esac