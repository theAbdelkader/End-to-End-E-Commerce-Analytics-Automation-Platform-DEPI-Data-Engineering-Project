# 🚀 End-to-End E-Commerce Analytics & Automation Platform

<div align="center">

### Transforming Raw E-Commerce Data into Actionable Business Intelligence

An end-to-end Data Engineering and Analytics solution built with **Apache Hop, PostgreSQL, SQL, and Power BI**, developed as part of the **Digital Egypt Pioneers Initiative (DEPI)**.

[![Apache Hop](https://img.shields.io/badge/Apache%20Hop-2.19.0-blue?style=for-the-badge)](https://hop.apache.org/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16%2B-336791?style=for-the-badge&logo=postgresql&logoColor=white)](https://www.postgresql.org/)
[![Power BI](https://img.shields.io/badge/Power%20BI-Analytics-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)](https://powerbi.microsoft.com/)
[![SQL](https://img.shields.io/badge/SQL-Data%20Engineering-4479A1?style=for-the-badge&logo=mysql&logoColor=white)](https://www.postgresql.org/)

</div>

---
</div>

---

## 🌐 Live Demo

🚀 **Explore the live project website:**

**[Click here to view the project](https://theabdelkader.github.io/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project/The_Parcel_Journey_3D.html)**

---

## 📌 Table of Contents

- [🌟 Project Overview](#-project-overview)
- [✨ Key Highlights](#-key-highlights)
- [🏗️ Architecture & Data Warehouse Design](#️-architecture--data-warehouse-design)
- [⭐ Star Schema & Role-Playing Dimensions](#-star-schema--role-playing-dimensions)
- [📊 Semantic Reporting Layer](#-semantic-reporting-layer)
- [🔄 Power BI Relationship Design](#-power-bi-relationship-design)
- [🚀 ETL Pipeline & Implementation Phases](#-etl-pipeline--implementation-phases)
- [🛠️ Technology Stack](#️-technology-stack)
- [📂 Repository Structure](#-repository-structure)
- [💻 Quick Start & Installation](#-quick-start--installation)
- [👥 Project Team & Credits](#-project-team--credits)

---

## 🌟 Project Overview

This repository contains an **End-to-End E-Commerce Data Engineering & Analytics Platform**, developed as part of the **Digital Egypt Pioneers Initiative (DEPI)**.

The project transforms raw, multi-source Brazilian E-Commerce data from the **Olist dataset** into a structured, analytics-ready data warehouse and business intelligence solution.

The platform implements a complete data engineering workflow:

1. **Data Ingestion:** Extracting raw CSV datasets using Apache Hop.
2. **Data Staging:** Loading source data into structured PostgreSQL staging tables.
3. **Data Cleaning:** Standardizing, validating, and deduplicating records.
4. **Data Warehousing:** Building a partitioned, role-playing Star Schema.
5. **Data Optimization:** Applying indexing, database statistics, and quality validation.
6. **Business Intelligence:** Exposing analytical SQL views for Power BI dashboards.

The solution follows a layered, Medallion-inspired architecture:

`staging → cleaned → warehouse → analytics`

---

## ✨ Key Highlights

| Feature | Description |
|---|---|
| 🏗️ Layered Architecture | Separates raw ingestion, cleaned data, warehouse modeling, and analytics. |
| 🌍 Role-Playing Geolocation | Uses two geographical foreign keys to analyze customer and seller locations through one shared dimension. |
| ⚡ Partitioned Data Warehouse | Implements annual `RANGE` partitioning on the central fact table. |
| 🛡️ Data Quality & Integrity | Enforces grain uniqueness, unknown members, reconciliation checks, and automated quality gates. |
| 📊 Fan-Out-Safe Analytics | Separates order-level aggregations from item-level facts to prevent metric inflation. |
| 🔄 ETL Orchestration | Automates extraction, transformation, and loading using Apache Hop 2.19.0. |
| 📝 ETL Monitoring | Tracks pipeline executions through a dedicated `etl_run_log` table. |
| 📈 Power BI Integration | Provides business-ready analytical views for interactive reporting. |

### 🛡️ Production-Hardened Warehouse (v2)

The warehouse incorporates several reliability and performance improvements:

- Enforced fact-table grain uniqueness using `uq_fact_grain`.
- Annual `RANGE` partitioning for `fact_order_items` (2016–2018).
- `-1` (`UNKNOWN`) surrogate members to eliminate NULL foreign keys.
- Automated pre-commit data quality gates.
- ETL execution monitoring and auditing through `etl_run_log`.
- Fan-out-safe review aggregation and analytical calculations.

---

## 🏗️ Architecture & Data Warehouse Design

The solution uses PostgreSQL as its central data platform, organizing information into four logical schemas.

| Schema | Layer | Purpose |
|---|---|---|
| `staging` | Raw / Bronze-inspired | Stores ingested source data. |
| `cleaned` | Cleaned / Silver-inspired | Contains standardized and deduplicated records. |
| `warehouse` | Warehouse / Gold-inspired | Implements the analytical Star Schema. |
| `analytics` | Semantic Layer | Exposes business-ready SQL views for reporting. |

### 🔄 End-to-End Data Flow

```mermaid
flowchart LR
    A["📁 Raw Olist CSV Data"]
    B[("🗄️ Staging Schema")]
    C[("🧹 Cleaned Schema")]
    D[("⭐ Warehouse Schema")]
    E["⚡ Database Optimization"]
    F[("📊 Analytics Schema")]
    G["📈 Power BI Dashboard"]

    A -->|"Apache Hop Ingestion"| B
    B -->|"Cleaning & Standardization"| C
    C -->|"Warehouse ETL & Quality Gates"| D
    D -->|"Indexes & ANALYZE"| E
    E -->|"Semantic SQL Views"| F
    F -->|"Direct / Import Connection"| G

    style A fill:#243447,color:#fff
    style B fill:#28527a,color:#fff
    style C fill:#287271,color:#fff
    style D fill:#5b4b8a,color:#fff
    style E fill:#8a5a44,color:#fff
    style F fill:#287a60,color:#fff
    style G fill:#b38b00,color:#fff
```

---

## ⭐ Star Schema & Role-Playing Dimensions

The Data Warehouse is built around a centralized **Star Schema** inside the PostgreSQL `warehouse` schema.

### 📌 Central Fact Table

The `fact_order_items` table serves as the central fact table, containing **112,650 unique order items**.

Its grain is defined as:

> One row per ordered item.

The fact table connects business dimensions through surrogate keys and contains the core transactional measures required for analytical reporting.

### 🌍 Role-Playing Geolocation Architecture

The geolocation dimension follows a **Role-Playing Dimension** design, allowing the same physical dimension to serve two different business roles.

Two foreign keys are implemented in `fact_order_items`:

- `customer_geo_key`: Identifies the customer's geographical location.
- `seller_geo_key`: Identifies the seller's geographical location.

Both keys reference the same `dim_geolocation` table.

This architecture enables geographical analysis from both perspectives, including:

- Customer and seller geographical distribution.
- Same-state vs. cross-state logistics.
- Regional shipping and delivery analysis.

It also avoids introducing unnecessary dimension-to-dimension relationships.

### 📊 Data Warehouse Tables

| Table | Type | Description | Key Features |
|---|---|---|---|
| `fact_order_items` | Fact Table | One row per ordered item (112,650 records). | Annual RANGE partitions (2016–2018), dual geolocation keys, `price`, `freight_value`, `review_score`. |
| `dim_customers` | Dimension | Customer demographic profiles. | Surrogate `customer_key`, `-1` Unknown member, natural `customer_id`, unique `customer_unique_id`. |
| `dim_products` | Dimension | Product catalog and category information. | Translated categories (`category_name_en`, `category_name_pt`), physical dimensions. |
| `dim_sellers` | Dimension | Marketplace seller profiles. | Surrogate `seller_key`, `-1` Unknown member, natural `seller_id`. |
| `dim_date` | Dimension | Continuous calendar dimension. | Smart Date Keys (`YYYYMMDD`), year, quarter, month, day, day name, `is_weekend`. |
| `dim_geolocation` | Role-Playing Dimension | Consolidated geographical lookup. | Surrogate `geo_key`, `-1` Unknown member, zip code prefix, city, state. |
| `etl_run_log` | Operational Metadata | ETL execution monitoring and audit log. | `run_id`, execution status, timestamps, `fact_rows`, revenue reconciliation. |

---

## 📊 Semantic Reporting Layer

To simplify analytical queries and prevent fan-out issues across different data grains, the platform exposes **six SQL views** through the PostgreSQL `analytics` schema.

| View | Business Purpose | Key Metrics & Features |
|---|---|---|
| `vw_sales_obt` | Comprehensive sales analysis. | Denormalized item-level data, all dimensions, Same State / Cross State shipping flags. |
| `vw_monthly_kpis` | Monthly business performance. | Orders, GMV, AOV, review scores, MoM revenue growth using SQL window functions. |
| `vw_category_performance` | Product category analysis. | Category revenue, market share %, freight-to-price ratio, average ratings. |
| `vw_seller_performance` | Seller performance monitoring. | Seller scorecards and three performance tiers. |
| `vw_customer_retention` | Customer behavior and retention. | CLV, customer tenure, One-Time vs. Repeat Customer segmentation. |
| `vw_order_logistics_payments` | Order-level logistics and payment analysis. | Delivery SLAs, actual delivery days, estimated delivery delays, payment methods and installments. |

### 🏆 Seller Performance Segmentation

The seller performance view classifies sellers into three business tiers:

| Tier | Segment | Revenue |
|---|---|---|
| Tier 1 | Enterprise | ≥ 50K |
| Tier 2 | Growth | 10K–50K |
| Tier 3 | Long-Tail | < 10K |

### 🛡️ Preventing Metric Inflation

A key design consideration is maintaining the correct data grain across analytical calculations.

Order-level metrics, including payments and delivery SLAs, are aggregated separately from item-level facts.

This prevents **fan-out duplication** and ensures accurate business metrics when reporting through Power BI.

---

## 🔄 Power BI Relationship Design

The Power BI semantic model follows a controlled relationship structure:

1. Dimension tables connect directly to the central fact table using `1:Many` relationships with single-direction filtering.
2. No direct relationships exist between `dim_customers`, `dim_sellers`, and `dim_geolocation`.
3. The `dim_geolocation` dimension serves two business roles through `customer_geo_key` and `seller_geo_key`.
4. Geographical analysis can be implemented through controlled inactive relationships using DAX `USERELATIONSHIP`, or through pre-joined attributes exposed by `analytics.vw_sales_obt`.

This design helps maintain a clear filter context and avoids ambiguous relationship paths.

---

## 🚀 ETL Pipeline & Implementation Phases

The project is organized into five major implementation phases.

### 📍 Project Implementation Progress

- [x] **Phase 1 — Ingestion & Staging**
  - Bulk loading raw Olist datasets using Apache Hop workflows.
  - Initializing the PostgreSQL `staging` schema.

- [x] **Phase 2 — Data Cleaning & Standardization**
  - Trimming and standardizing string values.
  - Standardizing zip codes.
  - Handling NULL values and newline characters.
  - Translating product categories.
  - Deduplicating records.
  - Loading standardized data into `cleaned`.

- [x] **Phase 3 — Data Warehouse Modeling (v2)**
  - Implementing partitioned warehouse DDL.
  - Building the Role-Playing Geolocation architecture.
  - Creating `-1` UNKNOWN dimension members.
  - Implementing fan-out-safe review aggregation.
  - Introducing automated pre-commit quality gates.

- [x] **Phase 4 — Database Optimization & QA Validation**
  - Implementing foreign key and slicer indexing.
  - Refreshing planner statistics using `ANALYZE`.
  - Executing full reconciliation and integrity checks through `04_validation.sql`.

- [x] **Phase 5 — Semantic Layer & Business Analytics**
  - Creating six analytical SQL views.
  - Verifying business KPIs.
  - Preparing interactive Power BI reporting.

---

## 🛠️ Technology Stack

The project combines modern data engineering, database management, and business intelligence technologies.

| Technology | Purpose |
|---|---|
| **Apache Hop 2.19.0** | ETL Pipeline Development & Orchestration |
| **PostgreSQL 16+** | Relational Database & Partitioned Data Warehouse |
| **pgAdmin 4** | Database Administration & Query Execution |
| **SQL** | Data Cleaning, Warehouse Modeling & Analytical Views |
| **Power BI Desktop** | Data Visualization & Business Intelligence |
| **Python 3.13** | Supporting Data Engineering & QA Utilities |
| **Git & GitHub** | Version Control & Team Collaboration |

---

## 📂 Repository Structure

The repository follows a structured organization to keep ETL workflows, SQL scripts, datasets, and documentation easy to navigate.

```text
📦 End-to-End-E-Commerce-Analytics-Automation-Platform
│
├── 📁 Dashboard/
│   └── Power BI (.pbix) reports & themes
│
├── 📁 data/
│   └── Raw Olist E-Commerce CSV datasets
│
├── 📁 diagrams/
│   ├── ERD.pdf
│   ├── ERD.png
│   ├── StarSchema.pdf
│   ├── StarSchema.png
│   └── StarSchema.svg
│
├── 📁 hop_pipelines/
│   └── Numbered Apache Hop ETL pipelines & workflows (00–28)
│
├── 📁 metadata/
│   └── Apache Hop project & relational metadata
│
├── 📁 sql/
│   ├── 00_create_staging_tables.sql
│   ├── 00_create_cleaned_tables.sql
│   ├── 01_clean_staging_data.sql
│   ├── 02_create_warehouse_tables.sql
│   ├── 03_populate_warehouse.sql
│   ├── 04_validation.sql
│   ├── 05_optimize_warehouse.sql
│   ├── 06_create_analytics_views.sql
│   └── 07_business_insights.sql
│
├── 📄 Project_Documentation.pdf
├── ⚙️ project-config.json
└── 📘 README.md
```

### 📑 SQL Script Reference

| Script | Description |
|---|---|
| `00_create_staging_tables.sql` | Creates raw staging schema and tables. |
| `00_create_cleaned_tables.sql` | Creates cleaned silver-layer tables. |
| `01_clean_staging_data.sql` | Applies SQL cleaning and standardization rules. |
| `02_create_warehouse_tables.sql` | Creates the Star Schema v2, partitioned fact table, dimensions, and run log. |
| `03_populate_warehouse.sql` | Performs an idempotent transactional warehouse load with quality gates. |
| `04_validation.sql` | Executes read-only warehouse reconciliation and integrity audits. |
| `05_optimize_warehouse.sql` | Creates FK/slicer indexes and refreshes ANALYZE statistics. |
| `06_create_analytics_views.sql` | Creates the six semantic reporting views for Power BI. |
| `07_business_insights.sql` | Provides unified executive KPI and business insight queries. |

---

## 💻 Quick Start & Installation

Follow these steps to set up and run the project locally.

### 📋 Prerequisites

Make sure the following tools are installed:

- PostgreSQL 16+
- pgAdmin 4 or `psql`
- Apache Hop 2.19.0
- Power BI Desktop

### 1️⃣ Clone the Repository

```bash
git clone https://github.com/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project.git

cd End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project
```

### 2️⃣ Create the PostgreSQL Database

Connect to PostgreSQL and execute:

```sql
CREATE DATABASE ECOMMERCE_PLATFORM;
```

### 3️⃣ Initialize Staging & Cleaned Schemas

Run the initialization scripts:

```bash
psql -d ECOMMERCE_PLATFORM -f sql/00_create_staging_tables.sql

psql -d ECOMMERCE_PLATFORM -f sql/00_create_cleaned_tables.sql
```

### 4️⃣ Execute Data Ingestion & Cleaning

Run the numbered Apache Hop pipelines and workflows located in:

```text
hop_pipelines/
```

These workflows handle:

- Ingesting raw CSV datasets into the `staging` schema.
- Cleaning and standardizing source records.
- Loading processed records into the `cleaned` schema.

Alternatively, execute the SQL cleaning script:

```bash
psql -d ECOMMERCE_PLATFORM -f sql/01_clean_staging_data.sql
```

### 5️⃣ Build, Populate & Optimize the Data Warehouse

Execute the warehouse scripts in sequence:

```bash
psql -d ECOMMERCE_PLATFORM -f sql/02_create_warehouse_tables.sql

psql -d ECOMMERCE_PLATFORM -f sql/03_populate_warehouse.sql

psql -d ECOMMERCE_PLATFORM -f sql/05_optimize_warehouse.sql
```

### 6️⃣ Build Analytics Views & Validate

Create the semantic reporting layer and run validation checks:

```bash
psql -d ECOMMERCE_PLATFORM -f sql/06_create_analytics_views.sql

psql -d ECOMMERCE_PLATFORM -f sql/04_validation.sql
```

### 7️⃣ Connect Power BI

Open Power BI Desktop and connect to:

```text
Database: ECOMMERCE_PLATFORM
```

Load the analytical views from the `analytics` schema, or connect directly to the Star Schema tables in `warehouse`.

You can then build interactive dashboards and explore business performance across sales, products, sellers, customers, logistics, and payments.

---

## 👥 Project Team & Credits

Developed collaboratively by the **DEPI Data Engineering Team** as part of the Digital Egypt Pioneers Initiative.

| Team Member |
|---|
| Ahmed Abdelkader |
| Mariam |
| Aya |
| Mahmoud |
| Ismail |

---

<div align="center">

### 💡 Turning Data into Decisions

**From Raw Data to Reliable Insights.**

Built with dedication, collaboration, and a passion for Data Engineering.

⭐ If you find this project interesting, consider giving the repository a star!

</div>
