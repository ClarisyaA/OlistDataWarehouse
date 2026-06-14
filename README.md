# 🗄️ DB_OLIST_DW — Olist Data Warehouse

<p align="center">
  Data Warehouse & Business Intelligence Project — Universitas Padjadjaran · Teknik Informatika · 2025/2026
</p>

<p align="center">
  <img src="https://img.shields.io/badge/SQL%20Server-CC2927?style=for-the-badge&logo=microsoft-sql-server&logoColor=white"/>
  <img src="https://img.shields.io/badge/Power%20BI-F2C811?style=for-the-badge&logo=powerbi&logoColor=black"/>
  <img src="https://img.shields.io/badge/Star%20Schema-ETL-blue?style=for-the-badge"/>
  <img src="https://img.shields.io/badge/Status-Selesai-brightgreen?style=for-the-badge"/>
  <img src="https://img.shields.io/badge/Dataset-Olist%20Brazilian%20E--Commerce-orange?style=for-the-badge"/>
</p>

<p align="center">
  <em>Implementasi lengkap ETL pipeline dari dataset CSV mentah hingga Star Schema siap analisis & Dashboard Power BI interaktif berbasis Brazilian E-Commerce Public Dataset by Olist (Kaggle).</em>
</p>

---

## 👥 Tim Pengembang

| Nama | NIM | Peran |
|------|-----|-------|
| Siti Aisyah Nurdyanti | 140810230015 | BI & Data Engineer |
| Clarisya Adeline | 140810230017 | Data Modeler & ETL Developer |
| Nazwa Nashatasya | 140810230019 | Dashboard Designer |

---

## 📋 Daftar Isi

