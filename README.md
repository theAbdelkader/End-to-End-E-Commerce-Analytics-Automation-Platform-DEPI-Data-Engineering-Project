# End-to-End E-Commerce Analytics & Automation Platform

\<h1 align="center">
&#x20; \<br>
&#x20; \<a href="[https://github.com/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project](https://github.com/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project)">
&#x20;   \<img src="staging/StarSchema.png" alt="E-Commerce Role-Playing Star Schema Architecture" width="850">
&#x20; \</a>
&#x20; \<br>
&#x20; \<b>End-to-End E-Commerce Analytics & Automation Platform\</b>
&#x20; \<br>
\</h1>

\<h4 align="center">
&#x20; Enterprise Data Engineering Pipeline built with Apache Hop, PostgreSQL, SQL Star Schema Architecture, and Power BI.
\</h4>

\<p align="center">   \<a href="[https://github.com/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project/stargazers](https://github.com/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project/stargazers)">     \<img src="[https://img.shields.io/github/stars/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project?style=for-the-badge&color=f59e0b](https://img.shields.io/github/stars/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project?style=for-the-badge\&color=f59e0b)" alt="Stars">   \</a>   \<a href="[https://github.com/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project/network/members](https://github.com/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project/network/members)">     \<img src="[https://img.shields.io/github/forks/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project?style=for-the-badge&color=0284c7](https://img.shields.io/github/forks/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project?style=for-the-badge\&color=0284c7)" alt="Forks">   \</a>   \<a href="[https://github.com/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project/blob/main/LICENSE](https://github.com/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project/blob/main/LICENSE)">     \<img src="[https://img.shields.io/github/license/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project?style=for-the-badge&color=10b981](https://img.shields.io/github/license/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project?style=for-the-badge\&color=10b981)" alt="License">   \</a> \</p>

\<p align="center">   \<img src="[https://img.shields.io/badge/PostgreSQL-16%2B-336791?style=for-the-badge&logo=postgresql&logoColor=white](https://img.shields.io/badge/PostgreSQL-16%2B-336791?style=for-the-badge\&logo=postgresql\&logoColor=white)" alt="PostgreSQL">   \<img src="[https://img.shields.io/badge/Apache_Hop-v2.19.0-009688?style=for-the-badge&logo=apache&logoColor=white](https://img.shields.io/badge/Apache_Hop-v2.19.0-009688?style=for-the-badge\&logo=apache\&logoColor=white)" alt="Apache Hop">   \<img src="[https://img.shields.io/badge/Power_BI-Desktop-F2C811?style=for-the-badge&logo=powerbi&logoColor=black](https://img.shields.io/badge/Power_BI-Desktop-F2C811?style=for-the-badge\&logo=powerbi\&logoColor=black)" alt="Power BI">   \<img src="[https://img.shields.io/badge/Python-3.13-3776AB?style=for-the-badge&logo=python&logoColor=white](https://img.shields.io/badge/Python-3.13-3776AB?style=for-the-badge\&logo=python\&logoColor=white)" alt="Python">   \<img src="[https://img.shields.io/badge/Architecture-Role--Playing_Star_Schema-8A2BE2?style=for-the-badge](https://img.shields.io/badge/Architecture-Role--Playing_Star_Schema-8A2BE2?style=for-the-badge)" alt="Role-Playing Architecture"> \</p>

\<p align="center">   \<a href="#-project-overview">Overview\</a> •   \<a href="#-architecture--star-schema-design">Architecture\</a> •   \<a href="#-data-pipeline-phases">Pipeline Phases\</a> •   \<a href="#-tech-stack">Tech Stack\</a> •   \<a href="#-repository-structure">Repository Structure\</a> •   \<a href="#-quick-start--installation">Quick Start\</a> \</p>

---

## 📌 Project Overview

This repository contains an **End-to-End E-Commerce Data Engineering & Analytics Platform** developed as part of the **Digital Egypt Pioneers Initiative (DEPI)**.

The project ingests raw, multi-source Brazilian E-Commerce data (Olist dataset), cleanses and standardizes it through structured PostgreSQL staging schemas, builds a **Role-Playing Star Schema Data Warehouse**, and delivers automated reporting through Power BI dashboards.

### 🌟 Key Highlights

