# AEGIS SOC - ARTEX Purple Team

```mermaid
flowchart LR
    subgraph RED["Audit assiste par IA"]
        USER["Operateur"]
        ARTEX["ARTEX"]
        LLM["OpenRouter"]
        TASK["Tasks et Agents"]
        BROWSER["Shared Browser"]
        TRAFFIC["Traffic Recording"]
        FIND["Findings"]

        USER --> ARTEX
        ARTEX <--> LLM
        ARTEX --> TASK --> FIND
        ARTEX --> BROWSER
        BROWSER -.-> TRAFFIC
    end

    subgraph LAB["Laboratoire autorise"]
        TUNNEL["Socat et SSH"]
        WEB["OWASP Juice Shop"]
        BROWSER --> TUNNEL --> WEB
    end

    subgraph BLUE["Blue Team"]
        LOGS["Access logs"]
        AGENT["Wazuh Agent"]
        MGR["Wazuh Manager"]
        ALERT["Alertes SOC"]
        SOC["Analyste SOC"]

        WEB --> LOGS --> AGENT --> MGR --> ALERT --> SOC
    end

    FIND -.-> REVIEW["Validation humaine"]
    SOC --> REVIEW
    TRAFFIC -.-> REVIEW

    classDef red fill:#fef2f2,stroke:#dc2626,color:#7f1d1d
    classDef blue fill:#eff6ff,stroke:#2563eb,color:#172554
    classDef purple fill:#f3e8ff,stroke:#9333ea,color:#581c87

    class ARTEX,TASK,BROWSER,FIND,TRAFFIC red
    class AGENT,MGR,ALERT,SOC,LOGS blue
    class REVIEW,LLM purple
```

## Resultats

- Communication avec OpenRouter validee.
- Acces a Juice Shop depuis ARTEX.
- Enregistrement du trafic HTTP.
- Correlation des requetes Web avec Wazuh.
- Orchestration multi-agents.
- Production dun Finding de criticite faible.

## Limites

Finding non verifie et mission suspendue.
Objectif de la mission non valide.
Pentesting autonome et isolation reseau complete
a approfondir dans une etude complementaire.
