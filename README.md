# 🛡️ AEGIS SOC - Build a Security Operations Center

![Wazuh](https://img.shields.io/badge/Wazuh-4.14.11-blue)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED)
![Suricata](https://img.shields.io/badge/Suricata-IDS-orange)
![MITRE](https://img.shields.io/badge/MITRE-ATT%26CK-red)
![Python](https://img.shields.io/badge/Python-Automation-green)
![ARTEX](https://img.shields.io/badge/ARTEX-AI-purple)
![SOC](https://img.shields.io/badge/Security-Blue%20Team-blue)
![Platform](https://img.shields.io/badge/Platform-Linux-yellow)

## 📌 Présentation

AEGIS SOC est un projet académique de conception et de déploiement
d'un Security Operations Center pour Aegis Financial, une entreprise
financière fictive de 600 collaborateurs.

Le projet s'inscrit dans un contexte de supervision de la sécurité,
de détection des menaces et de réponse aux incidents, en tenant compte
des enjeux réglementaires liés à DORA et à l'ACPR.

L'infrastructure repose sur des technologies open source,
une architecture conteneurisée et des mécanismes d'automatisation.

Une extension Purple Team intègre ARTEX, une plateforme d'audit
de sécurité assistée par intelligence artificielle.

## 🎯 Objectifs

- Concevoir un SOC à partir de zéro.
- Centraliser plusieurs sources de télémétrie.
- Détecter les comportements suspects.
- Développer des règles associées à MITRE ATT&CK.
- Automatiser les réponses aux incidents.
- Superviser les alertes dans un dashboard personnalisé.
- Documenter et automatiser le déploiement.
- Expérimenter l'intégration de l'IA dans un environnement SOC.

## 📊 Résultats

| Indicateur | Résultat |
|---|---:|
| Conteneurs SOC | 7 |
| Familles principales de télémétrie | 4 |
| Règles MITRE ATT&CK testées | 15 |
| Règles Wazuh personnalisées | 21 |
| Playbooks Active Response testés | 5 |
| Scripts Bash d'automatisation | 9 |
| Schémas d'architecture | 3 |
| Visualisations SOC | 6 |
| Alertes observées lors de la capture | 2 109 |
| Déclenchements Active Response observés | 5 |
| Cas d'étude ARTEX documentés | 5 |

Les alertes observées incluent des activités administratives
légitimes et des événements générés pendant les tests.
Elles ne représentent pas uniquement des attaques.

## 🏗️ Architecture

L'infrastructure est organisée autour de plusieurs couches :

| Couche | Composants |
|---|---|
| Application | OWASP Juice Shop |
| Surveillance réseau | Suricata IDS, Squid Proxy |
| Collecte | Wazuh Agent |
| Analyse | Wazuh Manager |
| Stockage | Wazuh Indexer |
| Supervision | Wazuh Dashboard |
| Réponse | Active Response, Python |
| Audit assisté par IA | ARTEX, OpenRouter |
| Virtualisation | KVM, QEMU, Libvirt |
| Automatisation | Docker Compose, Bash, Git |

### Schémas techniques

- [Architecture globale](docs/architecture/global.md)
- [Chaîne de détection et de réponse](docs/architecture/detection-pipeline.md)
- [Architecture ARTEX Purple Team](docs/architecture/artex-purple-team.md)

## 📡 Collecte de télémétrie

| Source | Données collectées |
|---|---|
| OWASP Juice Shop | Requêtes et journaux HTTP |
| Linux | Authentification et événements système |
| Suricata | Alertes réseau au format EVE JSON |
| Squid | Journaux du proxy HTTP |

La collecte est complétée par :

- File Integrity Monitoring (FIM).
- Journaux Active Response.
- Événements internes Wazuh.

## 🎯 Detection Engineering

Développement de 15 règles de détection personnalisées,
associées à des techniques MITRE ATT&CK.

| Technique | Identifiant |
|---|---|
| Exploit Public-Facing Application | T1190 |
| File and Directory Discovery | T1083 |
| Wordlist Scanning | T1595.003 |
| Brute Force | T1110 |
| Valid Accounts | T1078 |
| Sudo and Sudo Caching | T1548.003 |
| Unix Shell | T1059.004 |
| Local Account Creation | T1136.001 |
| Cron | T1053.003 |
| File Deletion | T1070.004 |
| Linux and Mac File and Directory Permissions Modification | T1222.002 |
| SSH Authorized Keys | T1098.004 |
| Network Service Discovery | T1046 |
| Ingress Tool Transfer | T1105 |
| Web Protocols | T1071.001 |

### Validation

- 11 règles testées avec des événements contrôlés.
- 4 règles FIM validées sur des modifications réelles.
- 1 règle supplémentaire de validation de la collecte Web.
- 5 règles supplémentaires de déclenchement Active Response.

Les tests unitaires ne constituent pas une validation complète
de toutes les techniques dans des scénarios réels.

[Règles de détection](detections/rules/)

[Scripts de test](detections/tests/)

## ⚡ Incident Response

Cinq playbooks de réponse automatique ont été implémentés
avec Wazuh Active Response et Python.

| Playbook | Fonction |
|---|---|
| AR-01 | Création automatique d'un incident |
| AR-02 | Snapshot d'intégrité SHA256 |
| AR-03 | Quarantaine d'un fichier suspect |
| AR-04 | Restauration d'une configuration |
| AR-05 | Collecte de preuves numériques |

Les cinq actions ont été exécutées avec succès
dans un environnement de laboratoire.

Les réponses utilisent des déclencheurs contrôlés dédiés.
Leur association aux scénarios d'attaque opérationnels
reste à approfondir.

[Script Active Response](response/scripts/aegis-response.py)

[Configuration Active Response](response/active-response.xml)

## 📊 SOC Dashboard

![AEGIS SOC Dashboard](captures/41-aegis-soc-dashboard-overview.png)


Création d'un dashboard Wazuh personnalisé :

**AEGIS SOC - Security Operations Center**

Le dashboard contient six visualisations :

- Total Security Alerts.
- Active Response Triggers.
- Alert Timeline.
- Severity Distribution.
- Alert Sources.
- MITRE ATT&CK Techniques.

L'export NDJSON permet de sauvegarder les objets de visualisation.
Sa réimportation sur une autre installation reste à valider.

[Dashboard NDJSON](dashboards/aegis-soc-dashboard.ndjson)

## 🤖 ARTEX - AI-Assisted Security Assessment

ARTEX est déployé dans une machine virtuelle dédiée
et connecté à OpenRouter pour expérimenter l'utilisation
des agents IA dans les opérations de sécurité.

### Expérimentations

- Communication avec un modèle LLM.
- Accès à OWASP Juice Shop depuis ARTEX.
- Enregistrement des requêtes HTTP.
- Corrélation des événements Web avec Wazuh.
- Orchestration multi-agents.
- Analyse des protections HTTP.
- Production d'une observation de sécurité.

La première mission d'analyse a produit un Finding
de criticité faible, non vérifié.

L'objectif de cette mission n'a pas été validé
par le mécanisme de preuve d'ARTEX.

### Perspectives Purple Team

- Découverte réseau contrôlée.
- Audit applicatif.
- Validation des signatures IDS.
- Corrélation des événements.
- Analyse des faux positifs.
- Comparaison entre analyse manuelle et assistance IA.

Les campagnes autonomes et l'isolation réseau complète
restent à valider.

[Documentation ARTEX](artex/README.md)

## ⚙️ Déploiement et automatisation

### Prérequis

- Ubuntu Linux.
- Docker Engine et Docker Compose.
- Git, Python 3 et Curl.
- Journaux système Linux disponibles.
- 30 Go d'espace disque libre recommandés.
- Accès Internet.

### Installation

Sur un environnement de laboratoire dédié et vierge :

    git clone https://github.com/AfissDia/Aegis-SOC.git
    cd Aegis-SOC
    bash scripts/deploy-soc.sh

Le déploiement complet automatisé reste à valider
sur une machine vierge.

### Exploitation

| Commande | Fonction |
|---|---|
| bash scripts/start-soc.sh | Démarrer le SOC |
| bash scripts/stop-soc.sh | Arrêter proprement le SOC |
| bash scripts/validate-soc.sh | Contrôler les services |

[Guide de déploiement](docs/runbooks/deployment.md)

## 📂 Structure du dépôt

    Aegis-SOC/
    ├── README.md
    ├── .gitignore
    ├── infrastructure/
    │   ├── wazuh/
    │   ├── juice-shop/
    │   ├── suricata/
    │   └── squid/
    ├── detections/
    │   ├── rules/
    │   └── tests/
    ├── response/
    │   ├── active-response.xml
    │   └── scripts/
    ├── scripts/
    ├── dashboards/
    ├── artex/
    └── docs/
        ├── architecture/
        └── runbooks/

## 🔐 Sécurité et limites

- Services publiés sur localhost.
- Secrets et certificats privés exclus du dépôt.
- Identifiants par défaut à remplacer.
- Vulnerability Detection désactivé pour préserver le stockage.
- Suricata utilisé en mode IDS.
- Détection réelle des scans réseau à approfondir.
- Isolation complète de la VM ARTEX à valider.
- Validation humaine des observations produites par IA.
- Reconstruction complète en moins de deux heures à démontrer.
- Objectif de fonctionnement sur 8 Go de RAM à mesurer.

Ce projet est exclusivement destiné à un environnement
académique et à des tests de sécurité autorisés.

## 🧠 Compétences développées

- SOC Monitoring
- SIEM Engineering
- Detection Engineering
- Incident Response
- Threat Detection
- MITRE ATT&CK
- File Integrity Monitoring
- Network Security
- Linux Administration
- Docker and Infrastructure as Code
- Python and Bash Automation
- AI-Assisted Security Assessment
- Purple Team
- Technical Documentation

## 🚀 Améliorations futures

- Validation end-to-end du déploiement automatisé.
- Enrichissement des signatures Suricata.
- Corrélation avancée des événements.
- Optimisation des ressources système.
- Extension des scénarios Active Response.
- Expérimentations complémentaires avec ARTEX.
- Intégration de nouvelles sources de télémétrie.

## 👨‍💻 Auteur

**Mouhamadou Afiss DIA**

Mastère Cybersécurité - La Plateforme_

Projet académique réalisé en équipe.

Contribution personnelle : infrastructure SOC, collecte,
règles de détection, automatisation, Active Response,
supervision et intégration ARTEX.

---

**AEGIS SOC - Monitor. Detect. Investigate. Respond.**

## 📘 Rapport technique

[Consulter le rapport complet du projet AEGIS SOC](rapport.md)
