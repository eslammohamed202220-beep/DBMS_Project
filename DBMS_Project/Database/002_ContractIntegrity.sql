-- Apply after 001. Add database protection for old layouts and preserve newer protections.
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER TRIGGER dbo.ValidateOrder ON dbo.sales_orders AFTER INSERT,UPDATE AS
BEGIN
 SET NOCOUNT ON;
 IF EXISTS(SELECT 1 FROM inserted i JOIN dbo.quotations q WITH(UPDLOCK,HOLDLOCK) ON q.quotation_id=i.quotation_id
 WHERE q.approval_status<>'approved' OR i.total_value<>q.selling_price OR i.currency<>q.currency)
 THROW 50006,'Order must use the approved whole-request quotation and its selling total/currency.',1;
 IF EXISTS(SELECT 1 FROM inserted i JOIN dbo.purchase_orders p ON p.order_id=i.order_id
 JOIN dbo.quotations q ON q.quotation_id=i.quotation_id JOIN dbo.supplier_quotes sq ON sq.supplier_quote_id=q.supplier_quote_id
 WHERE p.supplier_id<>sq.supplier_id OR p.total_cost<>sq.price OR p.currency<>sq.currency)
 THROW 50007,'Order change conflicts with purchase order.',1;
END;
GO
CREATE OR ALTER TRIGGER dbo.ValidatePO ON dbo.purchase_orders AFTER INSERT,UPDATE AS
BEGIN
 SET NOCOUNT ON;
 IF EXISTS(SELECT 1 FROM inserted i JOIN dbo.sales_orders o WITH(UPDLOCK,HOLDLOCK) ON o.order_id=i.order_id
 JOIN dbo.quotations q ON q.quotation_id=o.quotation_id JOIN dbo.supplier_quotes sq ON sq.supplier_quote_id=q.supplier_quote_id
 WHERE i.supplier_id<>sq.supplier_id OR i.total_cost<>sq.price OR i.currency<>sq.currency)
 THROW 50008,'PO must use the chosen supplier and agreed whole-request cost/currency.',1;
END;
GO
CREATE OR ALTER TRIGGER dbo.ProtectSupplierQuote ON dbo.supplier_quotes AFTER UPDATE AS
BEGIN
 IF EXISTS(SELECT 1 FROM inserted i JOIN deleted d ON d.supplier_quote_id=i.supplier_quote_id
 WHERE (i.price<>d.price OR i.currency<>d.currency OR i.request_id<>d.request_id OR i.supplier_id<>d.supplier_id)
 AND EXISTS(SELECT 1 FROM dbo.quotations q WHERE q.supplier_quote_id=i.supplier_quote_id))
 THROW 50009,'Referenced supplier offer is immutable; create a revised offer.',1;
END;
GO
CREATE OR ALTER TRIGGER dbo.ProtectQuotation ON dbo.quotations AFTER UPDATE AS
BEGIN
 IF EXISTS(SELECT 1 FROM inserted i JOIN deleted d ON d.quotation_id=i.quotation_id
 WHERE i.selling_price<>d.selling_price OR i.currency<>d.currency OR i.valid_until<>d.valid_until OR i.quote_date<>d.quote_date OR i.supplier_quote_id<>d.supplier_quote_id OR i.request_id<>d.request_id)
 THROW 50010,'Issued quotation terms and expiry are immutable; issue a new quotation.',1;
 IF EXISTS(SELECT 1 FROM inserted i JOIN dbo.sales_orders o ON o.quotation_id=i.quotation_id WHERE i.approval_status<>'approved')
 THROW 50011,'An ordered quotation must remain approved.',1;
END;
GO

CREATE OR ALTER TRIGGER dbo.ProtectOrderTerms ON dbo.sales_orders AFTER UPDATE AS
BEGIN
 IF EXISTS(SELECT 1 FROM inserted i JOIN deleted d ON d.order_id=i.order_id
 WHERE i.request_id<>d.request_id OR i.buyer_id<>d.buyer_id OR i.quotation_id<>d.quotation_id OR i.currency<>d.currency OR i.total_value<>d.total_value)
 THROW 51003,'Sales contract terms are immutable.',1;
END;
GO
CREATE OR ALTER TRIGGER dbo.ProtectPOTerms ON dbo.purchase_orders AFTER UPDATE AS
BEGIN
 IF EXISTS(SELECT 1 FROM inserted i JOIN deleted d ON d.po_id=i.po_id
 WHERE i.order_id<>d.order_id OR i.supplier_id<>d.supplier_id OR i.currency<>d.currency OR i.total_cost<>d.total_cost)
 THROW 51004,'Purchase contract terms are immutable.',1;
END;
GO
