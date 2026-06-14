-- ============================================================
-- FASE 3: BUAT DW TABLES (DIMENSION + FACT)
-- DB_OLIST_DW - Olist Data Warehouse
-- Teknik Informatika · Universitas Padjadjaran · 2025/2026
-- ============================================================
-- Urutan pembuatan: Dimension tables SEBELUM Fact table
-- ============================================================

USE DB_OLIST_DW;
GO

-- Drop FK constraints dulu (jika ada dari run sebelumnya)
DECLARE @sql NVARCHAR(MAX) = N'';
SELECT @sql += N'ALTER TABLE ' + QUOTENAME(OBJECT_NAME(fk.parent_object_id))
    + N' DROP CONSTRAINT ' + QUOTENAME(fk.name) + N'; '
FROM sys.foreign_keys fk
WHERE OBJECT_NAME(fk.parent_object_id) IN ('Fact_Sales');
IF @sql <> N'' EXEC sp_executesql @sql;
GO

-- Drop DW tables jika sudah ada (urutan: Fact dulu, lalu Dim)
IF OBJECT_ID('dbo.Fact_Sales',    'U') IS NOT NULL DROP TABLE dbo.Fact_Sales;
IF OBJECT_ID('dbo.Dim_Payment',   'U') IS NOT NULL DROP TABLE dbo.Dim_Payment;
IF OBJECT_ID('dbo.Dim_Review',    'U') IS NOT NULL DROP TABLE dbo.Dim_Review;
IF OBJECT_ID('dbo.Dim_Customer',  'U') IS NOT NULL DROP TABLE dbo.Dim_Customer;
IF OBJECT_ID('dbo.Dim_Product',   'U') IS NOT NULL DROP TABLE dbo.Dim_Product;
IF OBJECT_ID('dbo.Dim_Seller',    'U') IS NOT NULL DROP TABLE dbo.Dim_Seller;
IF OBJECT_ID('dbo.Dim_Date',      'U') IS NOT NULL DROP TABLE dbo.Dim_Date;
GO

-- ============================================================
-- DIM_DATE
-- ============================================================
CREATE TABLE dbo.Dim_Date (
    date_key        DATETIME        NOT NULL PRIMARY KEY,
    day_name        NVARCHAR(20)    NOT NULL,
    day_of_month    INT             NOT NULL,
    month_name      NVARCHAR(20)    NOT NULL,
    month_number    INT             NOT NULL,
    quarter         INT             NOT NULL,
    year            INT             NOT NULL,
    is_weekend      BIT             NOT NULL
); GO

-- ============================================================
-- DIM_CUSTOMER
-- ============================================================
CREATE TABLE dbo.Dim_Customer (
    customer_id                 VARCHAR(50)     NOT NULL PRIMARY KEY,
    customer_unique_id          VARCHAR(50),
    customer_zip_code_prefix    INT,
    customer_city               NVARCHAR(100),
    customer_state              NVARCHAR(10)
); GO

-- ============================================================
-- DIM_PRODUCT
-- ============================================================
CREATE TABLE dbo.Dim_Product (
    product_id                      VARCHAR(50)     NOT NULL PRIMARY KEY,
    product_category_name_english   NVARCHAR(100),
    product_weight_g                INT,
    product_length_cm               INT,
    product_height_cm               INT,
    product_width_cm                INT
); GO

-- ============================================================
-- DIM_SELLER
-- ============================================================
CREATE TABLE dbo.Dim_Seller (
    seller_id               VARCHAR(50)     NOT NULL PRIMARY KEY,
    seller_zip_code_prefix  INT,
    seller_city             NVARCHAR(100),
    seller_state            NVARCHAR(10)
); GO

-- ============================================================
-- DIM_PAYMENT (PK: order_id, 1 baris per order)
-- ============================================================
CREATE TABLE dbo.Dim_Payment (
    order_id                VARCHAR(50)     NOT NULL PRIMARY KEY,
    payment_type            VARCHAR(50),
    payment_count           INT,
    payment_installments    INT,
    payment_value           DECIMAL(18,2)
); GO

-- ============================================================
-- DIM_REVIEW (PK: order_id, 1 baris per order)
-- ============================================================
CREATE TABLE dbo.Dim_Review (
    order_id                    VARCHAR(50)     NOT NULL PRIMARY KEY,
    review_id                   VARCHAR(50),
    review_score                INT,
    review_comment_title        NVARCHAR(MAX),
    review_comment_message      NVARCHAR(MAX),
    review_creation_date        DATETIME,
    review_answer_timestamp     DATETIME
); GO

-- ============================================================
-- FACT_SALES (Grain: 1 baris per item per order)
-- ============================================================
CREATE TABLE dbo.Fact_Sales (
    sales_sk        INT             NOT NULL IDENTITY(1,1) PRIMARY KEY,
    order_id        VARCHAR(50)     NOT NULL,
    order_item_id   INT             NOT NULL,
    customer_id     VARCHAR(50)     NOT NULL,
    product_id      VARCHAR(50)     NOT NULL,
    seller_id       VARCHAR(50)     NOT NULL,
    order_date_key  DATETIME        NOT NULL,
    price           DECIMAL(18,2)   NOT NULL,
    freight_value   DECIMAL(18,2)   NOT NULL,
    total_revenue   AS (price + freight_value) PERSISTED  -- Computed Column
); GO
