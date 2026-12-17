-- ONLY the older, empty Project_206 layout. No commercial-value conversion.
-- Run before 001_WebAlignment.sql. If users/orders/quotes/requests exist, stop and review manually.
SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
BEGIN TRANSACTION;
IF COL_LENGTH('dbo.users','user_type') IS NULL
BEGIN
    IF EXISTS(SELECT 1 FROM dbo.users) OR EXISTS(SELECT 1 FROM dbo.sales_orders)
       OR EXISTS(SELECT 1 FROM dbo.quotations) OR EXISTS(SELECT 1 FROM dbo.supplier_quotes)
       OR EXISTS(SELECT 1 FROM dbo.product_requests)
       THROW 51002,'Legacy database contains records. Manual schema and commercial review is required.',1;
    ALTER TABLE dbo.users ADD user_type VARCHAR(8) NOT NULL CHECK(user_type IN ('buyer','supplier','employee'));
    ALTER TABLE dbo.supplier_quotes ALTER COLUMN request_line_no INT NULL;
    ALTER TABLE dbo.quotations ALTER COLUMN request_line_no INT NULL;
    ALTER TABLE dbo.quotations ALTER COLUMN supplier_quote_id INT NOT NULL;
    ALTER TABLE dbo.quotations ALTER COLUMN valid_until DATETIME2 NOT NULL;
    ALTER TABLE dbo.sales_orders ALTER COLUMN total_value DECIMAL(10,2) NOT NULL;
    ALTER TABLE dbo.sales_orders ADD quotation_id INT NOT NULL;
    CREATE UNIQUE INDEX UX_legacy_quote_request ON dbo.quotations(quotation_id,request_id);
    CREATE UNIQUE INDEX UX_legacy_supplier_quote_request ON dbo.supplier_quotes(supplier_quote_id,request_id);
    EXEC('ALTER TABLE dbo.sales_orders ADD CONSTRAINT FK_web_order_quote FOREIGN KEY(quotation_id,request_id) REFERENCES dbo.quotations(quotation_id,request_id)');
    ALTER TABLE dbo.quotations ADD CONSTRAINT FK_web_selected_offer FOREIGN KEY(supplier_quote_id,request_id) REFERENCES dbo.supplier_quotes(supplier_quote_id,request_id);
    -- Old line-level foreign keys remain; NULL legacy line columns allow whole-request rows.
    CREATE TABLE dbo.quotation_policy(
      policy_id INT PRIMARY KEY CHECK(policy_id=1),
      validity_days INT NOT NULL CHECK(validity_days BETWEEN 1 AND 3650),
      updated_by INT NOT NULL REFERENCES dbo.employees(emp_id),
      updated_at DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME());
END;
COMMIT TRANSACTION;
