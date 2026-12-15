# AEGIS SOC — Guide de déploiement

## Prérequis

- Ubuntu Linux
- Docker Engine
- Docker Compose
- Git
- Python 3
- Curl
- Rsyslog et journaux Linux disponibles
- 8 Go de RAM minimum comme objectif du SOC
- 30 Go d'espace disque libre recommandés
- Accès Internet pour récupérer les images

## Déploiement initial

Depuis la racine du dépôt :

    bash scripts/deploy-soc.sh

Ce script est destiné à une installation vierge.

## Démarrer une installation existante

    bash scripts/start-soc.sh

## Arrêter le SOC

    bash scripts/stop-soc.sh

Les volumes et données persistantes sont conservés.

## Vérifier le SOC

    bash scripts/validate-soc.sh

## Interfaces

| Service | Adresse |
|---|---|
| Wazuh Dashboard | https://localhost |
| OWASP Juice Shop | http://localhost:3000 |
| Squid Proxy | localhost:3128 |

## Sécurité

- Les ports publiés sont limités à localhost.
- Les certificats privés et secrets sont exclus de Git.
- Les identifiants Wazuh par défaut doivent être remplacés.
- Vulnerability Detection est désactivé pour limiter
  la consommation de stockage du laboratoire.
- Juice Shop est une application volontairement vulnérable.
- Les tests sont exclusivement réservés au laboratoire autorisé.

## Limites

- Le déploiement automatisé sur une machine vierge
  reste à valider intégralement.
- L'objectif de reconstruction en moins de deux heures
  reste à mesurer.
- Les images Suricata et Squid utilisent actuellement
  le tag latest.
- Les réponses automatiques utilisent des déclencheurs
  contrôlés de laboratoire.
- L'intégration ARTEX est déployée séparément.
