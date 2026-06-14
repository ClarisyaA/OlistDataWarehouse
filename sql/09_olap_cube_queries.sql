-- ============================================================
-- OLAP CUBE DAN OPERASI SLICING
-- DB_OLIST_DW - Olist Data Warehouse
-- Teknik Informatika · Universitas Padjadjaran · 2025/2026
-- ============================================================

USE DB_OLIST_DW;
GO

-- ============================================================
-- LANGKAH 1: VERIFIKASI ROW COUNT SEMUA TABEL
-- ============================================================
SELECT 'Fact_Sales'     AS tabel, COUNT(*) AS jumlah FROM dbo.Fact_Sales  UNION ALL
SELECT 'Dim_Customer',            COUNT(*) FROM dbo.Dim_Customer           UNION ALL
SELECT 'Dim_Product',             COUNT(*) FROM dbo.Dim_Product            UNION ALL
SELECT 'Dim_Seller',              COUNT(*) FROM dbo.Dim_Seller             UNION ALL
SELECT 'Dim_Date',                COUNT(*) FROM dbo.Dim_Date               UNION ALL
SELECT 'Dim_Payment',             COUNT(*) FROM dbo.Dim_Payment            UNION ALL
SELECT 'Dim_Review',              COUNT(*) FROM dbo.Dim_Review;
GO
-- Expected:
-- Fact_Sales    : 110,197 | Dim_Customer : 99,441
-- Dim_Date      : 634     | Dim_Product  : 32,951
-- Dim_Seller    : 3,095   | Dim_Payment  : ~96,478
-- Dim_Review    : ~96,478

-- ============================================================
-- LANGKAH 2: BUAT VIEW CUBE (Base Query)
-- ============================================================
CREATE OR ALTER VIEW dbo.vw_OlistCube AS
SELECT
    -- Dimensi Waktu
    dd.year             AS dim_year,
    dd.quarter          AS dim_quarter,
    dd.month_name       AS dim_month,
    dd.month_number     AS dim_month_number,
    dd.day_of_month     AS dim_day,
    dd.is_weekend       AS dim_is_weekend,
    -- Dimensi Produk
    dp.product_category_name_english    AS dim_category,
    -- Dimensi Pelanggan (Lokasi)
    dc.customer_state   AS dim_cust_state,
    dc.customer_city    AS dim_cust_city,
    -- Dimensi Penjual
    ds.seller_state     AS dim_seller_state,
    ds.seller_city      AS dim_seller_city,
    -- Dimensi Pembayaran
    py.payment_type     AS dim_payment_type,
    -- Dimensi Review
    rv.review_score     AS dim_review_score,
    -- Measures (nilai terukur)
    f.price             AS measure_price,
    f.freight_value     AS measure_freight,
    f.total_revenue     AS measure_revenue,
    f.order_id, f.order_item_id, f.sales_sk
FROM dbo.Fact_Sales f
JOIN  dbo.Dim_Date     dd ON f.order_date_key = dd.date_key
JOIN  dbo.Dim_Product  dp ON f.product_id     = dp.product_id
JOIN  dbo.Dim_Customer dc ON f.customer_id    = dc.customer_id
JOIN  dbo.Dim_Seller   ds ON f.seller_id      = ds.seller_id
LEFT JOIN dbo.Dim_Payment py ON f.order_id    = py.order_id
LEFT JOIN dbo.Dim_Review  rv ON f.order_id    = rv.order_id;
GO

-- Verifikasi view berhasil dibuat
SELECT TOP 5 * FROM dbo.vw_OlistCube;
GO

-- ============================================================
-- LANGKAH 4: OPERASI SLICE
-- SLICE = memilih satu nilai pada satu dimensi
-- ============================================================

-- SLICE 1: Filter dimensi Waktu ke tahun 2017
SELECT
    dim_year, dim_quarter, dim_month, dim_category, dim_cust_state,
    COUNT(DISTINCT order_id)                            AS jumlah_order,
    COUNT(sales_sk)                                     AS jumlah_item,
    CAST(SUM(measure_revenue) AS DECIMAL(18,2))         AS total_revenue
FROM dbo.vw_OlistCube
WHERE dim_year = 2017           -- <-- INI ADALAH SLICE
GROUP BY dim_year, dim_quarter, dim_month, dim_category, dim_cust_state
ORDER BY dim_quarter, dim_month, total_revenue DESC;
GO