- **Role-Playing Geolocation Architecture:** Implemented a role-playing geolocation design using two foreign keys (`customer_geo_key` and `seller_geo_key`) in `fact_order_items`, both referencing the same `dim_geolocation` base table.
- **Clean Star Schema Design:** Eliminated unnecessary direct relationships between dimension tables to avoid ambiguous filter propagation and circular relationship paths in Power BI.
- **Production-Oriented Indexing:** Integrated foreign key, degenerate dimension, and slicer indexes to improve query execution and dashboard performance.
- **Orchestrated ETL Workflows:** Automated multi-source extraction, transformation, and database loading using Apache Hop and PostgreSQL scripts.
- **Scalable Data Warehouse:** Organized the data lifecycle into staging, cleaned, and warehouse schemas.

---

## 🏗️ Architecture & Star Schema Design

The Data Warehouse relies on a clean **Star Schema** architecture designed inside the PostgreSQL `warehouse` schema.

### ⭐ Role-Playing Star Schema

The `fact_order_items` table acts as the central fact table, connecting the business dimensions through foreign keys.

The geolocation dimension is implemented as a **Role-Playing Dimension**, meaning the same physical dimension serves two different business roles:

- `customer_geo_key`: Identifies the customer's geographical location.
- `seller_geo_key`: Identifies the seller's geographical location.

Both keys reference the same `dim_geolocation` table, allowing geographical analysis from two different perspectives without introducing direct dimension-to-dimension relationships.

### 📊 Data Warehouse Topology (`warehouse` Schema)

| Table Name         | Type                       | Description                                | Key Features                                                                                             |
| :----------------- | :------------------------- | :----------------------------------------- | :------------------------------------------------------------------------------------------------------- |
| `fact_order_items` | **Fact Table**             | Grain: 1 row per ordered item              | Dual Geo Keys (`customer_geo_key`, `seller_geo_key`), Measures: `price`, `freight_value`, `review_score` |
| `dim_customers`    | Dimension                  | Unique customer demographic profiles       | Natural Key: `customer_id`, Unique Key: `customer_unique_id`                                             |
| `dim_products`     | Dimension                  | Product catalog with translated categories | Dual categories (`category_name_en`, `category_name_pt`), physical dimensions                            |
| `dim_sellers`      | Dimension                  | Marketplace seller profiles                | Natural Key: `seller_id`                                                                                 |
| `dim_date`         | Dimension                  | Full calendar time dimension               | Smart Date Keys (`YYYYMMDD`), Year, Quarter, Month, Day, Day Name                                        |
| `dim_geolocation`  | **Role-Playing Dimension** | Consolidated geolocation lookup            | Primary Key: `geo_key`, Zip Prefix, City, State                                                          |

### 🔄 Power BI Relationship Design

The recommended analytical topology follows these principles:

1. Dimension tables connect to the central fact table.
2. No direct relationships are created between `dim_customers`, `dim_sellers`, and `dim_geolocation`.
3. The geolocation dimension serves two roles through its two foreign keys in the fact table.
4. Relationships should be configured carefully in Power BI to avoid ambiguous filter paths.
5. If both geographical roles need to be independently active in Power BI, consider creating separate role-playing dimension tables or using controlled inactive relationships with DAX.

---

## 🚀 Data Pipeline Phases

```mermaid
flowchart LR
    A[Raw CSV Data] -->|Apache Hop Pipeline| B[(staging Schema)]
    B -->|Cleaning & Deduplication SQL| C[(cleaned Schema)]
    C -->|Star Schema Transformation SQL| D[(warehouse Schema)]
    D -->|Indexes & ANALYZE| E[(Optimized DWH)]
    E -->|Direct / Import Connection| F[Power BI Analytics Dashboard]
```

### Project Implementation Progress

- [x] **Phase 1: Ingestion & Staging (`staging` Schema)**

  Bulk loading raw Olist datasets using Apache Hop workflows.

- [x] **Phase 2: Data Cleaning & Normalization (`cleaned` Schema)**

  Trimming strings, resolving zip code types, and deduplicating records (`stg_customers`, `stg_geolocation`, `stg_products`, etc.).

- [x] **Phase 3: Data Warehouse Modeling (`warehouse` Schema)**

  DDL definition, role-playing foreign key bindings, and complete warehouse population.

