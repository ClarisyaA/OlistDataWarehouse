-- ============================================================
-- FASE 5: TRANSFORM & LOAD FACT_SALES
-- DB_OLIST_DW - Olist Data Warehouse
-- Teknik Informatika · Universitas Padjadjaran · 2025/2026
-- ============================================================
-- Grain: 1 baris per item per order
-- Filter: hanya order berstatus 'delivered', price valid (>=0, NOT NULL)
-- Anti-duplikasi: NOT EXISTS check
-- INNER JOIN ke semua Dim tables sebagai mekanisme validasi
-- ============================================================

USE DB_OLIST_DW;
GO

INSERT INTO dbo.Fact_Sales
    (order_id, order_item_id, customer_id, product_id, seller_id,
     order_date_key, price, freight_value)
SELECT
    oi.order_id,
    TRY_CAST(oi.order_item_id AS INT)                                           AS order_item_id,
    o.customer_id,
    oi.product_id,
    oi.seller_id,
    CAST(CAST(o.order_purchase_timestamp AS DATE) AS DATETIME)                  AS order_date_key,
    TRY_CAST(oi.price AS DECIMAL(18,2))                                         AS price,
    TRY_CAST(oi.freight_value AS DECIMAL(18,2))                                 AS freight_value
FROM dbo.stg_order_items oi
INNER JOIN dbo.stg_orders      o  ON oi.order_id    = o.order_id
INNER JOIN dbo.Dim_Customer   dc  ON o.customer_id  = dc.customer_id
INNER JOIN dbo.Dim_Product    dp  ON oi.product_id  = dp.product_id
INNER JOIN dbo.Dim_Seller     ds  ON oi.seller_id   = ds.seller_id
INNER JOIN dbo.Dim_Date       dd  ON dd.date_key    =
    CAST(CAST(o.order_purchase_timestamp AS DATE) AS DATETIME)
WHERE o.order_status = 'delivered'
  AND TRY_CAST(oi.price AS DECIMAL(18,2)) IS NOT NULL
  AND TRY_CAST(oi.freight_value AS DECIMAL(18,2)) IS NOT NULL
  AND TRY_CAST(oi.price AS DECIMAL(18,2)) >= 0
  AND NOT EXISTS (
      SELECT 1 FROM dbo.Fact_Sales fs
      WHERE fs.order_id      = oi.order_id
        AND fs.order_item_id = TRY_CAST(oi.order_item_id AS INT)
  );
GO
-- Expected: 110,197 rows affected