-- SLICE 2: Filter dimensi Pembayaran ke credit_card
SELECT
    dim_year, dim_month, dim_category,
    COUNT(DISTINCT order_id)                            AS jumlah_order,
    CAST(SUM(measure_revenue) AS DECIMAL(18,2))         AS total_revenue
FROM dbo.vw_OlistCube
WHERE dim_payment_type = 'credit_card'  -- <-- SLICE pada dimensi Payment
GROUP BY dim_year, dim_month, dim_category
ORDER BY dim_year, total_revenue DESC;
GO

-- SLICE 3: Filter dimensi Review ke score 5
SELECT
    dim_year, dim_cust_state, dim_category,
    COUNT(DISTINCT order_id)                            AS jumlah_order,
    CAST(AVG(measure_revenue) AS DECIMAL(18,2))         AS avg_revenue
FROM dbo.vw_OlistCube
WHERE dim_review_score = 5      -- <-- SLICE pada dimensi Review
GROUP BY dim_year, dim_cust_state, dim_category
ORDER BY jumlah_order DESC;
GO

-- ============================================================
-- LANGKAH 5: OPERASI DICE
-- DICE = memilih range/beberapa nilai pada 2+ dimensi
-- ============================================================

-- DICE 1: Q1 & Q2 2017 + Kategori Health & Sports
SELECT
    dim_year,
    dim_quarter,
    dim_month,
    dim_category,
    COUNT(DISTINCT order_id)                            AS jumlah_order,
    CAST(SUM(measure_revenue) AS DECIMAL(18,2))         AS total_revenue
FROM dbo.vw_OlistCube
WHERE dim_year = 2017
  AND dim_quarter IN (1, 2)
  AND (
      LOWER(LTRIM(RTRIM(dim_category))) LIKE '%health_beauty%'
   OR LOWER(LTRIM(RTRIM(dim_category))) LIKE '%sports_leisure%'
  )
GROUP BY dim_year, dim_quarter, dim_month, dim_category
ORDER BY dim_quarter, dim_month, total_revenue DESC;
GO

-- DICE 2: Tiga Dimensi (Waktu + Lokasi + Payment)
-- Tahun 2017-2018 + State SP & RJ + Credit Card
SELECT
    dim_year, dim_quarter,
    dim_cust_state, dim_payment_type,
    COUNT(DISTINCT order_id)                                        AS jumlah_order,
    CAST(SUM(measure_revenue) AS DECIMAL(18,2))                     AS total_revenue,
    CAST(AVG(CAST(dim_review_score AS FLOAT)) AS DECIMAL(5,2))      AS avg_review
FROM dbo.vw_OlistCube
WHERE dim_year IN (2017, 2018)          -- Dimensi Waktu
  AND dim_cust_state IN ('SP', 'RJ')   -- Dimensi Lokasi
  AND dim_payment_type = 'credit_card' -- Dimensi Pembayaran
GROUP BY dim_year, dim_quarter, dim_cust_state, dim_payment_type
ORDER BY dim_year, dim_quarter, total_revenue DESC;
GO

-- ============================================================
-- LANGKAH 6: OPERASI DRILL-DOWN
-- DRILL-DOWN = memperbesar granularitas dari level tinggi ke detail
-- ============================================================

-- DRILL-DOWN Level 1: Total per TAHUN (level paling atas)
SELECT
    dim_year,
    COUNT(DISTINCT order_id)                        AS jumlah_order,
    CAST(SUM(measure_revenue) AS DECIMAL(18,2))     AS total_revenue
FROM dbo.vw_OlistCube
GROUP BY dim_year
ORDER BY dim_year;
GO

-- DRILL-DOWN Level 2: Total per TAHUN + QUARTER
SELECT
    dim_year, dim_quarter,
    COUNT(DISTINCT order_id)                        AS jumlah_order,
    CAST(SUM(measure_revenue) AS DECIMAL(18,2))     AS total_revenue
FROM dbo.vw_OlistCube
GROUP BY dim_year, dim_quarter
ORDER BY dim_year, dim_quarter;
GO

-- DRILL-DOWN Level 3: Per TAHUN + QUARTER + BULAN
SELECT
    dim_year, dim_quarter, dim_month_number, dim_month,
    COUNT(DISTINCT order_id)                        AS jumlah_order,
    CAST(SUM(measure_revenue) AS DECIMAL(18,2))     AS total_revenue
