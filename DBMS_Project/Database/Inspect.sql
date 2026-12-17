-- Read only; run against the intended database, e.g. sqlcmd -S lpc:localhost -E -C -d Project_206 -i Database/Inspect.sql
SET NOCOUNT ON;
SELECT DB_NAME() AS database_name;
SELECT t.name, SUM(p.rows) AS row_count FROM sys.tables t JOIN sys.partitions p ON p.object_id=t.object_id AND p.index_id IN (0,1) GROUP BY t.name;
SELECT request_id,COUNT(*) AS approved_count FROM dbo.quotations WHERE approval_status='approved' GROUP BY request_id HAVING COUNT(*)>1;
SELECT request_id,COUNT(*) AS order_count FROM dbo.sales_orders GROUP BY request_id HAVING COUNT(*)>1;
SELECT order_id,COUNT(*) AS po_count FROM dbo.purchase_orders GROUP BY order_id HAVING COUNT(*)>1;
SELECT order_id,COUNT(*) AS shipment_count FROM dbo.shipments GROUP BY order_id HAVING COUNT(*)>1;
SELECT permission,COUNT(*) AS employee_count FROM dbo.employee_permissions GROUP BY permission;
SELECT o.order_id,o.currency,o.total_value,SUM(p.amount) AS completed_paid FROM dbo.sales_orders o JOIN dbo.payments p ON p.order_id=o.order_id AND p.status='completed' GROUP BY o.order_id,o.currency,o.total_value HAVING SUM(p.amount)>o.total_value;
