-- Deliberate additive migration. Select your existing database before execution.
-- Run Inspect.sql and back up first. No DROP, data reset, or price conversion.
SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
BEGIN TRANSACTION;
IF OBJECT_ID('dbo.quotations') IS NULL THROW 51000,'Expected the supplied TradeBridge schema.',1;
IF EXISTS(SELECT request_id FROM dbo.quotations WHERE approval_status='approved' GROUP BY request_id HAVING COUNT(*)>1)
 OR EXISTS(SELECT request_id FROM dbo.sales_orders GROUP BY request_id HAVING COUNT(*)>1)
 OR EXISTS(SELECT order_id FROM dbo.purchase_orders GROUP BY order_id HAVING COUNT(*)>1)
 OR EXISTS(SELECT order_id FROM dbo.shipments GROUP BY order_id HAVING COUNT(*)>1)
 THROW 51001,'Duplicate contracts found. Resolve manually before migration.',1;
IF COL_LENGTH('dbo.request_items','description') IS NULL ALTER TABLE dbo.request_items ADD description NVARCHAR(300) NULL;
IF COL_LENGTH('dbo.product_requests','dimension_unit') IS NULL ALTER TABLE dbo.product_requests ADD dimension_unit VARCHAR(2) NULL CHECK(dimension_unit IS NULL OR dimension_unit='mm');
IF COL_LENGTH('dbo.supplier_quotes','created_at') IS NULL ALTER TABLE dbo.supplier_quotes ADD created_at DATETIME2 NULL DEFAULT SYSUTCDATETIME();
IF COL_LENGTH('dbo.products','created_by') IS NULL ALTER TABLE dbo.products ADD created_by INT NULL REFERENCES dbo.suppliers(supplier_id);
IF COL_LENGTH('dbo.comments','audience') IS NULL ALTER TABLE dbo.comments ADD audience VARCHAR(8) NOT NULL CONSTRAINT DF_comment_audience DEFAULT 'internal' WITH VALUES;
IF COL_LENGTH('dbo.comments','supplier_id') IS NULL ALTER TABLE dbo.comments ADD supplier_id INT NULL REFERENCES dbo.suppliers(supplier_id);
IF NOT EXISTS(SELECT 1 FROM sys.check_constraints WHERE name='CK_comment_audience')
 EXEC('ALTER TABLE dbo.comments ADD CONSTRAINT CK_comment_audience CHECK ((audience IN (''buyer'',''internal'') AND supplier_id IS NULL) OR (audience=''supplier'' AND supplier_id IS NOT NULL))');
IF COL_LENGTH('dbo.shipment_updates','notes') IS NULL ALTER TABLE dbo.shipment_updates ADD notes NVARCHAR(1000) NULL;
IF COL_LENGTH('dbo.customs_records','direction') IS NULL ALTER TABLE dbo.customs_records ADD direction VARCHAR(6) NULL CHECK(direction IS NULL OR direction IN ('export','import'));
IF COL_LENGTH('dbo.customs_records','recorded_by') IS NULL ALTER TABLE dbo.customs_records ADD recorded_by INT NULL REFERENCES dbo.employees(emp_id);
IF COL_LENGTH('dbo.customs_records','recorded_at') IS NULL ALTER TABLE dbo.customs_records ADD recorded_at DATETIME2 NULL DEFAULT SYSUTCDATETIME();
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.quotations') AND name='UX_one_approved_quote') CREATE UNIQUE INDEX UX_one_approved_quote ON dbo.quotations(request_id) WHERE approval_status='approved';
-- Existing creation script already provides these keys. Named indexes also cover older compatible versions.
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.sales_orders') AND name='UX_web_order_request') CREATE UNIQUE INDEX UX_web_order_request ON dbo.sales_orders(request_id);
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.purchase_orders') AND name='UX_web_po_order') CREATE UNIQUE INDEX UX_web_po_order ON dbo.purchase_orders(order_id);
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.shipments') AND name='UX_web_shipment_order') CREATE UNIQUE INDEX UX_web_shipment_order ON dbo.shipments(order_id);
IF DATABASE_PRINCIPAL_ID('tradebridge_web_runtime') IS NULL EXEC('CREATE ROLE tradebridge_web_runtime');
GRANT SELECT ON SCHEMA::dbo TO tradebridge_web_runtime;
GRANT INSERT,UPDATE ON dbo.users TO tradebridge_web_runtime;
GRANT INSERT,UPDATE ON dbo.buyers TO tradebridge_web_runtime;
GRANT INSERT,UPDATE ON dbo.suppliers TO tradebridge_web_runtime;
GRANT INSERT,UPDATE ON dbo.employees TO tradebridge_web_runtime;
GRANT INSERT,DELETE ON dbo.employee_permissions TO tradebridge_web_runtime;
GRANT INSERT,UPDATE,DELETE ON dbo.products TO tradebridge_web_runtime;
GRANT INSERT,UPDATE,DELETE ON dbo.offers TO tradebridge_web_runtime;
GRANT INSERT,UPDATE ON dbo.product_requests TO tradebridge_web_runtime;
GRANT INSERT ON dbo.request_items TO tradebridge_web_runtime;
GRANT INSERT ON dbo.assigned_to TO tradebridge_web_runtime;
GRANT INSERT,UPDATE ON dbo.supplier_quotes TO tradebridge_web_runtime;
GRANT INSERT,UPDATE ON dbo.quotations TO tradebridge_web_runtime;
GRANT INSERT ON dbo.sales_orders TO tradebridge_web_runtime;
GRANT INSERT,UPDATE ON dbo.purchase_orders TO tradebridge_web_runtime;
GRANT INSERT,UPDATE ON dbo.shipments TO tradebridge_web_runtime;
GRANT INSERT ON dbo.shipment_updates TO tradebridge_web_runtime;
GRANT INSERT ON dbo.customs_records TO tradebridge_web_runtime;
GRANT INSERT ON dbo.payments TO tradebridge_web_runtime;
GRANT INSERT ON dbo.comments TO tradebridge_web_runtime;
GRANT INSERT,UPDATE ON dbo.quotation_policy TO tradebridge_web_runtime;
COMMIT TRANSACTION;