FROM dbo.vw_OlistCube
GROUP BY dim_year, dim_quarter, dim_month_number, dim_month
ORDER BY dim_year, dim_quarter, dim_month_number;
GO

-- DRILL-DOWN Lokasi Level 1: Per STATE
SELECT
    dim_cust_state,
    COUNT(DISTINCT order_id)                        AS jumlah_order,
    CAST(SUM(measure_revenue) AS DECIMAL(18,2))     AS total_revenue
FROM dbo.vw_OlistCube
GROUP BY dim_cust_state
ORDER BY total_revenue DESC;
GO

-- DRILL-DOWN Lokasi Level 2: State SP --> per CITY
SELECT
    dim_cust_state, dim_cust_city,
    COUNT(DISTINCT order_id)                        AS jumlah_order,
    CAST(SUM(measure_revenue) AS DECIMAL(18,2))     AS total_revenue
FROM dbo.vw_OlistCube
WHERE dim_cust_state = 'SP'         -- Filter ke satu state dulu
GROUP BY dim_cust_state, dim_cust_city
ORDER BY total_revenue DESC;
GO

-- ============================================================
-- LANGKAH 7: OPERASI ROLL-UP
-- ROLL-UP = kebalikan Drill-Down, mengurangi granularitas
-- ============================================================

-- Step 1: Mulai dari level BULAN (detail)
SELECT dim_year, dim_quarter, dim_month_number, dim_month,
       CAST(SUM(measure_revenue) AS DECIMAL(18,2))  AS revenue_per_bulan
FROM dbo.vw_OlistCube
GROUP BY dim_year, dim_quarter, dim_month_number, dim_month
ORDER BY dim_year, dim_quarter, dim_month_number;
GO

-- Step 2: Roll-Up ke QUARTER (hilangkan bulan dari GROUP BY)
SELECT dim_year, dim_quarter,
       CAST(SUM(measure_revenue) AS DECIMAL(18,2))  AS revenue_per_quarter
FROM dbo.vw_OlistCube
GROUP BY dim_year, dim_quarter
ORDER BY dim_year, dim_quarter;
GO

-- Step 3: Roll-Up ke TAHUN (hilangkan quarter dari GROUP BY)
SELECT dim_year,
       CAST(SUM(measure_revenue) AS DECIMAL(18,2))  AS revenue_per_tahun
FROM dbo.vw_OlistCube
GROUP BY dim_year
ORDER BY dim_year;
GO

-- ============================================================
-- LANGKAH 8: CUBE DENGAN GROUPING SETS (Advanced)
-- Satu query menghasilkan semua level agregasi sekaligus
-- ============================================================
SELECT
    dim_year, dim_quarter, dim_month_number, dim_month,
    CAST(SUM(measure_revenue) AS DECIMAL(18,2))     AS total_revenue,
    COUNT(DISTINCT order_id)                         AS jumlah_order
FROM dbo.vw_OlistCube
GROUP BY GROUPING SETS (
    (),                                                             -- Grand Total (0 dimensi)
    (dim_year),                                                     -- Per Tahun (1 dimensi)
    (dim_year, dim_quarter),                                        -- Per Tahun+Quarter (2 dimensi)
    (dim_year, dim_quarter, dim_month_number, dim_month)            -- Per Bulan (3 dimensi)
)
ORDER BY dim_year, dim_quarter, dim_month_number;
GO

-- Versi dengan label level agregasi
SELECT
    CASE
        WHEN GROUPING(dim_year) = 1
         AND GROUPING(dim_quarter) = 1
         AND GROUPING(dim_month_number) = 1
        THEN 'Grand Total'
        WHEN GROUPING(dim_quarter) = 1
         AND GROUPING(dim_month_number) = 1
        THEN 'Per Tahun'
        WHEN GROUPING(dim_month_number) = 1
        THEN 'Per Tahun + Quarter'
        ELSE 'Per Bulan'
    END                                                             AS level_agregasi,
    dim_year, dim_quarter, dim_month_number, dim_month,
    CAST(SUM(measure_revenue) AS DECIMAL(18,2))                     AS total_revenue,
    COUNT(DISTINCT order_id)                                         AS jumlah_order
FROM dbo.vw_OlistCube
GROUP BY GROUPING SETS (
    (),
    (dim_year),
    (dim_year, dim_quarter),
    (dim_year, dim_quarter, dim_month_number, dim_month)
)
ORDER BY dim_year, dim_quarter, dim_month_number;
GO
