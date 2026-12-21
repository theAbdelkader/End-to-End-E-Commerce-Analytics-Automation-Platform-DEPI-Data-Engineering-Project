# 🚀 End-to-End E-Commerce Analytics & Automation Platform

Transforming raw e-commerce data into reliable, analytics-ready business intelligence.

![Apache Hop](https://img.shields.io/badge/Apache%20Hop-2.19-FF6D00?style=flat-square) ![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16%2B-336791?style=flat-square&logo=postgresql&logoColor=white) ![Power BI](https://img.shields.io/badge/Power%20BI-Analytics-F2C811?style=flat-square) ![SQL](https://img.shields.io/badge/SQL-Data%20Warehouse-4479A1?style=flat-square)

🌐 **[Live Project Website — The Parcel Journey 3D](https://theabdelkader.github.io/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project/The_Parcel_Journey_3D.html)** | 📂 **[GitHub Repository](https://github.com/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project)**

## 📌 Project Overview

An end-to-end data engineering and business intelligence platform developed as part of the Digital Egypt Pioneers Initiative (DEPI). The platform processes the Brazilian Olist e-commerce dataset through Apache Hop, stores curated data in PostgreSQL, and delivers analytical insights through Power BI.

## 🏗️ Architecture

```mermaid
flowchart TD
 A["Olist · 9 CSV files"] --> B["Apache Hop · 8 cleaning pipelines"]
 B --> C["PostgreSQL 16+ · cleaned_build"]
 C --> D["Hop · 5 dimensions and 1 fact"]
 D --> E["warehouse_build"]
 E --> F["analytics_build · 6 views"]
 F --> G["Validate and publish in ecommerce_analytics"]
 G --> H["Power BI · separate refresh"]
```

The platform uses direct raw-to-cleaned processing without a persistent raw staging schema. Apache Hop orchestrates transformations and data loading; SQL supports schema definition, analytical queries, indexes, validation and operational logging.

<details>
<summary>View logical architecture</summary>

```mermaid
flowchart LR
    A[Raw CSV Files] --> B[Apache Hop Cleaning]
    B --> C[Cleaned Schema]
    C --> D[Apache Hop Warehouse Loading]
    D --> E[Star Schema Warehouse]
    E --> F[Analytics Views]
    E --> G[Power BI]
    F -. Reporting Layer .-> G
```

</details>

## ⚙️ ETL Workflow

### Master ETL Workflow

```mermaid
flowchart TD
 A["Acquire single run slot"] --> B["Clear candidate objects and create tables"]
 B --> C["Clean data"] --> D{"Cleaned gate"}
 D -->|Pass| E["Load dimensions and fact"] --> F{"Warehouse gate"}
 F -->|Pass| G["Index, analyze and create views"] --> H{"Analytics gate"}
 H -->|Pass| I["Publish and log success in one transaction"]
 D -->|Fail| J["Log failure and abort"]
 F -->|Fail| J
 H -->|Fail| J
 I -->|SQL failure| J
```

| Phase | Responsibility | Technology |
|---|---|---|
| Extraction | Read source CSV files | Apache Hop |
| Transformation | Standardize, clean and validate source records | Apache Hop |
| Cleaned Layer | Store curated relational datasets | PostgreSQL |
| Warehouse Loading | Resolve dimension keys and populate dimensions and facts | Apache Hop |
| Quality Gates | Validate completeness, integrity and financial consistency | Hop / SQL |
| Reporting | Deliver business metrics and interactive analysis | Power BI / SQL |

The master workflow coordinates a full reload. Data population is performed through Hop pipelines rather than standalone SQL insertion scripts.

### Data Cleaning & Warehouse Loading

```mermaid
flowchart TD
 A["Geolocation → Customers → Sellers"] --> B["Products + product_category_name_translation.csv"]
 B --> C["Orders → Items → Payments → Reviews"]
 C --> D{"Cleaned gate"}
 D -->|Pass| E["Geolocation → Customers → Products"]
 E --> F["Sellers → Date → Order items fact"]
 F --> G{"Warehouse gate"}
```

The ETL implementation contains eight cleaning pipelines and six warehouse loading pipelines.

## ⭐ Data Warehouse Design

```mermaid
erDiagram
 dim_customers ||--o{ fact_order_items : customer_key
 dim_sellers ||--o{ fact_order_items : seller_key
 dim_products ||--o{ fact_order_items : product_key
 dim_date ||--o{ fact_order_items : purchase_date_key
 dim_geolocation ||--o{ fact_order_items : customer_geo_key
 dim_geolocation ||--o{ fact_order_items : seller_geo_key
 dim_customers {
 int customer_key PK
 varchar customer_id UK
 varchar customer_unique_id
 }
 dim_sellers {
 int seller_key PK
 varchar seller_id UK
 }
 dim_geolocation {
 int geo_key PK
 varchar zip_code_prefix UK
 varchar city
 varchar state
 }
 fact_order_items {
 bigint fact_id PK
 int purchase_date_key PK,FK
 varchar order_id
 int order_item_id
 int customer_key FK
 int product_key FK
 int seller_key FK
 int customer_geo_key FK
 int seller_geo_key FK
 varchar order_status
 numeric price
 numeric freight_value
 int review_score
 }
```

The dimensional model uses an order-item grain: one fact record per unique combination of `order_id` and `order_item_id`.

Geography is modeled as a role-playing dimension for customer and seller locations.

<details>
<summary>View logical warehouse relationships</summary>

```mermaid
erDiagram
    DIM_CUSTOMERS ||--o{ FACT_ORDER_ITEMS : customer
    DIM_PRODUCTS ||--o{ FACT_ORDER_ITEMS : product
    DIM_SELLERS ||--o{ FACT_ORDER_ITEMS : seller
    DIM_DATE ||--o{ FACT_ORDER_ITEMS : purchase_date
    DIM_GEOLOCATION ||--o{ FACT_ORDER_ITEMS : customer_geography
    DIM_GEOLOCATION ||--o{ FACT_ORDER_ITEMS : seller_geography
```

</details>

| Warehouse table | Observed row count |
|---|---:|
| `dim_customers` | 99,442 |
| `dim_products` | 32,952 |
| `dim_sellers` | 3,096 |
| `dim_geolocation` | 19,016 |
| `dim_date` | 1,096 |
| `fact_order_items` | 112,650 |

## 🛡️ Data Quality & Validation

Historical validation before the release changes. The current suite has 50 checks and needs a fresh run.

| Total tests | Passed | Warnings | Failed |
|---:|---:|---:|---:|
| 40 | 37 | 3 | 0 |

Validation covers duplicate keys, fact grain, missing references, dimension mapping, row counts, partition placement, review mapping, financial reconciliation and analytics consistency.

The three non-blocking warnings were:

| Check | Reported violations |
|---|---:|
| Missing reviews | 942 |
| Unknown customer geography | 302 |
| Unknown seller geography | 253 |

These warnings remain visible for investigation rather than being silently discarded. Independent CSV reconciliation found 749 item-bearing orders without reviews and 156 customer and 7 seller ZIP prefixes missing from the location data.

### Financial Reconciliation

| Metric | Observed value (BRL where applicable) |
|---|---:|
| Fact rows | 112,650 |
| Unique order items | 112,650 |
| Total item price | 13,591,643.70 |
| Total freight | 2,251,909.54 |
| Item price + freight (project GMV definition) | 15,843,553.24 |

## ⚡ Performance Optimization

- Annual fact table partitioning by purchase date.
- Indexed warehouse keys and selected analytical access paths.
- PostgreSQL query-plan inspection using `EXPLAIN (ANALYZE, BUFFERS)`.
- Verified partition pruning for a year-filtered analytical query and index scans for order lookups.

| Fact partition | Observed rows |
|---|---:|
| 2016 | 370 |
| 2017 | 50,864 |
| 2018 | 61,416 |
| Default | 0 |

A multi-dimension aggregation showed approximately 599 ms at the top execution-plan node before memory tuning and 343 ms in a subsequent tuned run. The latter used a single hash aggregation batch without the previously observed disk spill. These are local observations, not controlled benchmark averages or guaranteed production performance.

## 📊 Business Intelligence

The Power BI report contains three analytical pages:

| Page | Analytical focus |
|---|---|
| Olist Sales Overview | Revenue, orders, customers, review scores and monthly trends |
| Geography | Regional sales, freight costs and cross-state activity |
| Loyalty System | Customer tiers, loyalty points, membership and spending by tier |

The intended loyalty visualization replaces individual customer identifiers with aggregated spending by loyalty tier. Verify the revised report opens and refreshes successfully before distribution. Dashboard measures may use different business filters from warehouse-wide totals and should be reconciled accordingly.

## 📂 Repository Structure

```text
.
├── data/
│   └── raw/
├── hop_pipelines/
│   ├── 00_ecommerce_etl.hwf
│   ├── 01_cleaning/
│   └── 02_warehouse/
├── sql/
│   ├── CREATE_DATABASE.sql
│   ├── SETUP_ALL.sql
│   ├── 01_schema/
│   ├── 02_performance/
│   ├── 03_analytics/
│   ├── 04_operations/
│   └── 05_validation/
├── metadata/
├── Dashboard/
│   └── Dashboard_Loyalty.pbix
├── diagrams/  (historical artwork only, use the embedded diagrams above)
├── docs/
├── project-config.json
├── The_Parcel_Journey_3D.html
└── README.md
```

## 💻 Quick Start

### 1. Create the database

In pgAdmin, connect to the `postgres` database and execute `sql/CREATE_DATABASE.sql` separately with autocommit enabled. Use a dedicated database named `ecommerce_analytics`.

### 2. Initialize the database (optional)

Connect to `ecommerce_analytics` and execute `sql/SETUP_ALL.sql` if you need to initialize the empty database objects separately. The master workflow also creates its required tables. Do not execute every SQL file manually.

### 3. Configure Apache Hop

Register the repository root as a Hop project using `project-config.json`. Test the `PostgreSQL_Ecommerce` connection.

| Setting | Local configuration |
|---|---|
| Host | `localhost` |
| Port | `5432` |
| Database | `ecommerce_analytics` |
| Username | `postgres` |
| Password | Your local PostgreSQL password |

Keep credentials out of version control. Set `DB_PASSWORD` locally before starting Hop. Verify both inherited local run configurations.

### 4. Execute the master workflow

Open `hop_pipelines/00_ecommerce_etl.hwf` and execute it using the `local` run configuration.

> Run only the master workflow. Reserve the *_build and *_previous schemas for this project. Read [the release guide](RELEASE.md) before running. Use a separate PostgreSQL instance with database ecommerce_analytics for drills.

### 5. Validate the results

Run `sql/05_validation/01_validation.sql` and `sql/05_validation/RUN_ALL_TESTS.sql` in pgAdmin after successful loading. The expected fact count for the bundled dataset is **112,650**. Investigate any failed checks and review warnings before using the reporting layer.

### 6. Connect Power BI

Open `Dashboard/Dashboard_Loyalty.pbix`, update the PostgreSQL source to `ecommerce_analytics`, replace any legacy `cleaned.stg_*` references with the corresponding cleaned tables, and refresh. Validate relationships, measures, filters and all three report pages before publishing.

## 🛠️ Technology Stack

| Technology | Purpose |
|---|---|
| Apache Hop 2.19 | ETL orchestration and data transformations |
| PostgreSQL 16+ | Relational storage and dimensional warehouse |
| SQL | DDL, analytics, performance and quality validation |
| Power BI | Semantic modeling and interactive reporting |
| Git & GitHub | Version control and collaboration |

## 📚 Dataset

Brazilian E-Commerce Public Dataset by Olist — historical e-commerce records covering orders, customers, products, sellers, payments, reviews and geography.

[Olist dataset on Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

## 👥 Project Context

Developed as part of the **Digital Egypt Pioneers Initiative (DEPI) — Data Engineering Track**.

The project demonstrates an integrated approach to ETL automation, dimensional modeling, data quality, database performance and business intelligence.