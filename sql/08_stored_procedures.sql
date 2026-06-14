-- ============================================================
-- STORED PROCEDURES ANALISIS (SP1 - SP6)
-- DB_OLIST_DW - Olist Data Warehouse
-- Teknik Informatika · Universitas Padjadjaran · 2025/2026
-- ============================================================

USE DB_OLIST_DW;
GO

-- ============================================================
-- SP1: sp_KPI_Utama
-- KPI ringkasan: total order, revenue, rating
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.sp_KPI_Utama AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        fs.total_orders_delivered,
        fs.total_items_terjual,
        fs.total_revenue,
        fs.avg_revenue_per_item,
        fs.harga_terendah,
        fs.harga_tertinggi,
        fs.total_pelanggan_unik,
        fs.total_penjual,
        fs.total_produk,
        rv.avg_kepuasan_pelanggan,
        fs.tanggal_awal,
        fs.tanggal_akhir
    FROM (
        SELECT
            COUNT(DISTINCT order_id)                                        AS total_orders_delivered,
            COUNT(*)                                                         AS total_items_terjual,
            CAST(ROUND(SUM(total_revenue), 2) AS DECIMAL(18,2))             AS total_revenue,
            CAST(ROUND(AVG(total_revenue), 2) AS DECIMAL(18,2))             AS avg_revenue_per_item,
            CAST(ROUND(MIN(price), 2) AS DECIMAL(18,2))                     AS harga_terendah,
            CAST(ROUND(MAX(price), 2) AS DECIMAL(18,2))                     AS harga_tertinggi,
            COUNT(DISTINCT customer_id)                                      AS total_pelanggan_unik,
            COUNT(DISTINCT seller_id)                                        AS total_penjual,
            COUNT(DISTINCT product_id)                                       AS total_produk,
            MIN(order_date_key)                                              AS tanggal_awal,
            MAX(order_date_key)                                              AS tanggal_akhir
        FROM dbo.Fact_Sales
    ) fs
    CROSS JOIN (
        SELECT CAST(ROUND(AVG(CAST(review_score AS FLOAT)), 2) AS DECIMAL(18,2))
                AS avg_kepuasan_pelanggan
        FROM dbo.Dim_Review
        WHERE review_score IS NOT NULL
    ) rv;
END;
GO

EXEC dbo.sp_KPI_Utama;
GO

-- ============================================================
-- SP2: sp_Tren_Bulanan
-- Tren penjualan per bulan, filter per tahun (opsional)
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.sp_Tren_Bulanan
    @tahun INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        d.year                                                          AS tahun,
        d.month_number                                                  AS bulan,
        d.month_name                                                    AS nama_bulan,
        COUNT(DISTINCT f.order_id)                                      AS jumlah_order,
        COUNT(*)                                                         AS total_item,
        CAST(ROUND(SUM(f.total_revenue), 2) AS DECIMAL(18,2))          AS total_revenue,
        CAST(ROUND(AVG(f.total_revenue), 2) AS DECIMAL(18,2))          AS avg_revenue_per_item
    FROM dbo.Fact_Sales f
    JOIN dbo.Dim_Date d ON f.order_date_key = d.date_key
    WHERE (@tahun IS NULL OR d.year = @tahun)
    GROUP BY d.year, d.month_number, d.month_name
    ORDER BY d.year, d.month_number;
END;
GO

EXEC dbo.sp_Tren_Bulanan;
GO
EXEC dbo.sp_Tren_Bulanan @tahun = 2017;
GO

-- ============================================================
-- SP3: sp_Top_Seller
-- Top N penjual berdasarkan revenue + rating
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.sp_Top_Seller
    @top_n INT = 10
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH SellerOrder AS (
        SELECT seller_id, order_id,
               SUM(total_revenue) AS seller_order_revenue
        FROM dbo.Fact_Sales
        GROUP BY seller_id, order_id
    ),
    SellerAgg AS (
        SELECT s.seller_id,
               s.seller_city,
               s.seller_state,
               COUNT(DISTINCT so.order_id)                                              AS jumlah_order,
               CAST(ROUND(SUM(so.seller_order_revenue), 2) AS DECIMAL(18,2))           AS total_revenue,
               CAST(ROUND(AVG(CAST(r.review_score AS FLOAT)), 2) AS DECIMAL(18,2))     AS avg_review_score
        FROM SellerOrder so
        JOIN dbo.Dim_Seller s  ON so.seller_id  = s.seller_id
        LEFT JOIN dbo.Dim_Review r ON so.order_id = r.order_id
        GROUP BY s.seller_id, s.seller_city, s.seller_state
    ),
    RankedSeller AS (
        SELECT *, RANK() OVER (ORDER BY total_revenue DESC) AS ranking
        FROM SellerAgg
    )
    SELECT TOP (@top_n) * FROM RankedSeller ORDER BY ranking;