- [Tentang Proyek](#-tentang-proyek)
- [Arsitektur Star Schema](#-arsitektur-star-schema)
- [Struktur Repository](#-struktur-repository)
- [Urutan Eksekusi SQL](#-urutan-eksekusi-sql)
- [KPI Utama](#-kpi-utama)
- [Pratinjau Dashboard](#-pratinjau-dashboard)
- [Teknologi](#-teknologi)
- [Cara Menggunakan](#-cara-menggunakan)
- [Sumber Data](#-sumber-data)

---

## 🔍 Tentang Proyek

Proyek ini membangun sebuah **Data Warehouse (DW)** berbasis **Star Schema** menggunakan dataset e-commerce publik milik Olist dari Brazil. Proses ETL diimplementasikan secara menyeluruh di **Microsoft SQL Server**, mulai dari pengambilan data mentah (Extract), pembersihan dan transformasi (Transform), hingga pemuatan ke dalam DW (Load) yang siap digunakan untuk analisis bisnis dan visualisasi melalui **Power BI**.

### Alur Kerja

```
SUMBER DATA (CSV)  -->  STAGING AREA      -->  DATA WAREHOUSE     -->  POWER BI
9 file CSV Kaggle       9 tabel stg_*         Star Schema              Dashboard
(>1.5 juta baris)       (NVARCHAR all)        Fact + 6 Dim             6 halaman
                         BULK INSERT           FK formal                OLAP Cube
```

---

## 🏗️ Arsitektur Star Schema

```
                        ┌─────────────┐
                        │  Dim_Payment│
                        └──────┬──────┘
                               │
┌──────────────┐    ┌──────────┴──────────┐    ┌─────────────┐
│  Dim_Customer│────│      Fact_Sales      │────│  Dim_Seller │
└──────────────┘    │  sales_sk (PK)       │    └─────────────┘
                    │  order_id            │
┌──────────────┐    │  order_item_id       │    ┌─────────────┐
│   Dim_Date   │────│  customer_id (FK)    │────│ Dim_Product │
└──────────────┘    │  product_id (FK)     │    └─────────────┘
                    │  seller_id (FK)      │
                    │  order_date_key (FK) │
                    │  price               │
                    │  freight_value       │
                    │  total_revenue*      │
                    └──────────┬──────────┘
                               │
                        ┌──────┴──────┐
                        │  Dim_Review │
                        └─────────────┘
```
*) `total_revenue` adalah Computed Column (`AS price + freight_value PERSISTED`)

### Relasi Foreign Key

| FK Constraint | Dari | Ke |
|---|---|---|
| FK_FactSales_DimCustomer | `Fact_Sales(customer_id)` | `Dim_Customer(customer_id)` |
| FK_FactSales_DimProduct | `Fact_Sales(product_id)` | `Dim_Product(product_id)` |
| FK_FactSales_DimSeller | `Fact_Sales(seller_id)` | `Dim_Seller(seller_id)` |
| FK_FactSales_DimDate | `Fact_Sales(order_date_key)` | `Dim_Date(date_key)` |
| FK_FactSales_DimPayment | `Fact_Sales(order_id)` | `Dim_Payment(order_id)` |
| FK_FactSales_DimReview | `Fact_Sales(order_id)` | `Dim_Review(order_id)` |

---

## 📂 Struktur Repository

```
DB_OLIST_DW/
│
├── sql/
│   ├── 01_create_database_staging.sql   ← Fase 1: Buat DB + 9 staging tables
│   ├── 02_bulk_insert_staging.sql       ← Fase 2: Extract CSV ke staging
│   ├── 03_create_dw_tables.sql          ← Fase 3: Buat 7 DW tables
│   ├── 04_load_dimensions.sql           ← Fase 4: Transform & load 6 Dim tables
│   ├── 05_load_fact_sales.sql           ← Fase 5: Transform & load Fact_Sales
│   ├── 06_add_foreign_keys.sql          ← Fase 6: Tambah 6 FK constraints
│   ├── 07_validation_checks.sql         ← Fase 7: Validasi V1–V14
│   ├── 08_stored_procedures.sql         ← SP1–SP6: Analisis bisnis
│   └── 09_olap_cube_queries.sql         ← OLAP: View cube + Slice/Dice/Drill/Roll
│
├── dashboard/
│   ├── DashboardOlist.pbix              ← File Power BI (buka dengan Power BI Desktop)
│   └── OlistLightTheme.json             ← Tema warna kustom Power BI
│
├── assets/
│   └── screenshots/
│       ├── model_view.png               ← Star Schema diagram di SSMS
│       ├── page1_sales.png              ← Dashboard: Executive Sales
│       ├── page2_products.png           ← Dashboard: Products & Category
│       ├── page3_logistics.png          ← Dashboard: Logistics & Geography
│       ├── page4_reviews.png            ← Dashboard: Customer Reviews
│       ├── page5_payments.png           ← Dashboard: Payments & Time Intelligence
│       └── page6_olap.png               ← Dashboard: OLAP Cube Lab
│
├── docs/
│   └── Laporan_ETL_OlistDW_FINAL.pdf   ← Laporan lengkap ETL
│
└── README.md
```

---

## ▶️ Urutan Eksekusi SQL

> **WAJIB** dijalankan berurutan dari 01 hingga 09.

| # | File | Deskripsi | Expected Output |
|---|------|-----------|-----------------|
| 01 | `01_create_database_staging.sql` | Buat database `DB_OLIST_DW` & 9 staging tables | Commands completed |
| 02 | `02_bulk_insert_staging.sql` | Import 8 CSV via BULK INSERT (+ 1 via SSMS Wizard) | 99k–1M rows per tabel |
| 03 | `03_create_dw_tables.sql` | Buat 7 DW tables (6 Dim + 1 Fact) | Commands completed |
| 04 | `04_load_dimensions.sql` | Load 6 Dimension tables dengan transformasi | 634 / 99,441 / 32,951 / 3,095 / ~96,478 / ~96,478 rows |
| 05 | `05_load_fact_sales.sql` | Load Fact_Sales dengan filter & validasi | **110,197 rows** |
| 06 | `06_add_foreign_keys.sql` | Tambah 6 FK constraints | 6 FK terbentuk |
| 07 | `07_validation_checks.sql` | 14 pengecekan integritas data | Semua **PASS** (0 orphan, 0 NULL, 0 duplikat) |
| 08 | `08_stored_procedures.sql` | Buat & eksekusi 6 Stored Procedures | Result set KPI |
| 09 | `09_olap_cube_queries.sql` | Buat view cube + operasi Slice/Dice/Drill/Roll-Up | Result sets OLAP |

> ⚠️ **Ganti path CSV** di `02_bulk_insert_staging.sql` sesuai lokasi file di komputer kamu sebelum dijalankan.

---

## 📊 KPI Utama

| KPI | Nilai |
|-----|-------|
| Total Orders (Delivered) | 96,478 order |
| Total Items Terjual | 110,197 item |
| Total Revenue | R$ 15,419,773.75 |
| Rata-rata Revenue per Item | R$ 139.93 |
| Total Pelanggan Unik | 96,478 pelanggan |
| Total Penjual | 2,970 penjual |
| Rata-rata Kepuasan (1–5) | 4.08 |
| Rentang Data | September 2016 – Agustus 2018 |

### Tren Penjualan Tahunan

| Tahun | Jumlah Order | Total Revenue (R$) |
|-------|-------------|-------------------|
| 2016 | 267 | 4,665,374.00 |
| 2017 | 43,428 | 6,921,535.24 |
| 2018 | 52,783 | 8,451,584.77 |

---

## 🖼️ Pratinjau Dashboard

### Star Schema Diagram
![Model View](assets/screenshots/model_view.png)

### Halaman 1 — Executive Sales Analysis
![Sales](assets/screenshots/page1_sales.png)

### Halaman 2 — Products & Category Analysis
![Products](assets/screenshots/page2_products.png)

### Halaman 3 — Logistics & Geography Analysis
![Logistics](assets/screenshots/page3_logistics.png)

### Halaman 4 — Customer Satisfaction & Reviews
![Reviews](assets/screenshots/page4_reviews.png)

### Halaman 5 — Payments & Time Intelligence
![Payments](assets/screenshots/page5_payments.png)

### Halaman 6 — OLAP Cube Lab
![OLAP](assets/screenshots/page6_olap.png)

---

## 🛠️ Teknologi

| Komponen | Versi/Keterangan |
|----------|-----------------|
| Microsoft SQL Server | 2019 / 2022 |
| SQL Server Management Studio (SSMS) | v19+ |
| Microsoft Power BI Desktop | Terbaru |
| Dataset | Brazilian E-Commerce Public Dataset by Olist |

---

## 🚀 Cara Menggunakan

### A. Menjalankan ETL (SQL)

1. Clone repo ini:
   ```bash
   git clone https://github.com/USERNAME/DB_OLIST_DW.git
   cd DB_OLIST_DW
   ```

2. Download dataset dari Kaggle:
   > 🔗 [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

3. Edit path CSV di `sql/02_bulk_insert_staging.sql` sesuai lokasi file lokal kamu.

4. Jalankan script SQL di SSMS **secara berurutan** dari `01` hingga `09`.

5. Untuk `stg_order_reviews`, gunakan **SSMS Import Flat File Wizard** (lihat komentar di file `02`).

### B. Membuka Dashboard Power BI

1. Buka **Microsoft Power BI Desktop**.
2. Klik `File → Open` → pilih `dashboard/DashboardOlist.pbix`.
3. Jika warna tidak terbuka otomatis: `View → Themes → Browse for themes` → pilih `dashboard/OlistLightTheme.json`.
4. Update koneksi data: `Home → Transform Data → Data Source Settings` → sesuaikan server SQL Server kamu.

---

## 📊 Sumber Data

> 🔗 [Kaggle — Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

| File CSV | Jumlah Baris |
|----------|-------------|
| olist_orders_dataset.csv | 99,441 |
| olist_order_items_dataset.csv | 112,650 |
| olist_customers_dataset.csv | 99,441 |
| olist_products_dataset.csv | 32,951 |
| olist_sellers_dataset.csv | 3,095 |
| olist_order_payments_dataset.csv | 103,886 |
| olist_order_reviews_dataset.csv | 99,224 |
| olist_geolocation_dataset.csv | 1,000,163 |
| product_category_name_translation.csv | 71 |

> File CSV **tidak disertakan** dalam repo ini karena ukurannya yang besar (>100MB). Download langsung dari Kaggle.

---

## 📄 Lisensi

Kode dan dashboard dilisensikan di bawah [MIT License](./LICENSE).
Dataset Olist: © Olist, didistribusikan di bawah [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).

---

<p align="center">
  Teknik Informatika · Universitas Padjadjaran · Mata Kuliah Data Warehouse · 2025/2026
</p>
"# OlistDataWarehouse" 
