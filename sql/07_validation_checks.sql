-- ============================================================
-- FASE 7: VALIDASI INTEGRITAS DATA (V1 - V14)
-- DB_OLIST_DW - Olist Data Warehouse
-- Teknik Informatika · Universitas Padjadjaran · 2025/2026
-- ============================================================
-- Seluruh 14 pengecekan harus menunjukkan hasil PASS
-- ============================================================

USE DB_OLIST_DW;
GO

-- ============================================================
-- V1. Row count semua tabel DW
-- ============================================================
SELECT 'Dim_Customer'   AS tabel, COUNT(*) AS jumlah FROM dbo.Dim_Customer  UNION ALL
SELECT 'Dim_Date',                COUNT(*) FROM dbo.Dim_Date                UNION ALL
SELECT 'Dim_Product',             COUNT(*) FROM dbo.Dim_Product             UNION ALL
SELECT 'Dim_Seller',              COUNT(*) FROM dbo.Dim_Seller              UNION ALL
SELECT 'Dim_Payment',             COUNT(*) FROM dbo.Dim_Payment             UNION ALL
SELECT 'Dim_Review',              COUNT(*) FROM dbo.Dim_Review              UNION ALL
SELECT 'Fact_Sales',              COUNT(*) FROM dbo.Fact_Sales;
GO
-- Expected:
-- Dim_Customer : 99,441  | Dim_Date    : 634
-- Dim_Product  : 32,951  | Dim_Seller  : 3,095
-- Dim_Payment  : ~96,478 | Dim_Review  : ~96,478
-- Fact_Sales   : 110,197

-- ============================================================
-- V2. Cek orphan customer_id di Fact_Sales (HARUS 0)
-- ============================================================
SELECT COUNT(*) AS orphan_customer FROM dbo.Fact_Sales f
WHERE f.customer_id NOT IN (SELECT customer_id FROM dbo.Dim_Customer);
GO

-- ============================================================
-- V3. Cek orphan product_id di Fact_Sales (HARUS 0)
-- ============================================================
SELECT COUNT(*) AS orphan_product FROM dbo.Fact_Sales f
WHERE f.product_id NOT IN (SELECT product_id FROM dbo.Dim_Product);
GO

-- ============================================================
-- V4. Cek orphan seller_id di Fact_Sales (HARUS 0)
-- ============================================================
SELECT COUNT(*) AS orphan_seller FROM dbo.Fact_Sales f
WHERE f.seller_id NOT IN (SELECT seller_id FROM dbo.Dim_Seller);
GO

-- ============================================================
-- V5. Cek orphan order_date_key di Fact_Sales (HARUS 0)
-- ============================================================
SELECT COUNT(*) AS orphan_date FROM dbo.Fact_Sales f
WHERE f.order_date_key NOT IN (SELECT date_key FROM dbo.Dim_Date);
GO

-- ============================================================
-- V6. NULL pada price/freight_value (HARUS 0)
-- ============================================================
SELECT COUNT(*) AS null_metrik FROM dbo.Fact_Sales
WHERE price IS NULL OR freight_value IS NULL;
GO

-- ============================================================
-- V7. Verifikasi computed column total_revenue (selisih HARUS 0)
-- ============================================================
SELECT TOP 5
    order_id,
    price,
    freight_value,
    total_revenue,
    (price + freight_value)                     AS manual_calc,
    (total_revenue - (price + freight_value))   AS selisih
FROM dbo.Fact_Sales;
GO

-- ============================================================
-- V8. Cek duplikasi PK order_id di Dim_Payment (HARUS 0 baris)
-- ============================================================
SELECT order_id, COUNT(*) AS jumlah FROM dbo.Dim_Payment
GROUP BY order_id HAVING COUNT(*) > 1;
GO

-- ============================================================
-- V9. Cek duplikasi PK order_id di Dim_Review (HARUS 0 baris)
-- ============================================================
SELECT order_id, COUNT(*) AS jumlah FROM dbo.Dim_Review
GROUP BY order_id HAVING COUNT(*) > 1;
GO

-- ============================================================
-- V10. Distribusi review_score (hanya nilai 1, 2, 3, 4, 5)
-- ============================================================
SELECT review_score, COUNT(*) AS jumlah FROM dbo.Dim_Review
GROUP BY review_score ORDER BY review_score;
GO

-- ============================================================
-- V11. Distribusi payment_type
-- ============================================================
SELECT payment_type, COUNT(*) AS jumlah FROM dbo.Dim_Payment
GROUP BY payment_type ORDER BY jumlah DESC;
GO

-- ============================================================
-- V12. Order per tahun (harus hanya 2016, 2017, 2018)
-- ============================================================
SELECT dd.year AS tahun, COUNT(DISTINCT f.order_id) AS jumlah_order
FROM dbo.Fact_Sales f
JOIN dbo.Dim_Date dd ON f.order_date_key = dd.date_key
GROUP BY dd.year ORDER BY dd.year;
GO

-- ============================================================
-- V13. Ringkasan bisnis Fact_Sales (KPI cepat)
-- ============================================================
SELECT
    COUNT(DISTINCT order_id)                            AS total_orders,
    COUNT(*)                                            AS total_items,
    ROUND(SUM(total_revenue), 2)                        AS total_revenue,
    ROUND(AVG(total_revenue), 2)                        AS avg_revenue_per_item,
    ROUND(MIN(price), 2)                                AS harga_terendah,
    ROUND(MAX(price), 2)                                AS harga_tertinggi
FROM dbo.Fact_Sales;
GO

-- ============================================================
-- V14. Uji JOIN lengkap semua dimensi (harus tampil 5 rows)
-- ============================================================
SELECT TOP 5
    f.order_id,
    f.order_item_id,
    dc.customer_city,
    dp.product_category_name_english,
    ds.seller_city,
    dd.month_name,
    py.payment_type,
    py.payment_value,
    r.review_score,
    f.total_revenue
FROM dbo.Fact_Sales f
JOIN  dbo.Dim_Customer dc ON f.customer_id     = dc.customer_id
JOIN  dbo.Dim_Product  dp ON f.product_id      = dp.product_id
JOIN  dbo.Dim_Seller   ds ON f.seller_id       = ds.seller_id
JOIN  dbo.Dim_Date     dd ON f.order_date_key  = dd.date_key
LEFT JOIN dbo.Dim_Payment py ON f.order_id     = py.order_id
LEFT JOIN dbo.Dim_Review   r  ON f.order_id    = r.order_id
ORDER BY f.order_id, f.order_item_id;
GO
