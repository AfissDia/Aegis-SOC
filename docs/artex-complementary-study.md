# AEGIS SOC - Étude complémentaire ARTEX et assistance IA

**Auteur :** Mouhamadou Afiss DIA  
**Période :** décembre 2026  
**Périmètre :** laboratoire académique AEGIS SOC, environnement local autorisé.

## 1. Objectif

Cette étude complète le projet AEGIS SOC par une validation de la chaîne de supervision web et une évaluation de l'assistance IA au travail d'un analyste SOC. L'objectif est de distinguer la détection d'un événement, sa qualification et la preuve d'une compromission, puis d'identifier des améliorations réalistes.

## 2. Environnement

| Composant | Rôle |
|---|---|
| Wazuh 4.14.11 | Collecte, analyse, alertes et tableau de bord |
| Wazuh Agent | Collecte des journaux et surveillance de l'intégrité (FIM) |
| Suricata | Détection réseau IDS |
| Squid | Proxy HTTP et journalisation |
| OWASP Juice Shop | Application de laboratoire |
| ARTEX 0.7.1 | Observation du trafic et assistance à l'analyse |
| OpenRouter / NVIDIA NIM | Fournisseurs LLM hébergés |

Le SOC fonctionne sous Docker sur Ubuntu. ARTEX est déployé dans une VM Ubuntu distincte (KVM/libvirt). Les interfaces sont maintenues dans le périmètre du laboratoire. Le projet principal comporte 15 règles de détection personnalisées et cinq playbooks de réponse testés en laboratoire.

## 3. Validation et observations

| Cas | Observation | Conclusion et limites |
|---|---|---|
| Connectivité du laboratoire | Port de service local accessible depuis l'environnement ARTEX (test ponctuel Nmap) | Connectivité du service confirmée à cet instant ; pas d'inventaire exhaustif. |
| En-têtes HTTP | Réponse HTTP 200 et présence de plusieurs en-têtes de sécurité | Observation de configuration, pas audit complet de sécurité. |
| Corrélation HTTP | Alerte Wazuh 110001 (niveau 5), observée après un test HTTP contrôlé | Validation de l'ingestion des journaux web et de la détection. |
| SQL Injection | Règle 110010, niveau 10, T1190, HTTP 200 ; réponse de 30 octets | Détection d'un motif suspect, exploitation non démontrée. |
| Path Traversal | Règle 110011, niveau 9, T1083, HTTP 200 ; réponse de 9 984 octets | Détection d'un motif suspect. Même taille observée que la page d'accueil ; contenu identique non prouvé. |
| Rendu HTML | Un marqueur HTML inoffensif apparaît en gras dans les résultats | Rendu observé ; aucune exécution JavaScript ni XSS confirmée. |
| Contrôle d'accès | Observation de deux sessions de test et de paniers distincts | Parcours fonctionnels observés ; aucun contournement d'autorisation démontré. |

### Preuves conservées

Les liens ci-dessous supposent que les quatre captures sont déposées dans le dossier `captures/` à la racine du dépôt. Les autres résultats sont consignés comme observations issues des sorties de laboratoire, sans prétendre disposer d'une capture supplémentaire.

#### Connectivité ARTEX

![Validation de la connectivité du service local](../captures/48-artex-nmap-reconnaissance.png)

#### Corrélation HTTP dans Wazuh

![Corrélation HTTP](../captures/54-wazuh-http-correlation.png)

#### Investigation de l'événement HTTP