- [x] **Phase 4: Database Optimization**

  Multi-column indexing on fact keys and slicer dimensions to optimize execution plans.

- [ ] **Phase 5: Analytics & Power BI Dashboard**

  BI data modeling, DAX measures, and interactive executive reporting.

---

## 🛠️ Tech Stack

| Technology            | Purpose                                             |
| :-------------------- | :-------------------------------------------------- |
| **Apache Hop 2.19.0** | ETL Pipeline Development & Orchestration            |
| **PostgreSQL 16+**    | Relational Database & Data Warehouse                |
| **pgAdmin 4**         | Database Administration                             |
| **SQL**               | Data Cleaning, Transformation & Warehouse Modeling  |
| **Power BI Desktop**  | Data Visualization & Business Intelligence          |
| **Python 3.13**       | Supporting Development & Data Engineering Utilities |
| **Git & GitHub**      | Version Control & Team Collaboration                |

---

## 📂 Repository Structure

```text
├── Dashboard/                       # Power BI (.pbix) reports & themes
├── data/                            # Raw Olist E-Commerce CSV datasets
├── hop_pipelines/                   # Apache Hop ETL pipelines & workflows
├── metadata/                        # Relational database schema metadata
├── sql/                             # Structured SQL Script Suite
│   ├── 01_create_schemas.sql        # Database schemas instantiation
│   ├── 02_create_warehouse_tables.sql # DDL definition for Star Schema
│   ├── 03_populate_warehouse.sql    # Role-Playing Star Schema ETL load
│   └── 05_optimize_warehouse.sql    # FK Indexing & optimizer statistics
├── staging/                         # Architecture diagrams (PNG, PDF, SVG)
│   ├── ERD.png                      # Entity Relationship Diagram
│   ├── StarSchema.png               # Role-Playing Star Schema Topology
│   └── StarSchema.pdf               # High-Res Vector Diagram
├── project-config.json              # Platform configuration file
└── README.md                        # Project documentation
```

---

## 💻 Quick Start / Installation

### Prerequisites

Before running the project, ensure the following tools are installed:

- PostgreSQL 16+
- pgAdmin 4 or psql
- Apache Hop 2.19.0
- Power BI Desktop

### 1. Clone Repository

```bash
git clone https://github.com/theAbdelkader/End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project.git

cd End-to-End-E-Commerce-Analytics-Automation-Platform-DEPI-Data-Engineering-Project
```

### 2. Database Environment Setup

Create or connect to the PostgreSQL database:

```sql
CREATE DATABASE ECOMMERCE_PLATFORM;
```

Execute the SQL scripts in order inside pgAdmin 4 or psql.

### 3. Initialize Database Schemas

```bash
psql -d ECOMMERCE_PLATFORM -f sql/01_create_schemas.sql
```

### 4. Execute Ingestion & Cleaning

Run the Apache Hop Pipelines and workflows to ingest the raw Olist CSV datasets into the staging schema.

Execute the cleaning and normalization scripts to populate the cleaned schema.

### 5. Build Data Warehouse Tables (DDL)

```bash
psql -d ECOMMERCE_PLATFORM -f sql/02_create_warehouse_tables.sql
```

### 6. Populate Star Schema

```bash
psql -d ECOMMERCE_PLATFORM -f sql/03_populate_warehouse.sql
```

### 7. Apply Performance Indexes

```bash
psql -d ECOMMERCE_PLATFORM -f sql/05_optimize_warehouse.sql
```

### 8. Connect Power BI

Connect Power BI Desktop to the PostgreSQL database and configure the warehouse tables and relationships according to the documented Star Schema architecture.

---

## 👥 Project Team & Credits

Developed with ❤️ by the **DEPI Data Engineering Team**:

| Team Member          |
| :------------------- |
| **Ahmed Abdelkader** |
| **Mariam**           |
| **Aya**              |
| **Mahmoud**          |
| **Ismail**           |

---

\<p align="center">
&#x20; \<b>Built as part of the Digital Egypt Pioneers Initiative (DEPI)\</b>
&#x20; \<br>
&#x20; \<sub>End-to-End Data Engineering • Analytics • Business Intelligence\</sub>
\</p>
