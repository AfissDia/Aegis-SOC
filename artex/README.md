# ARTEX - AI-Assisted Security Assessment

## 1. Objectif

Intégrer une plateforme d'audit de sécurité assistée par IA
à l'infrastructure AEGIS SOC dans une démarche Purple Team.

L'objectif est de corréler les activités d'évaluation de sécurité
avec les événements collectés par Wazuh.

## 2. Environnement technique

| Composant | Configuration |
|---|---|
| Virtualisation | KVM / QEMU / Libvirt |
| Système | Ubuntu Server 24.04 |
| VM | aegis-artex-01 |
| RAM | 4 Go |
| ARTEX | Version 0.7.1 |
| Conteneurisation | Docker Compose |
| Base de données | PostgreSQL |
| Fournisseur LLM | OpenRouter |
| Modèle | openrouter/free |
| Application cible | OWASP Juice Shop |
| SIEM | Wazuh 4.14.11 |

## 3. Déploiement

Dépôt officiel :

https://github.com/BaaRai/ARTEX

ARTEX est installé dans une VM distincte du SOC.

Les services sont déployés avec docker-compose.ghcr.yml.

Les secrets, clés API et identifiants ne sont pas
enregistrés dans ce dépôt.

## 4. Architecture

Consulter le schéma :

[Architecture Purple Team](../docs/architecture/artex-purple-team.md)

## 5. Connexion au laboratoire

Les adresses IP ci-dessous correspondent à notre environnement
et doivent être adaptées si nécessaire.

### Terminal 1 - Ubuntu principal

Tunnel SSH inversé vers Juice Shop :

    ssh -N -o ExitOnForwardFailure=yes \
    -R 127.0.0.1:13000:127.0.0.1:3000 \
    afiss@192.168.122.178

### Terminal 2 - VM ARTEX

Relais TCP Socat :

    socat TCP4-LISTEN:13000,bind=172.19.0.1,reuseaddr,fork,range=172.19.0.3/32 TCP4:127.0.0.1:13000

### Terminal 3 - Ubuntu principal

Accès à l'interface ARTEX :

    ssh -N -L 127.0.0.1:8787:127.0.0.1:8787 \
    afiss@192.168.122.178

### Interfaces

- ARTEX : http://127.0.0.1:8787
- Juice Shop depuis ARTEX : http://172.19.0.1:13000
- Wazuh Dashboard : https://localhost

## 6. Fonctionnalités expérimentées

| Fonctionnalité | Résultat |
|---|---|
| Déploiement ARTEX | Validé |
| Connexion au LLM | Validée |
| Chat | Validé |
| Shared Browser | Validé |
| Traffic Recording | Validé |
| Accès à Juice Shop | Validé |
| Corrélation avec Wazuh | Validée |
| Orchestration multi-agents | Expérimentée |
| Création de Tasks | Validée |
| Production de Findings | Validée |
| Validation des preuves | Non aboutie |

## 7. Cas d'étude réalisés

### ARTEX-01 - Connectivité LLM

Validation de la communication entre ARTEX et OpenRouter.

### ARTEX-02 - Accès applicatif

Accès à OWASP Juice Shop depuis la VM ARTEX.

### ARTEX-03 - Enregistrement HTTP

Observation des requêtes HTTP dans Traffic Recording.

### ARTEX-04 - Corrélation SIEM

Génération d'une requête HTTP contrôlée depuis ARTEX.

Collecte du journal Web par Wazuh Agent et déclenchement
de la règle personnalisée 110001.

### ARTEX-05 - Analyse des protections HTTP

Création automatique d'une mission d'analyse des en-têtes HTTP.

Résultats :

- Une mission multi-agents créée.
- Une observation Security Header Misconfiguration.
- Criticité faible.
- Finding non vérifié.
- Absence de preuve HTTP associée au Finding.
- Objectif non validé par le mécanisme de preuve.
- Mission suspendue.

Cette observation nécessite une validation humaine.

## 8. Sécurité et limites

- Tests limités au laboratoire autorisé.
- Validation humaine des observations produites par IA.
- Surveillance de la consommation de tokens.
- Protection des clés API.
- Isolation réseau complète de la VM à valider.
- Les tests autonomes ne sont pas considérés comme validés.
- Les résultats IA ne constituent pas automatiquement
  des vulnérabilités confirmées.

## 9. Perspectives Purple Team

- Découverte réseau contrôlée avec Nmap.
- Cartographie des services.
- Audit applicatif avec OWASP ZAP.
- Analyse HTTP avec Burp Suite.
- Scénarios de sécurité OWASP Juice Shop.
- Validation des signatures Suricata.
- Corrélation des événements avec Wazuh.
- Analyse des faux positifs.
- Évaluation des réponses automatiques.
- Comparaison entre analyse manuelle et assistance IA.

Ces expérimentations constituent une extension du projet
AEGIS SOC et nécessitent un environnement correctement isolé.
