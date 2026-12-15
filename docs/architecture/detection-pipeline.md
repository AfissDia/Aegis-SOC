# AEGIS SOC - Detection et reponse

```mermaid
flowchart TD
    A["Activite du laboratoire"]

    A --> B1["Logs Web"]
    A --> B2["Logs Linux"]
    A --> B3["Suricata IDS"]
    A --> B4["Squid Proxy"]
    A --> B5["FIM"]

    B1 & B2 & B3 & B4 & B5 --> C["Wazuh Agent"]
    C --> D["Wazuh Manager"]
    D --> E["Decodage"]
    E --> F["Regles de detection"]
    F --> G["Alertes de securite"]

    G --> H["Wazuh Indexer"]
    H --> I["Dashboard SOC"]
    I --> J["Investigation SOC"]

    G --> K{"Regle Active Response ?"}
    K -->|Oui| L["Script Python"]
    K -->|Non| J

    L --> M1["Creation incident"]
    L --> M2["Snapshot SHA256"]
    L --> M3["Quarantaine"]
    L --> M4["Restauration"]
    L --> M5["Collecte de preuves"]

    classDef blue fill:#e8f1ff,stroke:#2563eb,color:#172554
    classDef orange fill:#fff7ed,stroke:#ea580c,color:#7c2d12
    classDef green fill:#ecfdf5,stroke:#059669,color:#064e3b

    class C,D,E,F,H,I,J blue
    class G,K orange
    class L,M1,M2,M3,M4,M5 green
```

## Detection et validation

- 15 regles MITRE ATT&CK.
- 11 regles testees avec des logs controles.
- 4 regles FIM validees sur des modifications reelles.
- 1 regle de validation de collecte Web.
- 5 regles de declenchement Active Response.
- 5 actions de reponse executees avec succes.

## Limites

Les reponses automatiques utilisent des declencheurs
de laboratoire. Leur association aux detections
operationnelles reste a approfondir.
