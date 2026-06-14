-- ============================================================
-- FASE 6: TAMBAH FOREIGN KEY CONSTRAINTS
-- DB_OLIST_DW - Olist Data Warehouse
-- Teknik Informatika · Universitas Padjadjaran · 2025/2026
-- ============================================================
-- Menambahkan 6 FK untuk meresmikan Star Schema
-- FK ini membuat relasi garis muncul di diagram SSMS
-- ============================================================

USE DB_OLIST_DW;
GO

-- FK: Fact_Sales --> Dim_Customer
ALTER TABLE dbo.Fact_Sales ADD CONSTRAINT FK_FactSales_DimCustomer
    FOREIGN KEY (customer_id) REFERENCES dbo.Dim_Customer(customer_id); GO

-- FK: Fact_Sales --> Dim_Product
ALTER TABLE dbo.Fact_Sales ADD CONSTRAINT FK_FactSales_DimProduct
    FOREIGN KEY (product_id) REFERENCES dbo.Dim_Product(product_id); GO

-- FK: Fact_Sales --> Dim_Seller
ALTER TABLE dbo.Fact_Sales ADD CONSTRAINT FK_FactSales_DimSeller
    FOREIGN KEY (seller_id) REFERENCES dbo.Dim_Seller(seller_id); GO

-- FK: Fact_Sales --> Dim_Date
ALTER TABLE dbo.Fact_Sales ADD CONSTRAINT FK_FactSales_DimDate
    FOREIGN KEY (order_date_key) REFERENCES dbo.Dim_Date(date_key); GO

-- FK: Fact_Sales --> Dim_Payment (via order_id)
ALTER TABLE dbo.Fact_Sales ADD CONSTRAINT FK_FactSales_DimPayment
    FOREIGN KEY (order_id) REFERENCES dbo.Dim_Payment(order_id); GO

-- FK: Fact_Sales --> Dim_Review (via order_id)
ALTER TABLE dbo.Fact_Sales ADD CONSTRAINT FK_FactSales_DimReview
    FOREIGN KEY (order_id) REFERENCES dbo.Dim_Review(order_id); GO

-- ============================================================
-- Verifikasi FK yang terbentuk (harus 6 rows)
-- ============================================================
SELECT fk.name                                                          AS foreign_key_name,
       OBJECT_NAME(fk.parent_object_id)                                 AS fact_table,
       COL_NAME(fkc.parent_object_id, fkc.parent_column_id)            AS fact_column,
       OBJECT_NAME(fk.referenced_object_id)                             AS dimension_table,
       COL_NAME(fkc.referenced_object_id, fkc.referenced_column_id)    AS dim_column
FROM sys.foreign_keys fk
JOIN sys.foreign_key_columns fkc ON fk.object_id = fkc.constraint_object_id
WHERE OBJECT_NAME(fk.parent_object_id) = 'Fact_Sales'
ORDER BY dimension_table;
GO
