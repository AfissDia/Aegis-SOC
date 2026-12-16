# AEGIS SOC - Rapport technique de réalisation

**Projet 9 - Build SOC from scratch**  
**Mastère Cybersécurité - La Plateforme_**  
**Mouhamadou Afiss DIA - Analyste SOC N2 | Décembre 2026**  
Projet académique réalisé en équipe - rapport de contribution technique.

> **Périmètre du bilan :** infrastructure expérimentée, preuves de collecte, tests de détection et de réponse, dashboard et extension ARTEX. La reconstruction chronométrée sur machine vierge, les indicateurs opérationnels complets et le post-mortem de l’attaque surprise restent à documenter. Les captures sont référencées relativement à la racine du dépôt.

## Sommaire

1. [Contexte et cadrage](#1-contexte-et-cadrage)
2. [Architecture et risques](#2-architecture-et-risques)
3. [Déploiement du socle](#3-déploiement-du-socle)
4. [Collecte et supervision](#4-collecte-et-supervision)
5. [Detection Engineering](#5-detection-engineering)
6. [Réponse aux incidents](#6-réponse-aux-incidents)
7. [Dashboard SOC](#7-dashboard-soc)
8. [Extension ARTEX](#8-extension-artex)
9. [Automatisation et exploitation](#9-automatisation-et-exploitation)
10. [Gouvernance et gestion des incidents](#10-gouvernance-et-gestion-des-incidents)
11. [Bilan et perspectives](#11-bilan-et-perspectives)
12. [Glossaire](#12-glossaire)

## 1. Contexte et cadrage

Aegis Financial est une fintech européenne fictive de 600 salariés, dotée d’un SI hybride, soumise à la supervision de l’ACPR et au règlement DORA. Elle ne dispose pas initialement de SOC. Le sujet demande de construire un centre opérationnel de sécurité open source en cinq jours (35 h), capable de détecter, trier, investiguer et contenir un incident, puis de démontrer son fonctionnement.

Le socle obligatoire repose sur Wazuh mono-nœud, une application vulnérable surveillée, Suricata et Squid. Les objectifs comprennent quatre sources de journaux, quinze techniques ATT&CK, cinq playbooks exécutables et un déploiement reproductible en deux heures sur un poste de 8 Go. ARTEX constitue une extension expérimentale distincte du socle obligatoire.

### Organisation et contribution

Le groupe réel compte trois membres, contre quatre ou cinq prévus par le sujet. Ma contribution porte principalement sur l’intégration technique, la collecte, la détection, les tests, les réponses automatiques, la supervision et ARTEX, dans le rôle d’analyste SOC N2. Le suivi s’appuie sur les jalons techniques, les tests et les commits Git. La répartition exhaustive des contributions et les comptes rendus d’équipe restent à compléter collectivement.

| Jalon | Objectif |
|---|---|
| J1 | Cadrage, architecture, préparation des ressources |
| J2 | Déploiement et collecte des journaux |
| J3 | Règles de détection et tests |
| J4 | Réponse active, automatisation et supervision |
| J5 | Exercice surprise, investigation et post-mortem |

Ce tableau présente la progression cible, pas un relevé horaire des tâches effectivement réalisées.

## 2. Architecture et risques

Le SOC est constitué de sept conteneurs sur Ubuntu. Wazuh Agent collecte les données et les transmet au Manager. L’Indexer stocke les alertes, le Dashboard les restitue. Suricata observe le bridge du laboratoire depuis le réseau hôte. Squid fournit une source complémentaire de journaux proxy. ARTEX fonctionne dans une VM distincte.

- [Architecture globale](docs/architecture/global.md)
- [Chaîne de détection et réponse](docs/architecture/detection-pipeline.md)
- [Architecture ARTEX / Purple Team](docs/architecture/artex-purple-team.md)

```mermaid
flowchart LR
    WEB[Juice Shop] -->|Logs HTTP| A[Wazuh Agent]
    L[Linux Auth et Syslog] --> A
    S[Suricata IDS] -->|EVE JSON| A
    P[Squid Proxy] --> A
    F[FIM laboratoire] --> A
    A --> M[Wazuh Manager]
    M --> I[Wazuh Indexer]
    I --> D[Wazuh Dashboard]
    M -->|Ordre de réponse| A
    A --> R[Script Python Active Response]
```

### Choix d’architecture

| Choix | Justification | Limite |
|---|---|---|
| Wazuh mono-nœud | Réduit la complexité et le coût mémoire | Point unique de défaillance |
| Docker Compose | Déploiement versionnable et séparation des services | Dépendances et volumes à gérer |
| Active Response intégré | Évite un SOAR supplémentaire | Orchestration limitée aux actions prévues |
| Suricata IDS | Observation réseau sans blocage en ligne | Ne constitue pas un IPS |
| VM ARTEX séparée | Sépare l’expérimentation IA du socle | Isolation réseau complète non démontrée |

Le déploiement distribué, Windows/Sysmon, AD, TheHive, Cortex et Shuffle ne sont pas inclus dans le socle réalisé. Le poste utilisé dispose de 15 Gio de RAM détectés par Linux ; l’objectif de 8 Go reste à mesurer sans ARTEX.

### Cartographie et matrice de risques proposée

C = confidentialité, I = intégrité, D = disponibilité. F = fort, M = moyen, B = bas. Cette matrice qualitative est une proposition de priorisation, non une évaluation réglementaire certifiée.

| Actif | C/I/D | Risque | Détection / contrôle | Priorité |
|---|---|---|---|---|
| Juice Shop | F/F/F | Exploitation web, accès indu | Logs HTTP, règles web | Haute |
| Hôte Linux | F/F/F | Compte compromis, sudo abusif | Auth, PAM, sudo, FIM | Haute |
| Wazuh Manager / agent | F/F/F | Altération de la collecte | État agent, journaux internes | Haute |
| Indexer / Dashboard | F/F/F | Perte de preuves, saturation | Contrôle disponibilité et disque | Haute |
| Suricata / Squid | M/F/M | Reconnaissance, trafic anormal | EVE JSON et logs proxy | Haute |
| ARTEX / LLM | F/F/M | Actions hors périmètre, données envoyées au fournisseur | Limitation de débit, validation humaine, revue des traces | Haute |
| Dépôt Git | F/F/M | Secret publié, modification du code | Revue des commits, exclusion des secrets | Haute |

## 3. Déploiement du socle

### 3.1 Wazuh et TLS

Wazuh 4.14.11 est déployé à partir du dépôt Docker officiel, avec les trois services mono-nœud. Les certificats TLS permettent de protéger les communications des composants. Les ports publiés sont restreints à `127.0.0.1` dans la configuration du laboratoire.

```bash
sudo sysctl -w vm.max_map_count=262144
cd infrastructure/wazuh/upstream/single-node
sudo docker compose -f generate-indexer-certs.yml run --rm generator
sudo docker compose up -d
```

![Génération des certificats TLS](captures/02-G%C3%A9n%C3%A9ration%20_certificats_TLS.png)

*Figure 02 - Préparation des certificats nécessaires au déploiement Wazuh.*

![Interface Wazuh](captures/07-wazuh-dashboard.png)

*Figure 07 - Accès à l’interface de supervision Wazuh.*

Les identifiants par défaut sont réservés au laboratoire et doivent être remplacés avant toute autre utilisation. Les certificats privés et les secrets ne doivent pas être publiés.

### 3.2 Juice Shop et agent

OWASP Juice Shop est une application volontairement vulnérable, utilisée exclusivement comme cible autorisée. Elle est déployée sur le réseau Docker `aegis-target` et accessible sur `http://localhost:3000`. Son volume de logs est partagé en lecture seule avec l’agent. L’agent est également connecté au réseau Wazuh pour joindre `wazuh.manager`.

```bash
cd infrastructure/juice-shop
sudo docker compose up -d
sudo docker compose -f compose.agent.yml up -d
sudo docker exec single-node-wazuh.manager-1 /var/ossec/bin/agent_control -l
```

![Déploiement Juice Shop](captures/10-juice-shop-deployment.png)

*Figure 10 - Mise en place de l’application cible.*

![Interface Juice Shop](captures/11-Interface_web_Juice%20Shop.png)

*Figure 11 - Disponibilité de l’application web.*

![Agent Wazuh](captures/12-wazuh-agent-active.png)

*Figure 12 - Agent enregistré et actif auprès du Manager (ID 001 dans notre environnement).*

Configurations : [Juice Shop](infrastructure/juice-shop/docker-compose.yml), [agent](infrastructure/juice-shop/compose.agent.yml).

### 3.3 Incident de stockage INC-001

Le téléchargement du flux de vulnérabilités Wazuh a consommé environ 13 Go lors du déploiement. Après arrêt des composants concernés, les données temporaires du flux ont été nettoyées et les paramètres suivants ont été appliqués :

```xml
<vulnerability-detection>
  <enabled>no</enabled>
  <index-status>no</index-status>
  <feed-update-interval>60m</feed-update-interval>
</vulnerability-detection>
```

Le service de détection a été remis en fonctionnement. Cette mesure conserve la collecte et l’analyse des logs mais désactive la fonctionnalité de détection de vulnérabilités. Elle ne doit pas être présentée comme une configuration optimale de production.

Le 14 décembre, une interruption de session graphique a également été observée ; l’historique de démarrage et les conteneurs actifs depuis trois jours ne démontraient pas un redémarrage complet. La cause exacte n’est pas établie. Le disque affichait 96 % d’utilisation (3,6 Go disponibles), d’où la priorité donnée à la sauvegarde Git et à la maîtrise des ressources.

## 4. Collecte et supervision

### 4.1 Configuration des sources

| Famille | Emplacement vu par l’agent | Format |
|---|---|---|
| Web | `/var/log/juice-shop/access.log.*` | apache |
| Linux | `/var/log/host-auth.log` et `/var/log/host-syslog.log` | syslog |
| Réseau | `/var/log/suricata/eve.json` | json |
| Proxy | `/var/log/squid/access.log` | squid |
| Complément AR | `/opt/aegis/response-lab/triggers.log` | syslog |

Configuration versionnée : [aegis-logcollector.xml](infrastructure/juice-shop/config/aegis-logcollector.xml).

### 4.2 Journaux Web

La règle personnalisée 110001 permet de vérifier la remontée des requêtes marquées `aegis-test-`. Exemple de test bénin depuis le poste hôte :

```bash
curl -s 'http://localhost:3000/rest/products/search?q=aegis-test-report' >/dev/null
```

Dans Wazuh, rechercher `rule.id: "110001"`. Ce marqueur vérifie la chaîne de collecte ; il ne constitue pas une détection d’exploitation.

![Collecte Web](captures/14-web-log-ingestion.png)

*Figure 14 - Validation de la remontée des événements HTTP dans Wazuh.*

### 4.3 Journaux Linux

Les logs d’authentification et système de l’hôte sont montés en lecture seule dans l’agent. Des événements sudo et PAM ont été observés (notamment les règles natives 5402, 5501 et 5502). Un usage légitime de sudo peut générer une alerte ; le contexte utilisateur est essentiel à la qualification.

![Surveillance Linux](captures/19-linux-security-monitoring.png)

*Figure 19 - Événements de sécurité Linux collectés dans le SIEM.*

Limite : les montages de fichiers de l’hôte doivent être vérifiés après rotation des journaux. Cette collecte ne représente pas l’ensemble des événements internes de Juice Shop.

### 4.4 Suricata IDS

Suricata observe le bridge Docker du laboratoire. Le fichier `eve.json` est collecté par Wazuh. La signature locale ICMP (SID 1000001) a servi à valider la remontée d’alertes réseau ; six alertes natives 86601 ont été observées pendant les essais.

```text
alert icmp any any -> $HOME_NET any (msg:"AEGIS IDS - ICMP Echo Request"; itype:8; sid:1000001; rev:1;)
```

![Suricata](captures/17-suricata-network-detection.png)

*Figure 17 - Détection réseau et remontée des alertes Suricata.*

La signature actuelle ne détecte pas à elle seule un scan Nmap. Le test de la règle Wazuh de découverte réseau est un test synthétique, distinct d’une validation IDS de bout en bout.

### 4.5 Squid Proxy

Squid journalise le trafic HTTP qui transite effectivement par le proxy. Les ACL du laboratoire restreignent les destinations et ports autorisés. Un accès refusé a généré une alerte native 35005. La communication ARTEX-Juice Shop par tunnel n’est pas supposée transiter par Squid.

![Squid](captures/18-squid-proxy-monitoring.png)

*Figure 18 - Remontée des événements proxy, notamment les accès refusés.*

### 4.6 File Integrity Monitoring

Le FIM surveille en temps réel les fichiers du répertoire de laboratoire monté dans l’agent. Il détecte notamment les ajouts, modifications et suppressions ; les règles natives 550, 553 et 554 ont été observées.

```xml
<directories realtime="yes">/opt/aegis/monitored-files</directories>
```

![Détection FIM](captures/16-fim-detection.png)

*Figure 16 - Validation de la surveillance d’intégrité des fichiers.*

Le répertoire simule des fichiers sensibles : il ne couvre pas directement tous les fichiers internes de l’application Juice Shop.

## 5. Detection Engineering

### 5.1 Méthode et couverture MITRE ATT&CK

Les règles personnalisées héritent de règles natives Wazuh et ajoutent des conditions ciblées. ATT&CK fournit un vocabulaire commun pour relier les comportements observés aux techniques adverses. Une technique associée à une alerte n’est pas nécessairement une attaque confirmée.

| ID | Technique | Scénario de validation | Niveau de preuve |
|---|---|---|---|
| 110010 | T1190 - Exploit Public-Facing Application | Log HTTP avec motif SQLi | Logtest PASS |
| 110011 | T1083 - File and Directory Discovery | Log HTTP avec traversée de chemin | Logtest PASS |
| 110012 | T1595.003 - Wordlist Scanning | Log HTTP d’accès à ressource sensible | Logtest PASS |
| 110013 | T1110 - Brute Force | Six échecs SSH synthétiques, même IP | Logtest PASS historique |
| 110014 | T1078 - Valid Accounts | Ouverture de session PAM | Logtest PASS historique |
| 110015 | T1548.003 - Sudo and Sudo Caching | Exécution privilégiée sudo | Logtest et activité réelle observée |
| 110016 | T1059.004 - Unix Shell | Log sudo avec commande shell | Logtest PASS historique |
| 110017 | T1136.001 - Local Account | Log de création de compte | Logtest PASS historique |
| 110018 | T1053.003 - Cron | Modification du fichier cron simulé | FIM réel en laboratoire PASS |
| 110019 | T1070.004 - File Deletion | Suppression de fichier simulé | FIM réel en laboratoire PASS |
| 110020 | T1222.002 - Linux and Mac File and Directory Permissions Modification | Changement de permissions | FIM réel en laboratoire PASS |
| 110021 | T1098.004 - SSH Authorized Keys | Modification du fichier de clés simulé | FIM réel en laboratoire PASS |
| 110022 | T1046 - Network Service Discovery | Alerte Suricata synthétique de scan | Logtest PASS |
| 110023 | T1105 - Ingress Tool Transfer | Log Squid de téléchargement | Logtest PASS |
| 110024 | T1071.001 - Web Protocols | Log Squid de requête beacon/callback | Logtest PASS |

Bilan historique : 11 règles testées avec des événements contrôlés et quatre règles FIM validées par des modifications réelles. Le nouveau script de regroupement Linux a été préparé ; sa dernière sortie 5/5 n’a pas été fournie pour ce rapport. Les tests ne prouvent pas la couverture exhaustive de ces techniques en production.

### 5.2 Scripts et validation

```bash
bash detections/tests/test-web.sh
bash detections/tests/test-linux.sh
bash detections/tests/test-network.sh
```

Les scripts utilisent `wazuh-logtest`, qui simule les étapes de pré-décodage, décodage et filtrage sans lancer les actions décrites dans les logs. Les six échecs SSH sont envoyés dans une même session de test pour respecter la corrélation temporelle.

[Répertoire des règles](detections/rules/) · [Répertoire des tests](detections/tests/)

![Règles FIM MITRE](captures/22-fim-mitre-detection.png)

*Figure 22 - Validation de règles personnalisées associées à des techniques ATT&CK sur le répertoire FIM.*

![Tests réseau](captures/23-network-detection-tests.png)

*Figure 23 - Résultats des tests unitaires des trois règles réseau/proxy.*

### 5.3 Couverture et feuille de route

| État | Périmètre |
|---|---|
| Détecté dans le test contrôlé | 15 techniques ci-dessus, selon les conditions testées |
| Non démontré de bout en bout | Scan réseau réel, exploitation web réelle, transfert malveillant et trafic C2 réel |
| Feuille de route | Enrichissement des signatures IDS, scénarios Juice Shop autorisés, corrélation multi-source, tests négatifs |

Les règles de validation de collecte et de déclenchement de réponse portent le nombre total de règles personnalisées à 21. Elles ne constituent pas six techniques ATT&CK supplémentaires.

## 6. Réponse aux incidents

### 6.1 Cinq playbooks exécutables

Wazuh Active Response déclenche un script Python installé dans l’agent. Les actions opèrent uniquement dans le répertoire de laboratoire `response-lab`. Les événements de déclenchement sont des marqueurs de test dédiés.

| Playbook | Règle | Action | Résultat historique |
|---|---|---|---|
| AR-01 | 110030 | Création d’un incident JSON | SUCCESS |
| AR-02 | 110031 | Snapshot des empreintes SHA256 | SUCCESS |
| AR-03 | 110032 | Quarantaine du fichier de test | SUCCESS |
| AR-04 | 110033 | Restauration de la configuration de référence | SUCCESS |
| AR-05 | 110034 | Collecte de preuves JSON | SUCCESS |

```bash
sudo docker exec aegis-wazuh-agent ls -l /var/ossec/active-response/bin/aegis-response.py
sudo docker exec aegis-wazuh-agent cat /opt/aegis/response-lab/responses.jsonl
```

![Validation Active Response](captures/24-active-response-validation.png)

*Figure 24 - Validation des cinq actions automatisées dans le laboratoire.*

[Script Python](response/scripts/aegis-response.py) · [Configuration XML](response/active-response.xml)

La quarantaine est une opération sur un fichier de test, non une isolation réseau. Le script n’implémente pas de blocage IP. L’association automatique des réponses aux quinze règles de détection opérationnelles reste à étudier, avec contrôle du risque de faux positifs.

## 7. Dashboard SOC

Le dashboard **AEGIS SOC - Security Operations Center** regroupe six visualisations : volume total d’alertes, déclenchements Active Response, chronologie, sévérité, provenance et techniques ATT&CK.

![Dashboard final](captures/41-aegis-soc-dashboard-overview.png)

*Figure 41 - Vue de supervision personnalisée sur une période de sept jours.*

| Indicateur | Valeur observée lors de la capture |
|---|---|
| Alertes totales | 2 109 |
| Déclenchements Active Response | 5 |
| Techniques dominantes | T1078 et T1548.003 |
| Sources dominantes | Journaux Linux, puis autres sources |

Ces chiffres incluent des activités administratives légitimes. Les cinq déclenchements ne mesurent pas à eux seuls cinq succès : ces derniers sont établis par les journaux de réponse. Le champ `location` représente les emplacements des événements ayant déclenché des alertes, et non un inventaire exhaustif des sources.

L’export [NDJSON](dashboards/aegis-soc-dashboard.ndjson) est versionné. Sa réimportation reste à tester.

### Indicateurs opérationnels restant à instrumenter

| KPI demandé | Définition | État |
|---|---|---|
| MTTD | Moyenne des délais entre début d’incident et détection | Non mesuré |
| MTTR | Moyenne des délais entre détection et réponse/rétablissement selon convention | Non mesuré |
| Taux de faux positifs | Alertes qualifiées fausses / alertes qualifiées | Non mesuré |
| Volume par sévérité | Nombre d’alertes par niveau Wazuh | Disponible |

Il faut également vérifier la navigation clavier, le contraste et la compréhension hors couleur ; ces exigences d’accessibilité ne sont pas considérées comme validées par la seule capture.

## 8. Extension ARTEX

### 8.1 Déploiement et configuration

ARTEX 0.7.1 est une plateforme d’évaluation de sécurité assistée par IA, expérimentée dans une VM Ubuntu Server 24.04 de 4 Go de RAM, sous KVM/QEMU et Libvirt. Trois services Docker sont utilisés : ARTEX, Runner et PostgreSQL 16. L’extension n’entre pas dans le budget de 8 Go du socle obligatoire.

```bash
# Dans la VM ARTEX, après installation et configuration locale des secrets
cd ~/ARTEX
sudo docker compose -f docker-compose.ghcr.yml up -d --pull never
sudo docker compose -f docker-compose.ghcr.yml ps
```

![Déploiement ARTEX](captures/45-artex-docker-deployment.webp)

*Figure 45 - Services ARTEX actifs ; Runner et PostgreSQL affichent un état healthy. Adapter l’extension du fichier si la capture locale a été enregistrée en PNG.*

Un profil OpenRouter compatible OpenAI a été configuré avec `openrouter/free`. Le profil est actif et Healthy ; son débit est limité à une requête par seconde et cinq requêtes par minute. La communication avec le LLM a été testée avec un message simple.

![Configuration LLM](captures/46-artex-llm-configuration.webp)

*Figure 46 - Profil LLM et limitation de débit. La clé API doit rester masquée ; adapter le nom du fichier si nécessaire.*

Les modèles accessibles via le profil gratuit peuvent varier. Les secrets ne sont pas inclus dans le rapport. La limitation de débit ne garantit pas à elle seule une limite de consommation globale.

### 8.2 Interconnexion avec le SOC

Un tunnel SSH inversé et un relais Socat permettent au navigateur partagé d’ARTEX d’accéder à Juice Shop, sans publier directement le port de l’application sur le réseau extérieur. Le tunnel d’administration permet d’accéder à l’interface ARTEX depuis l’hôte. Les adresses utilisées sont propres au laboratoire.

```bash
# Hôte : accès à Juice Shop depuis la VM
ssh -N -o ExitOnForwardFailure=yes \
  -R 127.0.0.1:13000:127.0.0.1:3000 afiss@192.168.122.178

# VM : relais limité à l’adresse du conteneur ARTEX
socat TCP4-LISTEN:13000,bind=172.19.0.1,reuseaddr,fork,range=172.19.0.3/32 TCP4:127.0.0.1:13000

# Hôte : interface ARTEX
ssh -N -L 127.0.0.1:8787:127.0.0.1:8787 afiss@192.168.122.178
```

Les commandes restent actives tant que les tunnels sont ouverts. Les IP de la VM et des conteneurs doivent être vérifiées avant réutilisation. La VM distincte et le filtrage du relais ne démontrent pas une isolation réseau complète, notamment vis-à-vis des autres accès sortants.

![Détection des requêtes issues de la VM](captures/33-artex-soc-web-detection.png)

*Figure 33 - Cinq requêtes contrôlées provenant de la VM sont associées à la règle de collecte 110001.*

![Navigateur partagé](captures/35-artex-juice-shop-browser.png)

*Figure 35 - Accès à l’application de laboratoire depuis le navigateur partagé ARTEX.*

### 8.3 Enregistrement et corrélation HTTP

Le navigateur partagé a émis une requête bénigne :

```text
http://172.19.0.1:13000/rest/products/search?q=aegis-test-artex-browser
```

ARTEX Traffic Recording a enregistré la requête GET et la réponse HTTP 200. Wazuh a remonté l’événement Web correspondant via l’agent 001, avec la règle 110001. Les horodatages et le marqueur unique permettent de relier les deux observations.

![Traffic Recording](captures/36-artex-traffic-recording.png)

*Figure 36 - Enregistrement du trafic HTTP par ARTEX.*

![Corrélation Wazuh](captures/37-artex-wazuh-correlation.png)

*Figure 37 - Alerte Wazuh associée au marqueur `aegis-test-artex-browser`.*

Cette expérience valide un chemin de télémétrie Web, pas une exploitation de vulnérabilité ni une détection simultanée par Squid et Suricata.

### 8.4 Première mission multi-agents : analyse des en-têtes HTTP

La mission demandait une analyse textuelle des en-têtes HTTP fournis par l’opérateur, en français et sans exécution réseau. Le mode Auto a délégué cette demande à une tâche interne, après consultation des missions et organisations existantes. L’agent a utilisé des outils internes malgré la consigne de ne pas utiliser d’outils.

| Indicateur | Observation |
|---|---|
| Mission | ID 1, analyse des en-têtes Juice Shop |
| État | Paused, aucun worker actif |
| Objectif | 0/1 validé |
| Durée affichée | 13 min 22 s |
| Tokens affichés | 755,3 k en entrée ; 281 k cache ; 45 k en sortie |
| Finding | Security Header Misconfiguration, Low |
| Vérification | Unverified, Pending, Not submitted |
| Preuves HTTP associées | 0 |

![Exécution de la mission](captures/39-artex-task-execution-details.png)

*Figure 39 - Orchestration de la mission, production d’une observation et refus de validation de l’objectif pour preuve insuffisante.*

![Finding ARTEX](captures/40-artex-security-finding.png)

*Figure 40 - Observation de sécurité de criticité faible, non vérifiée.*

Le mécanisme `prove_goal` a refusé plusieurs tentatives de clôture pour des raisons de provenance ou d’absence de référence au trafic. Ce comportement est cohérent avec une validation fail-closed sur les preuves exigées. Il ne prouve pas que toutes les actions de l’agent sont correctement encadrées.

### 8.5 Revue critique de l’observation IA

| Observation | Qualification humaine |
|---|---|
| CORS `*` | À contextualiser selon les ressources exposées et les politiques d’authentification |
| Cache-Control public | À vérifier pour les réponses contenant des données sensibles |
| HSTS absent | Pertinent lors d’un déploiement HTTPS ; à contextualiser ici |
| Referrer-Policy absent | Durcissement possible ; absence d’une politique explicite ne prouve pas une exploitation |
| X-XSS-Protection absent | En-tête obsolète ; son absence n’est pas une vulnérabilité en soi |
| Feature-Policy absent | Remplacé par Permissions-Policy, déjà présent dans les en-têtes fournis |

**Conclusion :** l’analyse IA produit une piste d’investigation, non une vulnérabilité confirmée. L’absence de preuve associée et l’importante consommation de tokens justifient un contrôle humain et une limitation stricte du périmètre. Aucun pentest autonome complet n’est revendiqué.

[Documentation de l’intégration ARTEX](artex/README.md).

## 9. Automatisation et exploitation

### 9.1 Infrastructure as Code

Neuf scripts Bash ont été préparés pour reconstruire et exploiter le SOC. Les modifications Wazuh sont versionnées sous forme de patchs appliqués au dépôt upstream, sans enregistrer l’intégralité de celui-ci ni les certificats privés.

| Script | Fonction |
|---|---|
| `setup-wazuh.sh` | Récupération de Wazuh v4.14.11 et application des patchs |
| `deploy-soc.sh` | Orchestration d’une installation vierge |
| `configure-agent.sh` | Collecte des logs et configuration FIM |
| `install-detections.sh` | Installation et contrôle des règles XML |
| `install-active-response.sh` | Installation et contrôle syntaxique du script Python |
| `init-response-lab.sh` | Initialisation des répertoires et du fichier de référence |
| `start-soc.sh` | Démarrage des conteneurs existants |
| `stop-soc.sh` | Arrêt sans suppression des volumes |
| `validate-soc.sh` | Contrôle de disponibilité et de configuration |

```bash
# Sur une machine de laboratoire vierge et dédiée uniquement
bash scripts/deploy-soc.sh

# Exploitation d’une installation existante
bash scripts/start-soc.sh
bash scripts/validate-soc.sh
bash scripts/stop-soc.sh
```

Le déploiement automatisé complet reste à tester sur une machine vierge. Il faut notamment vérifier les dépendances, les permissions, l’enregistrement de l’agent, les délais de démarrage et le budget de ressources. Les tags `latest` de Suricata et Squid devraient être remplacés par des digests pour améliorer la reproductibilité. Les scripts ne prouvent pas à eux seuls le respect du délai de deux heures.

[Scripts](scripts/) · [Guide de déploiement](docs/runbooks/deployment.md).

### 9.2 Versionnement et confidentialité

Le dépôt GitHub est synchronisé via SSH. Les fichiers de configuration et les scripts sont versionnés, ainsi que l’export du dashboard et les preuves sélectionnées. Les répertoires upstream, les fichiers `.env`, les clés privées et les données d’exécution sont exclus. Un contrôle des secrets, y compris dans l’historique Git et dans les captures, demeure nécessaire avant toute publication publique.

## 10. Gouvernance et gestion des incidents

### 10.1 Processus opérationnel proposé

Ce processus constitue un modèle de runbook pour le SOC ; il n’est pas présenté comme un exercice surprise déjà réalisé.

```mermaid
flowchart TD
    A[Alerte Wazuh] --> B[N1 : qualification et enrichissement]
    B --> C{Incident suspect ?}
    C -->|Non| D[Documenter et clôturer]
    C -->|Oui| E[N2 : investigation et chronologie]
    E --> F{Impact élevé ou incertitude ?}
    F -->|Oui| G[Escalade N3 / responsable SOC]
    F -->|Non| H[Réponse autorisée]
    G --> H
    H --> I[Conserver les preuves et vérifier le résultat]
    I --> J[Évaluer impact et obligations de notification]
    J --> K[Clôture et retour expérience]
```

| Rôle cible | Responsabilité |
|---|---|
| Analyste N1 | Surveillance, qualification initiale, collecte des références d’alertes |
| Analyste N2 | Investigation, corrélation, analyse de contexte, proposition de réponse |
| Analyste N3 | Expertise approfondie, validation des mesures complexes |
| Responsable réponse | Autorisation et suivi des mesures de confinement et de remédiation |
| Responsable SOC | Coordination, communication, arbitrage et escalade direction |

### 10.2 Runbook N1 et escalade

À l’arrivée d’une alerte, relever son horodatage, sa règle, sa sévérité, l’actif, la source et les événements associés. Vérifier si une action administrative légitime ou un test connu explique le signal. En cas de doute, conserver les preuves et transmettre au N2 avec une hypothèse explicite. Une réponse destructive ou susceptible d’affecter un service nécessite une autorisation adaptée ; la criticité ne se déduit pas uniquement du niveau Wazuh.

### 10.3 DORA et RGPD : principes de traitement

Dans le scénario fintech, l’équipe doit qualifier l’impact métier, documenter la chronologie, préserver les éléments de preuve et informer les fonctions responsables. Une éventuelle notification réglementaire relève du processus de décision de l’organisation, avec le responsable de conformité, le DPO et les autorités compétentes selon le cas. Le présent rapport n’atteste ni une conformité DORA ni une procédure réglementaire complète. Les seuils, délais et circuits de notification applicables doivent être validés séparément sur les textes officiels et le contexte réel.

### 10.4 Post-mortem de l’attaque surprise - à renseigner

L’énoncé exige une attaque surprise à J5. Aucun résultat attesté de cet exercice n’est disponible dans les éléments exploités pour ce rapport. Ne pas confondre l’incident de stockage INC-001, les tests synthétiques et l’exercice d’attaque surprise.

| Élément attendu | État |
|---|---|
| Chronologie de l’attaque et des alertes | À renseigner après exercice |
| Vecteur, techniques et vulnérabilités exploitées | Non établi |
| Preuves examinées et corrélations | À renseigner |
| Impact et confinement | Non établi |
| MTTD / MTTR | Non mesurés |
| Détections manquées et actions correctives | À renseigner |

## 11. Bilan et perspectives

### 11.1 Synthèse des exigences

| Exigence / livrable | État documenté |
|---|---|
| Wazuh mono-nœud et application vulnérable | Déployés |
| Quatre familles de télémétrie | Validées par des alertes contrôlées |
| Quinze règles / techniques ATT&CK | Testées en laboratoire selon les niveaux de preuve indiqués |
| Cinq playbooks exécutables | Cinq actions validées sur déclencheurs dédiés |
| Dépôt Git et scripts | Versionnés ou préparés selon les dernières confirmations |
| Reconstruction par un tiers en deux heures | Non démontrée |
| Socle complet sur poste de 8 Go | Non démontré |
| Dashboard | Six visualisations et export réalisés ; KPI complémentaires à mesurer |
| Architecture, cartographie, processus | Documentés ; matrice et processus proposés à valider |
| Organisation et runbooks réglementaires | Bilan collectif et procédures complètes à compléter |
| Attaque surprise et post-mortem | Non documentés dans ce rapport |
| Extension ARTEX | Intégration et expérimentation partielle validées |

### 11.2 Priorités d’amélioration

1. Valider le déploiement vierge, le budget mémoire et l’import du dashboard.
2. Enrichir les signatures Suricata et mesurer la détection sur scénarios réels autorisés.
3. Ajouter les tests négatifs et qualifier les faux positifs.
4. Mesurer les délais de détection et réponse sur un exercice chronométré.
5. Relier progressivement les playbooks aux détections opérationnelles avec validation humaine.
6. Renforcer l’isolation ARTEX, les limites d’exécution et la protection des données avant les tests autonomes.
7. Compléter l’exercice surprise, le post-mortem et les livrables d’équipe.

### 11.3 Compétences développées

Architecture SOC, administration Linux, Docker Compose, SIEM Engineering, collecte multi-source, Detection Engineering, MITRE ATT&CK, FIM, automatisation Bash/Python, Incident Response, supervision et revue critique d’un agent IA.

**Conclusion :** AEGIS SOC dispose d’un socle de supervision expérimenté et de preuves de détection et de réponse en laboratoire. Les résultats constituent une base solide pour approfondir les scénarios opérationnels, mais ne permettent pas de revendiquer une couverture exhaustive, une conformité réglementaire ou une capacité de réponse à une attaque réelle sans validation supplémentaire.

## 12. Glossaire

| Terme | Définition |
|---|---|
| SOC | Centre opérationnel de sécurité : équipe, processus et outils de surveillance et de réponse |
| SIEM | Collecte, analyse et corrélation des événements de sécurité |
| SOAR | Orchestration et automatisation de la réponse aux incidents |
| IDS | Système de détection d’intrusion, sans blocage en ligne dans ce laboratoire |
| FIM | Surveillance de l’intégrité des fichiers |
| MITRE ATT&CK | Référentiel des tactiques et techniques adverses |
| Playbook | Procédure de réponse à un événement ou incident |
| LLM | Grand modèle de langage |
| Purple Team | Collaboration entre évaluation offensive et défense |
| DORA | Règlement européen sur la résilience opérationnelle numérique du secteur financier |
| ACPR | Autorité de contrôle prudentiel et de résolution |
| IaC | Infrastructure décrite et déployée par du code |

---

**Référence de cadrage :** sujet pédagogique *M1-09 - Build SOC from scratch*, pages 1-9.  
**Références techniques :** configurations, scripts, résultats de tests et captures du laboratoire AEGIS SOC, décembre 2026.  
**Note sur les preuves :** les descriptions s’appuient sur les résultats communiqués pendant le projet et les noms de captures fournis. Toutes les images du dépôt n’ont pas été inspectées directement pour cette édition. Les références aux captures supplémentaires 42-44 sont traitées séparément selon leur disponibilité réelle.

### Annexe - preuves complémentaires à intégrer si disponibles

| Capture | Preuve attendue |
|---|---|
| 42 - `42-docker-infrastructure.png` | Sept conteneurs SOC démarrés |
| 43 - `43-web-detection-tests.png` | Résultat des trois tests Web |
| 44 - `44-linux-detection-tests.png` | Résultat du script Linux regroupant les cinq tests |

Ne les ajouter qu’après vérification de leur présence et de leur résultat. Une capture montrant un FAIL doit être conservée comme preuve d’un test non abouti, et non décrite comme un PASS.