END;
GO

EXEC dbo.sp_Top_Seller;
GO
EXEC dbo.sp_Top_Seller @top_n = 20;
GO

-- ============================================================
-- SP4: sp_Distribusi_Pelanggan
-- Sebaran pelanggan & transaksi per negara bagian
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.sp_Distribusi_Pelanggan AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        c.customer_state                                                                    AS negara_bagian,
        COUNT(DISTINCT c.customer_id)                                                       AS jumlah_pelanggan,
        COUNT(DISTINCT f.order_id)                                                          AS jumlah_order,
        COUNT(f.sales_sk)                                                                   AS total_item_transaksi,
        CAST(ROUND(SUM(f.total_revenue), 2) AS DECIMAL(18,2))                              AS total_revenue,
        CAST(ROUND(
            COUNT(DISTINCT f.order_id) * 100.0 / SUM(COUNT(DISTINCT f.order_id)) OVER (),
        2) AS DECIMAL(5,2))                                                                 AS pct_order_dari_total
    FROM dbo.Fact_Sales f
    JOIN dbo.Dim_Customer c ON f.customer_id = c.customer_id
    GROUP BY c.customer_state
    ORDER BY total_revenue DESC;
END;
GO

EXEC dbo.sp_Distribusi_Pelanggan;
GO

-- ============================================================
-- SP5: sp_Analisis_Pembayaran
-- Distribusi metode pembayaran & rata-rata nilai
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.sp_Analisis_Pembayaran AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        py.payment_type                                                                     AS metode_pembayaran,
        COUNT(py.order_id)                                                                  AS jumlah_transaksi,
        CAST(ROUND(SUM(py.payment_value), 2) AS DECIMAL(18,2))                             AS total_nilai,
        CAST(ROUND(
            COUNT(py.order_id) * 100.0 / SUM(COUNT(py.order_id)) OVER (),
        2) AS DECIMAL(5,2))                                                                 AS pct_dari_total
    FROM dbo.Dim_Payment py
    WHERE py.payment_type IS NOT NULL
    GROUP BY py.payment_type
    ORDER BY jumlah_transaksi DESC;
END;
GO

EXEC dbo.sp_Analisis_Pembayaran;
GO

-- ============================================================
-- SP6: sp_Distribusi_Review
-- Distribusi kepuasan pelanggan (score 1-5)
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.sp_Distribusi_Review AS
BEGIN
    SET NOCOUNT ON;
    ;WITH OrderRevenue AS (
        SELECT order_id, SUM(total_revenue) AS order_revenue
        FROM dbo.Fact_Sales
        GROUP BY order_id
    )
    SELECT
        r.review_score,
        CASE r.review_score
            WHEN 1 THEN 'Sangat Tidak Puas'
            WHEN 2 THEN 'Tidak Puas'
            WHEN 3 THEN 'Cukup Puas'
            WHEN 4 THEN 'Puas'
            WHEN 5 THEN 'Sangat Puas'
            ELSE 'Tidak Diketahui'
        END                                                                                 AS kategori,
        COUNT(DISTINCT r.order_id)                                                          AS jumlah_order,
        CAST(ROUND(
            COUNT(DISTINCT r.order_id) * 100.0
            / SUM(COUNT(DISTINCT r.order_id)) OVER (),
        2) AS DECIMAL(5,2))                                                                 AS pct_dari_total,
        CAST(ROUND(AVG(o.order_revenue), 2) AS DECIMAL(18,2))                              AS avg_nilai_pesanan
    FROM dbo.Dim_Review r
    LEFT JOIN OrderRevenue o ON r.order_id = o.order_id
    WHERE r.review_score IS NOT NULL
    GROUP BY r.review_score
    ORDER BY r.review_score DESC;
END;
GO

EXEC dbo.sp_Distribusi_Review;
GO
