-- ============================================================
-- FASE 4: TRANSFORM & LOAD DIMENSION TABLES
-- DB_OLIST_DW - Olist Data Warehouse
-- Teknik Informatika · Universitas Padjadjaran · 2025/2026
-- ============================================================

USE DB_OLIST_DW;
GO

-- ============================================================
-- 4A. LOAD DIM_DATE
-- ============================================================
INSERT INTO dbo.Dim_Date
    (date_key, day_name, day_of_month, month_name, month_number, quarter, year, is_weekend)
SELECT DISTINCT
    CAST(CAST(order_purchase_timestamp AS DATE) AS DATETIME)            AS date_key,
    DATENAME(WEEKDAY, CAST(order_purchase_timestamp AS DATE))           AS day_name,
    DAY     (CAST(order_purchase_timestamp AS DATE))                    AS day_of_month,
    DATENAME(MONTH,   CAST(order_purchase_timestamp AS DATE))           AS month_name,
    MONTH   (CAST(order_purchase_timestamp AS DATE))                    AS month_number,
    DATEPART(QUARTER, CAST(order_purchase_timestamp AS DATE))           AS quarter,
    YEAR    (CAST(order_purchase_timestamp AS DATE))                    AS year,
    CASE WHEN DATEPART(WEEKDAY, CAST(order_purchase_timestamp AS DATE)) IN (1,7)
         THEN 1 ELSE 0 END                                             AS is_weekend
FROM dbo.stg_orders
WHERE order_purchase_timestamp IS NOT NULL
  AND TRY_CAST(order_purchase_timestamp AS DATETIME) IS NOT NULL;
GO
-- Expected: 634 rows affected

-- ============================================================
-- 4B. LOAD DIM_CUSTOMER
-- ============================================================
INSERT INTO dbo.Dim_Customer
    (customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state)
SELECT DISTINCT
    customer_id,
    customer_unique_id,
    TRY_CAST(customer_zip_code_prefix AS INT)   AS customer_zip_code_prefix,
    TRIM(LOWER(customer_city))                   AS customer_city,
    UPPER(TRIM(customer_state))                  AS customer_state
FROM dbo.stg_customers
WHERE customer_id IS NOT NULL;
GO
-- Expected: 99,441 rows affected

-- ============================================================
-- 4C. LOAD DIM_PRODUCT (dengan JOIN translasi kategori)
-- ============================================================
INSERT INTO dbo.Dim_Product
    (product_id, product_category_name_english, product_weight_g,
     product_length_cm, product_height_cm, product_width_cm)
SELECT
    p.product_id,
    ISNULL(t.product_category_name_english, 'unknown')  AS product_category_name_english,
    TRY_CAST(p.product_weight_g    AS INT)              AS product_weight_g,
    TRY_CAST(p.product_length_cm   AS INT)              AS product_length_cm,
    TRY_CAST(p.product_height_cm   AS INT)              AS product_height_cm,
    TRY_CAST(p.product_width_cm    AS INT)              AS product_width_cm
FROM dbo.stg_products p
LEFT JOIN dbo.stg_product_category_name_translation t
    ON TRIM(p.product_category_name) = TRIM(t.product_category_name)
WHERE p.product_id IS NOT NULL;
GO
-- Expected: 32,951 rows affected

-- ============================================================
-- 4D. LOAD DIM_SELLER
-- ============================================================
INSERT INTO dbo.Dim_Seller (seller_id, seller_zip_code_prefix, seller_city, seller_state)
SELECT DISTINCT
    seller_id,
    TRY_CAST(seller_zip_code_prefix AS INT) AS seller_zip_code_prefix,
    TRIM(LOWER(seller_city))                AS seller_city,
    UPPER(TRIM(seller_state))               AS seller_state
FROM dbo.stg_sellers
WHERE seller_id IS NOT NULL;
GO
-- Expected: 3,095 rows affected

-- ============================================================
-- 4E. LOAD DIM_PAYMENT (Kunci: Agregasi 1 Baris per Order)
-- Transformasi paling kompleks menggunakan 3 CTE
-- ============================================================
;WITH OrdersDelivered AS (
    SELECT DISTINCT o.order_id
    FROM dbo.stg_order_items oi
    JOIN dbo.stg_orders o ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND TRY_CAST(oi.price AS DECIMAL(18,2)) IS NOT NULL
      AND TRY_CAST(oi.freight_value AS DECIMAL(18,2)) IS NOT NULL
      AND TRY_CAST(oi.price AS DECIMAL(18,2)) >= 0
),
PaymentAgg AS (
    SELECT order_id,
           COUNT(*)                                              AS payment_count,
           MAX(TRY_CAST(payment_installments AS INT))           AS payment_installments,
           SUM(TRY_CAST(payment_value AS DECIMAL(18,2)))        AS payment_value
    FROM dbo.stg_order_payments
    GROUP BY order_id
),
PaymentMain AS (
    SELECT order_id, payment_type,
           ROW_NUMBER() OVER (
               PARTITION BY order_id
               ORDER BY TRY_CAST(payment_value AS DECIMAL(18,2)) DESC,
                        TRY_CAST(payment_sequential AS INT) ASC
           ) AS rn
    FROM dbo.stg_order_payments
)
INSERT INTO dbo.Dim_Payment
    (order_id, payment_type, payment_count, payment_installments, payment_value)
SELECT od.order_id,
       ISNULL(pm.payment_type, 'unknown')   AS payment_type,
       ISNULL(pa.payment_count, 0)          AS payment_count,
       pa.payment_installments,
       pa.payment_value
FROM OrdersDelivered od
LEFT JOIN PaymentAgg  pa ON od.order_id = pa.order_id
LEFT JOIN PaymentMain pm ON od.order_id = pm.order_id AND pm.rn = 1;
GO
-- Expected: ~96,478 rows affected (1 baris per order)

-- ============================================================
-- 4F. LOAD DIM_REVIEW (Kunci: Deduplikasi 1 Baris per Order)
-- ============================================================
;WITH OrdersDelivered AS (
    SELECT DISTINCT o.order_id
    FROM dbo.stg_order_items oi
    JOIN dbo.stg_orders o ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND TRY_CAST(oi.price AS DECIMAL(18,2)) IS NOT NULL
      AND TRY_CAST(oi.price AS DECIMAL(18,2)) >= 0
),
ReviewRanked AS (
    SELECT order_id, review_id,
           TRY_CAST(review_score AS INT)            AS review_score,
           review_comment_title,
           review_comment_message,
           TRY_CAST(review_creation_date AS DATETIME)       AS review_creation_date,
           TRY_CAST(review_answer_timestamp AS DATETIME)    AS review_answer_timestamp,
           ROW_NUMBER() OVER (
               PARTITION BY order_id
               ORDER BY TRY_CAST(review_creation_date AS DATETIME) DESC, review_id ASC
           ) AS rn
    FROM dbo.stg_order_reviews
    WHERE order_id IS NOT NULL
)
INSERT INTO dbo.Dim_Review
    (order_id, review_id, review_score, review_comment_title,
     review_comment_message, review_creation_date, review_answer_timestamp)
SELECT od.order_id,
       r.review_id, r.review_score,
       r.review_comment_title, r.review_comment_message,
       r.review_creation_date, r.review_answer_timestamp
FROM OrdersDelivered od
LEFT JOIN ReviewRanked r ON od.order_id = r.order_id AND r.rn = 1;
GO
-- Expected: ~96,478 rows affected (1 baris per order)
