-- ============================================================
-- FASE 1: BUAT DATABASE DAN STAGING TABLES
-- DB_OLIST_DW - Olist Data Warehouse
-- Teknik Informatika · Universitas Padjadjaran · 2025/2026
-- ============================================================

-- 1.1 Buat Database
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'DB_OLIST_DW')
    CREATE DATABASE DB_OLIST_DW;
GO

USE DB_OLIST_DW;
GO

-- ============================================================
-- 1.2 Drop & Create 9 Staging Tables
-- Semua kolom NVARCHAR untuk menghindari error konversi
-- ============================================================

-- Drop staging tables jika sudah ada
IF OBJECT_ID('dbo.stg_orders', 'U') IS NOT NULL DROP TABLE dbo.stg_orders;
IF OBJECT_ID('dbo.stg_order_items', 'U') IS NOT NULL DROP TABLE dbo.stg_order_items;
IF OBJECT_ID('dbo.stg_customers', 'U') IS NOT NULL DROP TABLE dbo.stg_customers;
IF OBJECT_ID('dbo.stg_products', 'U') IS NOT NULL DROP TABLE dbo.stg_products;
IF OBJECT_ID('dbo.stg_sellers', 'U') IS NOT NULL DROP TABLE dbo.stg_sellers;
IF OBJECT_ID('dbo.stg_order_payments', 'U') IS NOT NULL DROP TABLE dbo.stg_order_payments;
IF OBJECT_ID('dbo.stg_order_reviews', 'U') IS NOT NULL DROP TABLE dbo.stg_order_reviews;
IF OBJECT_ID('dbo.stg_geolocation', 'U') IS NOT NULL DROP TABLE dbo.stg_geolocation;
IF OBJECT_ID('dbo.stg_product_category_name_translation','U') IS NOT NULL
    DROP TABLE dbo.stg_product_category_name_translation;
GO

CREATE TABLE dbo.stg_orders (
    order_id                        NVARCHAR(50),
    customer_id                     NVARCHAR(50),
    order_status                    NVARCHAR(30),
    order_purchase_timestamp        NVARCHAR(30),
    order_approved_at               NVARCHAR(30),
    order_delivered_carrier_date    NVARCHAR(30),
    order_delivered_customer_date   NVARCHAR(30),
    order_estimated_delivery_date   NVARCHAR(30)
); GO

CREATE TABLE dbo.stg_order_items (
    order_id            NVARCHAR(50),
    order_item_id       NVARCHAR(10),
    product_id          NVARCHAR(50),
    seller_id           NVARCHAR(50),
    shipping_limit_date NVARCHAR(30),
    price               NVARCHAR(20),
    freight_value       NVARCHAR(20)
); GO

CREATE TABLE dbo.stg_customers (
    customer_id                 NVARCHAR(50),
    customer_unique_id          NVARCHAR(50),
    customer_zip_code_prefix    NVARCHAR(10),
    customer_city               NVARCHAR(100),
    customer_state              NVARCHAR(10)
); GO

CREATE TABLE dbo.stg_products (
    product_id                  NVARCHAR(50),
    product_category_name       NVARCHAR(100),
    product_name_lenght         NVARCHAR(10),
    product_description_lenght  NVARCHAR(10),
    product_photos_qty          NVARCHAR(10),
    product_weight_g            NVARCHAR(10),
    product_length_cm           NVARCHAR(10),
    product_height_cm           NVARCHAR(10),
    product_width_cm            NVARCHAR(10)
); GO

CREATE TABLE dbo.stg_sellers (
    seller_id               NVARCHAR(50),
    seller_zip_code_prefix  NVARCHAR(10),
    seller_city             NVARCHAR(100),
    seller_state            NVARCHAR(10)
); GO

CREATE TABLE dbo.stg_order_payments (
    order_id                NVARCHAR(50),
    payment_sequential      NVARCHAR(10),
    payment_type            NVARCHAR(30),
    payment_installments    NVARCHAR(10),
    payment_value           NVARCHAR(20)
); GO

CREATE TABLE dbo.stg_order_reviews (
    review_id               NVARCHAR(50),
    order_id                NVARCHAR(50),
    review_score            NVARCHAR(5),
    review_comment_title    NVARCHAR(MAX),
    review_comment_message  NVARCHAR(MAX),
    review_creation_date    NVARCHAR(30),
    review_answer_timestamp NVARCHAR(30)
); GO

CREATE TABLE dbo.stg_geolocation (
    geolocation_zip_code_prefix NVARCHAR(10),
    geolocation_lat             NVARCHAR(30),
    geolocation_lng             NVARCHAR(30),
    geolocation_city            NVARCHAR(100),
    geolocation_state           NVARCHAR(10)
); GO

CREATE TABLE dbo.stg_product_category_name_translation (
    product_category_name           NVARCHAR(100),
    product_category_name_english   NVARCHAR(100)
); GO
