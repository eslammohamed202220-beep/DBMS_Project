-- =============================================================================
-- Optional Demo Data Script for TradeBridge (run AFTER 000, 001, 002 scripts)
-- All demo accounts use password: Password123
-- SHA-256 hash matches DB.HashPassword("Password123") in Models/DB.cs
-- =============================================================================
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF EXISTS (SELECT 1 FROM dbo.users)
BEGIN
    RAISERROR('Users table is not empty. Skip seeding to avoid duplicates.', 16, 1);
    ROLLBACK TRANSACTION;
    RETURN;
END

DECLARE @passHash VARCHAR(255) = CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'Password123'), 2);

-- 1. Create Admin Employee
INSERT INTO dbo.users (user_type, f_name, l_name, email, phone, password_hash)
VALUES ('employee', 'Admin', 'User', 'admin@tradebridge.test', '+201000000000', @passHash);
DECLARE @adminId INT = SCOPE_IDENTITY();
INSERT INTO dbo.employees (emp_id, job_title, hire_date) VALUES (@adminId, 'Administrator', CAST(GETUTCDATE() AS DATE));
INSERT INTO dbo.employee_permissions (emp_id, permission) VALUES (@adminId, 'administrator');
INSERT INTO dbo.quotation_policy (policy_id, validity_days, updated_by) VALUES (1, 7, @adminId);

-- 2. Create Operations Employee
INSERT INTO dbo.users (user_type, f_name, l_name, email, phone, password_hash)
VALUES ('employee', 'Trade', 'Coordinator', 'employee@tradebridge.test', '+201000000003', @passHash);
DECLARE @empId INT = SCOPE_IDENTITY();
INSERT INTO dbo.employees (emp_id, job_title, hire_date) VALUES (@empId, 'Operations Coordinator', CAST(GETUTCDATE() AS DATE));
INSERT INTO dbo.employee_permissions (emp_id, permission) VALUES
    (@empId, 'requests'), (@empId, 'purchasing'), (@empId, 'shipping'), (@empId, 'payments'), (@empId, 'reports');

-- 3. Create Buyer
INSERT INTO dbo.users (user_type, f_name, l_name, email, phone, password_hash)
VALUES ('buyer', 'Demo', 'Buyer', 'buyer@tradebridge.test', '+201000000001', @passHash);
DECLARE @buyerId INT = SCOPE_IDENTITY();
INSERT INTO dbo.buyers (buyer_id, country, city, street, postal_code)
VALUES (@buyerId, 'Italy', 'Rome', 'Trade Street 1', '00100');

-- 4. Create Two Suppliers
INSERT INTO dbo.users (user_type, f_name, l_name, email, phone, password_hash)
VALUES ('supplier', 'Supplier', 'A', 'supplier1@tradebridge.test', '+201000000011', @passHash);
DECLARE @sup1Id INT = SCOPE_IDENTITY();
INSERT INTO dbo.suppliers (supplier_id, company_name, business_address)
VALUES (@sup1Id, 'Supplier A Furniture', 'Cairo, Egypt');

INSERT INTO dbo.users (user_type, f_name, l_name, email, phone, password_hash)
VALUES ('supplier', 'Supplier', 'B', 'supplier2@tradebridge.test', '+201000000012', @passHash);
DECLARE @sup2Id INT = SCOPE_IDENTITY();
INSERT INTO dbo.suppliers (supplier_id, company_name, business_address)
VALUES (@sup2Id, 'Supplier B Furniture', 'Alexandria, Egypt');

-- 5. Sample Product & Catalogue Offer
INSERT INTO dbo.products (name, category, material, specifications, base_price, currency, created_by)
VALUES ('Oak Chair', 'Furniture', 'Oak', 'Handcrafted solid oak chair', 1000.00, 'EGP', @sup1Id);
DECLARE @prodId INT = SCOPE_IDENTITY();
INSERT INTO dbo.offers (supplier_id, product_id, offered_price, currency, lead_time)
VALUES (@sup1Id, @prodId, 950.00, 'EGP', '14');

-- 6. Sample Request, Assignment, Offers, Quotation, Order, Payment, PO, Shipment
INSERT INTO dbo.product_requests (buyer_id, status, deadline, notes, dimension_unit)
VALUES (@buyerId, 'closed', DATEADD(day, 40, SYSUTCDATETIME()), '4 chairs + 5 tables. Dimensions in mm.', 'mm');
DECLARE @reqId INT = SCOPE_IDENTITY();

INSERT INTO dbo.request_items (request_id, line_no, description, quantity, material, design, length, width, height) VALUES
    (@reqId, 1, 'Chairs', 4, 'Oak', 'Dining chair', 500, 500, 900),
    (@reqId, 2, 'Tables', 5, 'Oak', 'Dining table', 1600, 900, 750);

INSERT INTO dbo.assigned_to (request_id, supplier_id, assigned_by) VALUES
    (@reqId, @sup1Id, @adminId),
    (@reqId, @sup2Id, @adminId);

INSERT INTO dbo.supplier_quotes (supplier_id, request_id, status, price, currency, availability, production_time)
VALUES (@sup1Id, @reqId, 'accepted', 100000.00, 'EGP', 'Available', '14');
DECLARE @sq1Id INT = SCOPE_IDENTITY();

INSERT INTO dbo.supplier_quotes (supplier_id, request_id, status, price, currency, availability, production_time)
VALUES (@sup2Id, @reqId, 'submitted', 105000.00, 'EGP', 'Available', '16');

DECLARE @now DATETIME2(3) = SYSUTCDATETIME();
INSERT INTO dbo.quotations (request_id, supplier_quote_id, quote_date, selling_price, currency, valid_until, approval_status, decided_by, decision_date)
VALUES (@reqId, @sq1Id, @now, 120000.00, 'EGP', DATEADD(day, 7, @now), 'approved', @buyerId, @now);
DECLARE @qId INT = SCOPE_IDENTITY();

INSERT INTO dbo.sales_orders (request_id, buyer_id, status, currency, total_value, quotation_id)
VALUES (@reqId, @buyerId, 'processing', 'EGP', 120000.00, @qId);
DECLARE @orderId INT = SCOPE_IDENTITY();

INSERT INTO dbo.payments (order_id, amount, method, payment_date, status)
VALUES (@orderId, 40000.00, 'bank_transfer', @now, 'completed');

INSERT INTO dbo.purchase_orders (order_id, supplier_id, currency, total_cost, production_status)
VALUES (@orderId, @sup1Id, 'EGP', 100000.00, 'pending');

INSERT INTO dbo.shipments (order_id, emp_id, carrier, tracking_no, origin, destination, est_delivery, status)
VALUES (@orderId, @adminId, 'Demo Carrier', 'TB-DEMO-001', 'Cairo, Egypt', 'Rome, Italy', DATEADD(day, 30, @now), 'pending');
DECLARE @shipId INT = SCOPE_IDENTITY();

INSERT INTO dbo.shipment_updates (shipment_id, update_no, updated_by, location, status, notes)
VALUES (@shipId, 1, @adminId, 'Cairo, Egypt', 'pending', 'Shipment created');

COMMIT TRANSACTION;
PRINT 'Demo data seeded successfully! Password for all accounts: Password123';
