# AEGIS SOC - Architecture globale

```mermaid
flowchart TB
    subgraph HOST["Ubuntu - Infrastructure SOC"]
        subgraph TARGET["Docker - aegis-target"]
            WEB["OWASP Juice Shop"]
            PROXY["Squid Proxy"]
            AGENT["Wazuh Agent"]
        end

        IDS["Suricata IDS - Host Network"]
        LINUX["Linux Auth et Syslog"]
        FIM["Fichiers FIM"]
        AR["Active Response Python"]

        subgraph SOC["Wazuh Single Node"]
            MGR["Wazuh Manager"]
            IDX["Wazuh Indexer"]
            DASH["Wazuh Dashboard"]
        end

        WEB -->|Access logs| AGENT
        WEB -.->|Trafic observe| IDS
        IDS -->|EVE JSON| AGENT
        PROXY -->|Access logs| AGENT
        LINUX --> AGENT
        FIM --> AGENT
        AGENT --> MGR
        MGR --> IDX --> DASH
        MGR -->|Via agent| AR
    end

    subgraph VM["VM ARTEX"]
        ARTEX["ARTEX"]
        BROWSER["Shared Browser"]
        ARTEX --> BROWSER
    end

    LLM["OpenRouter LLM"]
    ANALYST["Analyste SOC"]

    ARTEX <--> LLM
    BROWSER -->|Socat et SSH| WEB
    DASH --> ANALYST

    classDef blue fill:#e8f1ff,stroke:#2563eb,color:#172554
    classDef green fill:#ecfdf5,stroke:#059669,color:#064e3b
    classDef purple fill:#f3e8ff,stroke:#9333ea,color:#581c87

    class MGR,IDX,DASH,AGENT blue
    class WEB,IDS,PROXY,FIM,AR,LINUX green
    class ARTEX,BROWSER,LLM purple
```

## Principes de securite

- Services publies sur localhost.
- ARTEX deploye dans une VM distincte.
- Collecte centralisee des evenements.
- Reponses automatiques limitees au laboratoire.
- Infrastructure versionnee avec Git.

## Limites

Suricata utilise le reseau hote en mode IDS.
Isolation reseau complete de la VM ARTEX a valider.
