-- ============================================================
-- FASE 2: EXTRACT - IMPORT CSV KE STAGING
-- DB_OLIST_DW - Olist Data Warehouse
-- Teknik Informatika · Universitas Padjadjaran · 2025/2026
-- ============================================================
-- ⚠️  GANTI PATH di bawah ini dengan path folder CSV di komputer Anda
--     sebelum menjalankan script ini.
--     Contoh: D:\Kuliah\semester6\Datwer\projekuas\olistData\CSV\
-- ============================================================

USE DB_OLIST_DW;
GO

-- 2.1 BULK INSERT 8 File CSV ke Staging
BULK INSERT dbo.stg_orders
FROM 'D:\Kuliah\semester6\Datwer\projekuas\olistData\CSV\olist_orders_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', ROWTERMINATOR='0x0a',
      CODEPAGE='65001', TABLOCK);
GO

BULK INSERT dbo.stg_order_items
FROM 'D:\Kuliah\semester6\Datwer\projekuas\olistData\CSV\olist_order_items_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', ROWTERMINATOR='0x0a',
      CODEPAGE='65001', TABLOCK);
GO

BULK INSERT dbo.stg_customers
FROM 'D:\Kuliah\semester6\Datwer\projekuas\olistData\CSV\olist_customers_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', ROWTERMINATOR='0x0a',
      CODEPAGE='65001', TABLOCK);
GO

BULK INSERT dbo.stg_products
FROM 'D:\Kuliah\semester6\Datwer\projekuas\olistData\CSV\olist_products_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', ROWTERMINATOR='0x0a',
      CODEPAGE='65001', TABLOCK);
GO

BULK INSERT dbo.stg_sellers
FROM 'D:\Kuliah\semester6\Datwer\projekuas\olistData\CSV\olist_sellers_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', ROWTERMINATOR='0x0a',
      CODEPAGE='65001', TABLOCK);
GO

BULK INSERT dbo.stg_order_payments
FROM 'D:\Kuliah\semester6\Datwer\projekuas\olistData\CSV\olist_order_payments_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', ROWTERMINATOR='0x0a',
      CODEPAGE='65001', TABLOCK);
GO

BULK INSERT dbo.stg_geolocation
FROM 'D:\Kuliah\semester6\Datwer\projekuas\olistData\CSV\olist_geolocation_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', ROWTERMINATOR='0x0a',
      CODEPAGE='65001', TABLOCK);
GO

BULK INSERT dbo.stg_product_category_name_translation
FROM 'D:\Kuliah\semester6\Datwer\projekuas\olistData\CSV\product_category_name_translation.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', ROWTERMINATOR='0x0a',
      CODEPAGE='65001', TABLOCK);
GO

-- ============================================================
-- 2.2 IMPORT KHUSUS stg_order_reviews via SSMS Wizard
-- ============================================================
-- Untuk stg_order_reviews, gunakan SSMS Import Wizard karena
-- kolom komentar berisi karakter khusus:
--   1. Klik kanan DB_OLIST_DW di Object Explorer
--   2. Pilih Tasks > Import Flat File (atau Import Data)
--   3. Pilih file olist_order_reviews_dataset.csv
--   4. Target table: dbo.stg_order_reviews
--   5. Pastikan kolom review_comment_title dan
--      review_comment_message menggunakan NVARCHAR(MAX)
--   6. Klik Finish dan tunggu proses selesai

-- ============================================================
-- 2.3 VALIDASI ROW COUNT STAGING
-- ============================================================
SELECT 'stg_orders' AS table_name, COUNT(*) AS jumlah_baris FROM dbo.stg_orders
UNION ALL SELECT 'stg_order_items',                    COUNT(*) FROM dbo.stg_order_items
UNION ALL SELECT 'stg_customers',                      COUNT(*) FROM dbo.stg_customers
UNION ALL SELECT 'stg_products',                       COUNT(*) FROM dbo.stg_products
UNION ALL SELECT 'stg_sellers',                        COUNT(*) FROM dbo.stg_sellers
UNION ALL SELECT 'stg_order_payments',                 COUNT(*) FROM dbo.stg_order_payments
UNION ALL SELECT 'stg_order_reviews',                  COUNT(*) FROM dbo.stg_order_reviews
UNION ALL SELECT 'stg_geolocation',                    COUNT(*) FROM dbo.stg_geolocation
UNION ALL SELECT 'stg_product_category_name_translation', COUNT(*)
    FROM dbo.stg_product_category_name_translation;
GO
-- Expected results:
-- stg_orders       : 99,441
-- stg_order_items  : 112,650
-- stg_customers    : 99,441
-- stg_products     : 32,951
-- stg_sellers      : 3,095
-- stg_order_payments : 103,886
-- stg_order_reviews  : 99,224
-- stg_geolocation    : 1,000,163
-- stg_product_category_name_translation : 71