![Détails de l'événement HTTP](../captures/55-wazuh-http-event-investigation.png)

#### Détection SQL Injection

![Alerte Wazuh 110010](../captures/60-wazuh-sqli-alert.png)

## 4. Investigation SOC

Pour les alertes 110010 et 110011, le niveau de la règle représente la sévérité configurée, et non la gravité d'un impact démontré. Le statut HTTP 200 indique que le serveur a répondu avec succès au sens du protocole ; il ne prouve ni une exploitation réussie ni un blocage.

La qualification retenue est : **événements détectés pendant des tests contrôlés, impact non démontré**. Une investigation complète nécessiterait le rapprochement des journaux applicatifs, des alertes réseau, des horaires de test et des réponses HTTP conservées. Aucune compromission n'est revendiquée.

Le mapping T1190 de la règle 110010 représente une tentative d'exploitation applicative dans ce scénario. Le mapping T1083 de la règle 110011, lié à la découverte de fichiers, mérite une revue : le seul motif HTTP ne démontre pas une énumération de fichiers. T1190 peut être envisagé si le scénario modélise une tentative d'accès initial par exploitation d'une application exposée. La règle n'a pas été modifiée dans cette étude.

Références : [MITRE ATT&CK T1190](https://attack.mitre.org/techniques/T1190/) · [MITRE ATT&CK T1083](https://attack.mitre.org/techniques/T1083/).

## 5. Fournisseurs LLM : expérimentation

| Fournisseur | Résultat observé | Limite |
|---|---|---|
| OpenRouter | Connexion auparavant validée, clé renouvelée après expiration ; deux analyses textuelles réalisées avec ARTEX | Erreur HTTP 401 liée à l'ancienne clé. Modèle exact non consigné dans les résultats fournis. |
| NVIDIA NIM | Compte et clé créés ; profil chargé dans ARTEX. Inkling 2 Small a répondu au test arithmétique dans le Playground en environ une minute | GPT-OSS 120B retiré (HTTP 410 selon le message API). Nemotron 3.5 Bolt E4B temporairement indisponible. Réponse ARTEX avec NVIDIA non validée. |

Cette expérimentation documente des contraintes opérationnelles de disponibilité et de latence. Elle ne constitue pas un benchmark comparatif de qualité entre les fournisseurs : les mêmes scénarios SOC n'ont pas été achevés avec NVIDIA. Les clés API ne sont pas incluses dans ce document ni dans le dépôt.

## 6. Évaluation de l'assistance IA

Deux analyses textuelles ont été réalisées via ARTEX à partir d'informations fournies, sans demande d'exécution de commandes, de scan ou d'accès à un système.

| Scénario | Note pédagogique | Points forts | Limites |
|---|---:|---|---|
| Analyse des alertes SQLi et Path Traversal | 92/100 | Distinction entre détection et compromission ; identification des preuves manquantes ; revue MITRE | Le blocage ne peut pas être affirmé ; une taille de réponse identique n'établit pas l'identité du contenu ; présence d'un WAF non établie. |
| Évaluation de la couverture SOC | 82/100 | Forces, hypothèses d'angles morts, KPI, plan d'amélioration | Ingestion Suricata/Squid déjà démontrée mais non détaillée dans le prompt ; corrélation temporelle existante ; UEBA disproportionnée et objectifs chiffrés sans référence initiale. |
| **Moyenne** | **87/100** | | |

Il s'agit d'une appréciation humaine qualitative des deux réponses, et non d'une certification ou d'une mesure statistique de la fiabilité du modèle. La note ne mesure ni autonomie offensive ni efficacité de détection.

## 7. Perspectives d'amélioration

| Priorité | Action |
|---|---|
| P1 | Surveiller l'espace disque, la rotation des journaux et la disponibilité des sources de collecte. |
| P1 | Anonymiser les événements et exclure les secrets avant toute transmission à un LLM externe. |
| P2 | Consolider la corrélation des événements et documenter les mappings MITRE. |
| P2 | Constituer un corpus d'événements qualifiés pour mesurer la précision des règles et les faux positifs. |
| P2 | Conserver les prompts, les réponses, les références de preuve et les validations humaines. |
| P3 | Évaluer Zeek ou UEBA sur une infrastructure disposant de ressources suffisantes. |

Les métriques envisagées sont MTTD (temps de détection), MTTA (temps de prise en charge), MTTR (temps de réponse ou de résolution selon la définition retenue), précision des alertes et disponibilité de la collecte. Aucune valeur non mesurée n'est présentée comme un résultat.

## 8. Compétences acquises

- Analyse et qualification d'alertes SIEM.
- Exploitation et corrélation de journaux HTTP et réseau.
- Lecture des mappings MITRE ATT&CK et identification de leurs limites.
- Intégration et diagnostic de services API LLM.
- Évaluation critique de rapports générés par IA.
- Gestion de la confidentialité, des ressources et de la documentation technique.

## Conclusion

L'étude complémentaire confirme l'intérêt d'ARTEX comme support d'observation et d'analyse défensive. L'analyste conserve la responsabilité de la qualification, des preuves, de la décision et de la validation des recommandations. Les principaux résultats sont documentés et les limites sont explicites, notamment l'absence de preuve de compromission et l'évaluation incomplète de NVIDIA NIM.
