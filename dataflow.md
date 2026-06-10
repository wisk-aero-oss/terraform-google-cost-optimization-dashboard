# Dataflow diagram

``` mermaid
flowchart TD
    %% Style Definitions
    classDef source fill:#ECEFF1,stroke:#607D8B,stroke-width:2px,color:#37474F;
    classDef processing fill:#FFF8E1,stroke:#FFB300,stroke-width:2px,color:#5D4037;
    classDef udf fill:#E8F5E9,stroke:#4CAF50,stroke-width:2px,color:#1B5E20;
    classDef table fill:#E1F5FE,stroke:#0288D1,stroke-width:2px,color:#01579B;
    classDef view fill:#F3E5F5,stroke:#9C27B0,stroke-width:2px,color:#4A148C;
    classDef viz fill:#E0F2F1,stroke:#009688,stroke-width:2px,color:#004D40;

    subgraph Sources [1. Raw Ingestion Layer]
        S1[(Raw Billing Export Table)]:::source
        S2[(Raw Pricing Export Table)]:::source
        S3[(Raw Recommendations Table)]:::source
    end

    subgraph Processors [2. Processing & Aggregation]
        D1[DTS Job: co_billing]:::processing
        D2[DTS Job: co_pricing]:::processing
        D3[DTS Job: co_recommendations]:::processing
        UDF[Helper UDFs: ItemSpec / Recategorize]:::udf
    end

    subgraph Targets [3. Target Tables]
        T1[(co_billing_data Table)]:::table
        T2[(co_pricing_data Table)]:::table
        T3[(co_recommendations_data Table)]:::table
    end

    subgraph Views [4. Native BigQuery Views]
        V1[billing_dashboard_view]:::view
        V2[co_dashboard_view]:::view
        V3[co_recommendations_view]:::view
    end

    subgraph Visualization [5. Looker Studio Dashboard]
        LS[Looker Studio Interactive Report]:::viz
    end

    %% Data Flow Connections
    S1 --> D1
    S1 --> D2
    S2 --> D2
    UDF -.->|Applied During Query| D2

    D1 -->|Daily Truncate/Write| T1
    D2 -->|Daily Truncate/Write| T2

    S3 --> D3
    D3 -->|Daily Truncate/Write| T3

    T1 --> V1
    T1 --> V2
    T2 --> V2
    T3 --> V3

    V1 -->|Looker BigQuery Connector| LS
    V2 -->|Looker BigQuery Connector| LS
    V3 -->|Looker BigQuery Connector| LS
```
