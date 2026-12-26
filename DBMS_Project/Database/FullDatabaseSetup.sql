SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
GO
BEGIN TRANSACTION;
CREATE TABLE dbo.users (
    id INT IDENTITY(1,1) PRIMARY KEY,
    user_type VARCHAR(8) NOT NULL CHECK(user_type IN ('buyer','supplier','employee')),
    CONSTRAINT UQ_user_type UNIQUE(id,user_type),
    f_name VARCHAR(255) NOT NULL,
    l_name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(50),
    password_hash VARCHAR(255) NOT NULL,
    created_at DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
);

CREATE TABLE dbo.employees (
    emp_id INT PRIMARY KEY,
    user_type VARCHAR(8) NOT NULL DEFAULT 'employee' CHECK(user_type='employee'),
    FOREIGN KEY (emp_id,user_type) REFERENCES dbo.users(id,user_type),
    job_title VARCHAR(255) NOT NULL,
    hire_date DATE NOT NULL,
    CONSTRAINT FK_employees_1 FOREIGN KEY (emp_id) REFERENCES dbo.users (id)
);

CREATE TABLE dbo.employee_permissions (
    emp_id INT NOT NULL,
    permission VARCHAR(255) NOT NULL,
    PRIMARY KEY (emp_id, permission),
    FOREIGN KEY (emp_id) REFERENCES employees(emp_id)
);

CREATE TABLE dbo.suppliers (
    supplier_id INT PRIMARY KEY,
    user_type VARCHAR(8) NOT NULL DEFAULT 'supplier' CHECK(user_type='supplier'),
    FOREIGN KEY (supplier_id,user_type) REFERENCES dbo.users(id,user_type),
    company_name VARCHAR(255) NOT NULL,
    business_address VARCHAR(MAX),
    CONSTRAINT FK_suppliers_2 FOREIGN KEY (supplier_id) REFERENCES dbo.users (id)
);

CREATE TABLE dbo.buyers (
    buyer_id INT PRIMARY KEY,
    user_type VARCHAR(8) NOT NULL DEFAULT 'buyer' CHECK(user_type='buyer'),
    FOREIGN KEY (buyer_id,user_type) REFERENCES dbo.users(id,user_type),
    country VARCHAR(100) NOT NULL,
    street VARCHAR(255),
    city VARCHAR(100),
    postal_code VARCHAR(20),
    CONSTRAINT FK_buyers_3 FOREIGN KEY (buyer_id) REFERENCES dbo.users (id)
);

CREATE TABLE dbo.products (
    currency CHAR(3) NOT NULL,
    product_id INT IDENTITY(1,1) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    category VARCHAR(100),
    material VARCHAR(100),
    specifications VARCHAR(MAX),
    base_price DECIMAL(10, 2) NOT NULL CHECK (base_price >= 0)
);

CREATE TABLE dbo.offers (
    currency CHAR(3) NOT NULL,
    supplier_id INT NOT NULL,
    product_id INT NOT NULL,
    offered_price DECIMAL(10, 2),
    lead_time VARCHAR(100),
    PRIMARY KEY (supplier_id, product_id),
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT CK_offers_27 CHECK (offered_price IS NULL OR offered_price >= 0)
);

CREATE TABLE dbo.product_requests (
    buyer_id INT NOT NULL,
    request_id INT IDENTITY(1,1) PRIMARY KEY,
    status VARCHAR(50) NOT NULL DEFAULT 'pending',
    request_date DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME(),
    deadline DATETIME2,
    notes VARCHAR(MAX),
    CONSTRAINT FK_product_requests_4 FOREIGN KEY (buyer_id) REFERENCES dbo.buyers (buyer_id),
    CONSTRAINT UQ_product_requests_5 UNIQUE (request_id, buyer_id),
    CONSTRAINT CK_product_requests_33 CHECK (deadline IS NULL OR deadline >= request_date),
    CONSTRAINT CK_product_requests_35 CHECK (status IN ('pending', 'assigned', 'quoted', 'closed', 'cancelled'))
);

CREATE TABLE dbo.assigned_to (
    request_id INT NOT NULL,
    supplier_id INT NOT NULL,
    assigned_date DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME(),
    assigned_by INT NOT NULL,
    PRIMARY KEY (request_id, supplier_id),
    FOREIGN KEY (request_id) REFERENCES product_requests(request_id),
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id),
    CONSTRAINT FK_assigned_to_15 FOREIGN KEY (assigned_by) REFERENCES dbo.employees (emp_id)
);

CREATE TABLE dbo.sales_orders (
    request_id INT NOT NULL,
    order_id INT IDENTITY(1,1) PRIMARY KEY,
    buyer_id INT NOT NULL,
    order_date DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME(),
    status VARCHAR(50) NOT NULL DEFAULT 'pending',
    currency VARCHAR(3) NOT NULL,
    total_value DECIMAL(10, 2) NOT NULL CHECK(total_value >= 0),
    quotation_id INT NOT NULL UNIQUE,
    CONSTRAINT FK_sales_orders_6 FOREIGN KEY (request_id, buyer_id) REFERENCES dbo.product_requests (request_id, buyer_id),
    CONSTRAINT UQ_sales_orders_7 UNIQUE (request_id),
    CONSTRAINT UQ_sales_orders_8 UNIQUE (order_id, request_id),
    CONSTRAINT CK_sales_orders_36 CHECK (status IN ('pending', 'confirmed', 'processing', 'shipped', 'completed', 'cancelled'))
);

CREATE TABLE dbo.purchase_orders (
    po_id INT IDENTITY(1,1) PRIMARY KEY,
    order_id INT NOT NULL UNIQUE,
    supplier_id INT NOT NULL,
    po_date DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME(),
    currency VARCHAR(3) NOT NULL,
    total_cost DECIMAL(10, 2) NOT NULL CHECK (total_cost >= 0),
    production_status VARCHAR(50) NOT NULL DEFAULT 'pending',
    FOREIGN KEY (order_id) REFERENCES sales_orders(order_id),
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id),
    CONSTRAINT CK_purchase_orders_41 CHECK (production_status IN ('pending', 'in_production', 'ready', 'completed', 'cancelled'))
);

CREATE TABLE dbo.order_items (
    order_id INT NOT NULL,
    line_no INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    PRIMARY KEY (order_id, line_no),
    FOREIGN KEY (order_id) REFERENCES sales_orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT CK_order_items_20 CHECK (line_no > 0 AND quantity > 0)
);

CREATE TABLE dbo.request_items (
    request_id INT NOT NULL,
    line_no INT NOT NULL,
    order_id INT,
    order_line_no INT,
    quantity INT NOT NULL,
    material VARCHAR(100),
    design VARCHAR(255),
    length DECIMAL(10, 2),
    width DECIMAL(10, 2),
    height DECIMAL(10, 2),
    PRIMARY KEY (request_id, line_no),
    FOREIGN KEY (request_id) REFERENCES product_requests(request_id),
    FOREIGN KEY (order_id, order_line_no) REFERENCES order_items(order_id, line_no),
    CONSTRAINT FK_request_items_14 FOREIGN KEY (order_id, request_id) REFERENCES dbo.sales_orders (order_id, request_id),
    CONSTRAINT CK_request_items_19 CHECK ((order_id IS NULL AND order_line_no IS NULL) OR (order_id IS NOT NULL AND order_line_no IS NOT NULL)),
    CONSTRAINT CK_request_items_21 CHECK (line_no > 0 AND quantity > 0),
    CONSTRAINT CK_request_items_30 CHECK (length IS NULL OR length > 0),
    CONSTRAINT CK_request_items_31 CHECK (width IS NULL OR width > 0),
    CONSTRAINT CK_request_items_32 CHECK (height IS NULL OR height > 0)
);

CREATE TABLE dbo.supplier_quotes (
    supplier_quote_id INT IDENTITY(1,1) PRIMARY KEY,
    supplier_id INT NOT NULL,
    request_id INT NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'pending',
    price DECIMAL(10, 2) NOT NULL CHECK (price >= 0),
    currency VARCHAR(3) NOT NULL,
    availability VARCHAR(100),
    production_time VARCHAR(100),
    CONSTRAINT FK_supplier_quotes_9 FOREIGN KEY (request_id, supplier_id) REFERENCES dbo.assigned_to (request_id, supplier_id),
    CONSTRAINT UQ_supplier_quotes_11 UNIQUE (supplier_quote_id, request_id),
    CONSTRAINT CK_supplier_quotes_37 CHECK (status IN ('pending', 'submitted', 'accepted', 'rejected', 'expired'))
);

CREATE TABLE dbo.quotations (
    quotation_id INT IDENTITY(1,1) PRIMARY KEY,
    request_id INT NOT NULL,
    supplier_quote_id INT NOT NULL,
    quote_date DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME(),
    selling_price DECIMAL(10, 2) NOT NULL CHECK (selling_price >= 0),
    currency VARCHAR(3) NOT NULL,
    valid_until DATETIME2 NOT NULL,
    approval_status VARCHAR(50) NOT NULL DEFAULT 'pending',
    decided_by INT,
    decision_date DATETIME2,
    CONSTRAINT FK_quotations_12 FOREIGN KEY (supplier_quote_id, request_id) REFERENCES dbo.supplier_quotes (supplier_quote_id, request_id),
    CONSTRAINT UQ_quote_request UNIQUE(quotation_id,request_id),
    CONSTRAINT FK_decision_owner FOREIGN KEY(request_id,decided_by) REFERENCES dbo.product_requests(request_id,buyer_id),
    CONSTRAINT CK_decision CHECK (
      (approval_status IN ('pending','expired') AND decided_by IS NULL AND decision_date IS NULL) OR
      (approval_status IN ('approved','rejected') AND decided_by IS NOT NULL AND decision_date IS NOT NULL AND decision_date >= quote_date AND decision_date <= valid_until)),
    CONSTRAINT FK_quotations_17 FOREIGN KEY (decided_by) REFERENCES dbo.buyers (buyer_id),
    CONSTRAINT CK_quotations_34 CHECK (valid_until IS NULL OR valid_until >= quote_date),
    CONSTRAINT CK_quotations_38 CHECK (approval_status IN ('pending', 'approved', 'rejected', 'expired'))
);

ALTER TABLE dbo.sales_orders ADD CONSTRAINT FK_order_quote FOREIGN KEY(quotation_id,request_id) REFERENCES dbo.quotations(quotation_id,request_id);

CREATE TABLE dbo.shipments (
    shipment_id INT IDENTITY(1,1) PRIMARY KEY,
    order_id INT NOT NULL UNIQUE,
    emp_id INT,
    carrier VARCHAR(100) NOT NULL,
    tracking_no VARCHAR(100),
    origin VARCHAR(255) NOT NULL,
    destination VARCHAR(255) NOT NULL,
    est_delivery DATETIME2,
    status VARCHAR(50) NOT NULL DEFAULT 'pending',
    FOREIGN KEY (order_id) REFERENCES sales_orders(order_id),
    FOREIGN KEY (emp_id) REFERENCES employees(emp_id),
    CONSTRAINT CK_shipments_39 CHECK (status IN ('pending', 'in_transit', 'delivered', 'cancelled'))
);

CREATE TABLE dbo.shipment_updates (
    shipment_id INT NOT NULL,
    update_no INT NOT NULL CHECK (update_no > 0),
    updated_by INT NOT NULL,
    update_time DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME(),
    location VARCHAR(255),
    status VARCHAR(50) NOT NULL CHECK(status IN ('pending','in_transit','delivered','cancelled')),
    PRIMARY KEY (shipment_id, update_no),
    FOREIGN KEY (shipment_id) REFERENCES shipments(shipment_id),
    CONSTRAINT FK_shipment_updates_16 FOREIGN KEY (updated_by) REFERENCES dbo.employees (emp_id)
);

CREATE TABLE dbo.customs_records (
    customs_id INT IDENTITY(1,1) PRIMARY KEY,
    shipment_id INT NOT NULL,
    declaration_ref VARCHAR(100) UNIQUE NOT NULL,
    clearance_status VARCHAR(50) NOT NULL DEFAULT 'pending',
    clearance_date DATETIME2,
    FOREIGN KEY (shipment_id) REFERENCES shipments(shipment_id),
    CONSTRAINT CK_customs_records_42 CHECK (clearance_status IN ('pending', 'held', 'cleared', 'rejected'))
);

CREATE TABLE dbo.payments (
    payment_id INT IDENTITY(1,1) PRIMARY KEY,
    order_id INT NOT NULL,
    amount DECIMAL(10, 2) NOT NULL CHECK (amount > 0),
    method VARCHAR(50) NOT NULL,
    payment_date DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME(),
    status VARCHAR(50) NOT NULL DEFAULT 'pending',
    FOREIGN KEY (order_id) REFERENCES sales_orders(order_id),
    CONSTRAINT CK_payments_40 CHECK (status IN ('pending', 'completed', 'failed', 'cancelled'))
);

CREATE TABLE dbo.comments (
    comment_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT NOT NULL,
    request_id INT,
    order_id INT,
    content VARCHAR(MAX) NOT NULL,
    comment_date DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME(),
    FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (request_id) REFERENCES product_requests(request_id),
    FOREIGN KEY (order_id) REFERENCES sales_orders(order_id),
    CONSTRAINT CK_comments_18 CHECK ((request_id IS NOT NULL AND order_id IS NULL) OR (request_id IS NULL AND order_id IS NOT NULL))
);

CREATE UNIQUE INDEX UX_users_phone ON dbo.users(phone) WHERE phone IS NOT NULL;
CREATE UNIQUE INDEX UX_shipments_tracking ON dbo.shipments(tracking_no) WHERE tracking_no IS NOT NULL;
CREATE UNIQUE INDEX UX_request_items_order_line ON dbo.request_items(order_id, order_line_no) WHERE order_id IS NOT NULL AND order_line_no IS NOT NULL;
COMMIT TRANSACTION;
GO

CREATE TABLE dbo.quotation_policy(
 policy_id INT PRIMARY KEY CHECK(policy_id=1),
 validity_days INT NOT NULL CHECK(validity_days BETWEEN 1 AND 3650),
 updated_by INT NOT NULL REFERENCES dbo.employees(emp_id),
 updated_at DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

GO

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

GO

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

GO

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

INSERT INTO dbo.users (user_type, f_name, l_name, email, phone, password_hash)
VALUES ('employee', 'Admin', 'User', 'admin@tradebridge.test', '+201000000000', @passHash);
DECLARE @adminId INT = SCOPE_IDENTITY();
INSERT INTO dbo.employees (emp_id, job_title, hire_date) VALUES (@adminId, 'Administrator', CAST(GETUTCDATE() AS DATE));
INSERT INTO dbo.employee_permissions (emp_id, permission) VALUES (@adminId, 'administrator');
INSERT INTO dbo.quotation_policy (policy_id, validity_days, updated_by) VALUES (1, 7, @adminId);

INSERT INTO dbo.users (user_type, f_name, l_name, email, phone, password_hash)
VALUES ('employee', 'Trade', 'Coordinator', 'employee@tradebridge.test', '+201000000003', @passHash);
DECLARE @empId INT = SCOPE_IDENTITY();
INSERT INTO dbo.employees (emp_id, job_title, hire_date) VALUES (@empId, 'Operations Coordinator', CAST(GETUTCDATE() AS DATE));
INSERT INTO dbo.employee_permissions (emp_id, permission) VALUES
    (@empId, 'requests'), (@empId, 'purchasing'), (@empId, 'shipping'), (@empId, 'payments'), (@empId, 'reports');

INSERT INTO dbo.users (user_type, f_name, l_name, email, phone, password_hash)
VALUES ('buyer', 'Demo', 'Buyer', 'buyer@tradebridge.test', '+201000000001', @passHash);
DECLARE @buyerId INT = SCOPE_IDENTITY();
INSERT INTO dbo.buyers (buyer_id, country, city, street, postal_code)
VALUES (@buyerId, 'Italy', 'Rome', 'Trade Street 1', '00100');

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

INSERT INTO dbo.products (name, category, material, specifications, base_price, currency, created_by)
VALUES ('Oak Chair', 'Furniture', 'Oak', 'Handcrafted solid oak chair', 1000.00, 'EGP', @sup1Id);
DECLARE @prodId INT = SCOPE_IDENTITY();
INSERT INTO dbo.offers (supplier_id, product_id, offered_price, currency, lead_time)
VALUES (@sup1Id, @prodId, 950.00, 'EGP', '14');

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

GO

-- Larger sample data set: 15 more users, 40 orders and everything linked to them.
-- Run once, after SeedDemoData.sql. Every account signs in with Password123.
-- Dates move with the day you run it, so requests, orders and reports always look recent.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
SET NOCOUNT ON;
BEGIN TRANSACTION;

IF (SELECT COUNT(*) FROM dbo.users) <> 5 OR (SELECT COUNT(*) FROM dbo.sales_orders) <> 1
    THROW 52000, 'Run this once, right after SeedDemoData.sql on a new database.', 1;

DECLARE @pw VARCHAR(255) = CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'Password123'), 2);
DECLARE @d INT = DATEDIFF(day, '2026-12-26', SYSUTCDATETIME());

-- users (15)
SET IDENTITY_INSERT dbo.users ON;
INSERT INTO dbo.users (id, user_type, f_name, l_name, email, phone, password_hash, created_at) VALUES
    (6, N'buyer', N'Youssef', N'Elfarouk', N'buyer5@showcase.test', N'01000000006', @pw, DATEADD(day, @d, CAST('2026-12-06T12:37:35.885' AS DATETIME2(3)))),
    (11, N'buyer', N'Youssef', N'Elfarouk', N'buyer6@showcase.test', N'45191651', @pw, DATEADD(day, @d, CAST('2026-12-19T19:05:03.803' AS DATETIME2(3)))),
    (12, N'buyer', N'eslam', N'mahmoud', N'buyer7@showcase.test', N'123545498', @pw, DATEADD(day, @d, CAST('2026-12-19T19:07:16.544' AS DATETIME2(3)))),
    (13, N'supplier', N'Mahmoud', N'ezzat', N'supplier5@showcase.test', N'65195195', @pw, DATEADD(day, @d, CAST('2026-12-19T19:10:25.358' AS DATETIME2(3)))),
    (14, N'employee', N'Mona', N'Fahmy', N'ops@showcase.test', NULL, @pw, DATEADD(day, @d, CAST('2026-05-25T08:16:20.921' AS DATETIME2(3)))),
    (15, N'employee', N'Karim', N'Hassan', N'admin@showcase.test', NULL, @pw, DATEADD(day, @d, CAST('2026-05-26T08:16:20.921' AS DATETIME2(3)))),
    (16, N'employee', N'Nora', N'Adel', N'finance@showcase.test', NULL, @pw, DATEADD(day, @d, CAST('2026-05-27T08:16:20.921' AS DATETIME2(3)))),
    (17, N'buyer', N'Luca', N'Rossi', N'buyer@showcase.test', NULL, @pw, DATEADD(day, @d, CAST('2026-05-28T08:16:20.921' AS DATETIME2(3)))),
    (18, N'buyer', N'Sara', N'Martin', N'buyer2@showcase.test', NULL, @pw, DATEADD(day, @d, CAST('2026-05-29T08:16:20.921' AS DATETIME2(3)))),
    (19, N'buyer', N'Noah', N'Stone', N'buyer3@showcase.test', NULL, @pw, DATEADD(day, @d, CAST('2026-05-30T08:16:20.921' AS DATETIME2(3)))),
    (20, N'buyer', N'Salma', N'Nabil', N'buyer4@showcase.test', NULL, @pw, DATEADD(day, @d, CAST('2026-05-31T08:16:20.921' AS DATETIME2(3)))),
    (21, N'supplier', N'Omar', N'Hany', N'supplier@showcase.test', NULL, @pw, DATEADD(day, @d, CAST('2026-06-01T08:16:20.921' AS DATETIME2(3)))),
    (22, N'supplier', N'Leila', N'Ali', N'supplier2@showcase.test', NULL, @pw, DATEADD(day, @d, CAST('2026-06-02T08:16:20.921' AS DATETIME2(3)))),
    (23, N'supplier', N'Tarek', N'Nour', N'supplier3@showcase.test', NULL, @pw, DATEADD(day, @d, CAST('2026-06-03T08:16:20.921' AS DATETIME2(3)))),
    (24, N'supplier', N'Dina', N'Sami', N'supplier4@showcase.test', NULL, @pw, DATEADD(day, @d, CAST('2026-06-04T08:16:20.921' AS DATETIME2(3))));
SET IDENTITY_INSERT dbo.users OFF;

-- employees (3)
INSERT INTO dbo.employees (emp_id, job_title, hire_date) VALUES
    (14, N'Trade coordinator', DATEADD(day, @d, CAST('2026-05-05T00:00:00.000' AS DATETIME2(3)))),
    (15, N'Trade administrator', DATEADD(day, @d, CAST('2026-05-05T00:00:00.000' AS DATETIME2(3)))),
    (16, N'Accounts specialist', DATEADD(day, @d, CAST('2026-05-05T00:00:00.000' AS DATETIME2(3))));

-- employee_permissions (8)
INSERT INTO dbo.employee_permissions (emp_id, permission) VALUES
    (14, N'payments'),
    (14, N'purchasing'),
    (14, N'reports'),
    (14, N'requests'),
    (14, N'shipping'),
    (15, N'administrator'),
    (16, N'payments'),
    (16, N'reports');

-- suppliers (5)
INSERT INTO dbo.suppliers (supplier_id, company_name, business_address) VALUES
    (13, N'masna3 elkarasy', N'Zewail St.'),
    (21, N'Nile Oak Studio', N'Cairo, Egypt'),
    (22, N'Delta Modern Works', N'Alexandria, Egypt'),
    (23, N'Portside Interiors', N'Damietta, Egypt'),
    (24, N'Cedar House', N'Mansoura, Egypt');

-- buyers (7)
INSERT INTO dbo.buyers (buyer_id, country, street, city, postal_code) VALUES
    (6, N'Egypt', N'10 Sample St.', N'Assiut', N'71511'),
    (11, N'Egypt', N'16 Sample St.', N'Assiut', N'8456'),
    (12, N'Egypt', N'dwdwd', N'dwd', N'8949845'),
    (17, N'Italy', N'14 Via Siena', N'Rome', N'00184'),
    (18, N'France', N'18 Rue des Pins', N'Lyon', N'69002'),
    (19, N'USA', N'51 River Street', N'Boston', N'02111'),
    (20, N'Egypt', N'12 Nile Street', N'Giza', N'12611');

-- products (35)
SET IDENTITY_INSERT dbo.products ON;
INSERT INTO dbo.products (currency, product_id, name, category, material, specifications, base_price, created_by) VALUES
    (N'EGP', 2, N'Chairs', N'Furniture', N'Wood', N'Comfortable', 100.00, 13),
    (N'EGP', 3, N'Chairs', N'Furniture', N'Wood', N'Comfortable', 300.00, 13),
    (N'EGP', 4, N'Nile Dining chair', N'Dining', N'Oak', N'Curved back, 500 x 500 x 900 mm', 5500.00, 21),
    (N'EGP', 5, N'Nile Dining table', N'Dining', N'Oak', N'Six seats, 1600 x 900 x 750 mm', 16500.00, 21),
    (N'EGP', 6, N'Nile Writing desk', N'Office', N'Walnut', N'Two drawers, 1400 x 650 x 750 mm', 12500.00, 21),
    (N'EGP', 7, N'Nile Office chair', N'Office', N'Beech', N'Upholstered seat, 550 x 540 x 920 mm', 4800.00, 21),
    (N'EGP', 8, N'Nile Coffee table', N'Living', N'Ash', N'Rounded corners, 1000 x 550 x 450 mm', 7300.00, 21),
    (N'EGP', 9, N'Nile Sideboard', N'Living', N'Ash', N'Sliding doors, 1600 x 450 x 800 mm', 15000.00, 21),
    (N'EGP', 10, N'Nile Wall shelf', N'Storage', N'Pine', N'Concealed fittings, 900 x 240 x 45 mm', 1800.00, 21),
    (N'EGP', 11, N'Nile Bookcase', N'Storage', N'Pine', N'Five shelves, 1000 x 350 x 1900 mm', 7600.00, 21),
    (N'EGP', 12, N'Delta Dining chair', N'Dining', N'Oak', N'Curved back, 500 x 500 x 900 mm', 5600.00, 22),
    (N'EGP', 13, N'Delta Dining table', N'Dining', N'Oak', N'Six seats, 1600 x 900 x 750 mm', 16600.00, 22),
    (N'EGP', 14, N'Delta Writing desk', N'Office', N'Walnut', N'Two drawers, 1400 x 650 x 750 mm', 12600.00, 22),
    (N'EGP', 15, N'Delta Office chair', N'Office', N'Beech', N'Upholstered seat, 550 x 540 x 920 mm', 4900.00, 22),
    (N'EGP', 16, N'Delta Coffee table', N'Living', N'Ash', N'Rounded corners, 1000 x 550 x 450 mm', 7400.00, 22),
    (N'EGP', 17, N'Delta Sideboard', N'Living', N'Ash', N'Sliding doors, 1600 x 450 x 800 mm', 15100.00, 22),
    (N'EGP', 18, N'Delta Wall shelf', N'Storage', N'Pine', N'Concealed fittings, 900 x 240 x 45 mm', 1900.00, 22),
    (N'EGP', 19, N'Delta Bookcase', N'Storage', N'Pine', N'Five shelves, 1000 x 350 x 1900 mm', 7700.00, 22),
    (N'EGP', 20, N'Port Dining chair', N'Dining', N'Oak', N'Curved back, 500 x 500 x 900 mm', 5700.00, 23),
    (N'EGP', 21, N'Port Dining table', N'Dining', N'Oak', N'Six seats, 1600 x 900 x 750 mm', 16700.00, 23),
    (N'EGP', 22, N'Port Writing desk', N'Office', N'Walnut', N'Two drawers, 1400 x 650 x 750 mm', 12700.00, 23),
    (N'EGP', 23, N'Port Office chair', N'Office', N'Beech', N'Upholstered seat, 550 x 540 x 920 mm', 5000.00, 23),
    (N'EGP', 24, N'Port Coffee table', N'Living', N'Ash', N'Rounded corners, 1000 x 550 x 450 mm', 7500.00, 23),
    (N'EGP', 25, N'Port Sideboard', N'Living', N'Ash', N'Sliding doors, 1600 x 450 x 800 mm', 15200.00, 23),
    (N'EGP', 26, N'Port Wall shelf', N'Storage', N'Pine', N'Concealed fittings, 900 x 240 x 45 mm', 2000.00, 23),
    (N'EGP', 27, N'Port Bookcase', N'Storage', N'Pine', N'Five shelves, 1000 x 350 x 1900 mm', 7800.00, 23),
    (N'EGP', 28, N'Cedar Dining chair', N'Dining', N'Oak', N'Curved back, 500 x 500 x 900 mm', 5800.00, 24),
    (N'EGP', 29, N'Cedar Dining table', N'Dining', N'Oak', N'Six seats, 1600 x 900 x 750 mm', 16800.00, 24),
    (N'EGP', 30, N'Cedar Writing desk', N'Office', N'Walnut', N'Two drawers, 1400 x 650 x 750 mm', 12800.00, 24),
    (N'EGP', 31, N'Cedar Office chair', N'Office', N'Beech', N'Upholstered seat, 550 x 540 x 920 mm', 5100.00, 24),
    (N'EGP', 32, N'Cedar Coffee table', N'Living', N'Ash', N'Rounded corners, 1000 x 550 x 450 mm', 7600.00, 24),
    (N'EGP', 33, N'Cedar Sideboard', N'Living', N'Ash', N'Sliding doors, 1600 x 450 x 800 mm', 15300.00, 24),
    (N'EGP', 34, N'Cedar Wall shelf', N'Storage', N'Pine', N'Concealed fittings, 900 x 240 x 45 mm', 2100.00, 24),
    (N'EGP', 35, N'Cedar Bookcase', N'Storage', N'Pine', N'Five shelves, 1000 x 350 x 1900 mm', 7900.00, 24),
    (N'EGP', 36, N'spdf', N'adsdv', N'sdvsdv', N'sdv', 0.00, 21);
SET IDENTITY_INSERT dbo.products OFF;

-- offers (29)
INSERT INTO dbo.offers (currency, supplier_id, product_id, offered_price, lead_time) VALUES
    (N'EGP', 21, 4, 5000.00, N'10'),
    (N'EGP', 21, 5, 16000.00, N'11'),
    (N'EGP', 21, 6, 12000.00, N'12'),
    (N'EGP', 21, 7, 4300.00, N'13'),
    (N'EGP', 21, 8, 6800.00, N'14'),
    (N'EGP', 21, 9, 14500.00, N'15'),
    (N'EGP', 21, 10, 1300.00, N'16'),
    (N'EGP', 21, 35, 20000.00, N'0'),
    (N'EGP', 22, 12, 5100.00, N'11'),
    (N'EGP', 22, 13, 16100.00, N'12'),
    (N'EGP', 22, 14, 12100.00, N'13'),
    (N'EGP', 22, 15, 4400.00, N'14'),
    (N'EGP', 22, 16, 6900.00, N'15'),
    (N'EGP', 22, 17, 14600.00, N'16'),
    (N'EGP', 22, 18, 1400.00, N'17'),
    (N'EGP', 23, 20, 5200.00, N'12'),
    (N'EGP', 23, 21, 16200.00, N'13'),
    (N'EGP', 23, 22, 12200.00, N'14'),
    (N'EGP', 23, 23, 4500.00, N'15'),
    (N'EGP', 23, 24, 7000.00, N'16'),
    (N'EGP', 23, 25, 14700.00, N'17'),
    (N'EGP', 23, 26, 1500.00, N'18'),
    (N'EGP', 24, 28, 5300.00, N'13'),
    (N'EGP', 24, 29, 16300.00, N'14'),
    (N'EGP', 24, 30, 12300.00, N'15'),
    (N'EGP', 24, 31, 4600.00, N'16'),
    (N'EGP', 24, 32, 7100.00, N'17'),
    (N'EGP', 24, 33, 14800.00, N'18'),
    (N'EGP', 24, 34, 1600.00, N'19');

-- product_requests (73)
SET IDENTITY_INSERT dbo.product_requests ON;
INSERT INTO dbo.product_requests (buyer_id, request_id, status, request_date, deadline, notes, dimension_unit) VALUES
    (12, 2, N'pending', DATEADD(day, @d, CAST('2026-12-19T19:08:20.754' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-18T00:00:00.000' AS DATETIME2(3))), NULL, N'mm'),
    (17, 3, N'pending', DATEADD(day, @d, CAST('2026-12-20T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-03T08:16:20.921' AS DATETIME2(3))), N'TB1-01 / Guest house / Rome, Italy', N'mm'),
    (17, 4, N'assigned', DATEADD(day, @d, CAST('2026-12-19T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-02T08:16:20.921' AS DATETIME2(3))), N'TB1-02 / Cafe terrace / Rome, Italy', N'mm'),
    (17, 5, N'assigned', DATEADD(day, @d, CAST('2026-12-18T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-01T08:16:20.921' AS DATETIME2(3))), N'TB1-03 / Training centre / Rome, Italy', N'mm'),
    (17, 6, N'quoted', DATEADD(day, @d, CAST('2026-12-18T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-01T08:16:20.921' AS DATETIME2(3))), N'TB1-04 / Reading room / Rome, Italy', N'mm'),
    (17, 7, N'quoted', DATEADD(day, @d, CAST('2026-12-14T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-28T08:16:20.921' AS DATETIME2(3))), N'TB1-05 / Meeting suite / Rome, Italy', N'mm'),
    (17, 8, N'quoted', DATEADD(day, @d, CAST('2026-12-03T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-17T08:16:20.921' AS DATETIME2(3))), N'TB1-06 / Library extension / Rome, Italy', N'mm'),
    (17, 9, N'cancelled', DATEADD(day, @d, CAST('2026-12-12T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-26T08:16:20.921' AS DATETIME2(3))), N'TB1-07 / Reception / Rome, Italy', N'mm'),
    (17, 10, N'closed', DATEADD(day, @d, CAST('2026-12-16T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-30T08:16:20.921' AS DATETIME2(3))), N'TB1-08 / Private dining / Rome, Italy', N'mm'),
    (17, 11, N'closed', DATEADD(day, @d, CAST('2026-12-15T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-29T08:16:20.921' AS DATETIME2(3))), N'TB1-09 / Oak dining set / Rome, Italy', N'mm'),
    (17, 12, N'closed', DATEADD(day, @d, CAST('2026-12-15T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-29T08:16:20.921' AS DATETIME2(3))), N'TB1-10 / Studio / Rome, Italy', N'mm'),
    (17, 13, N'closed', DATEADD(day, @d, CAST('2026-12-11T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-25T08:16:20.921' AS DATETIME2(3))), N'TB1-11 / Showroom / Rome, Italy', N'mm'),
    (17, 14, N'closed', DATEADD(day, @d, CAST('2026-11-28T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-12T08:16:20.921' AS DATETIME2(3))), N'TB1-12 / Design lab / Rome, Italy', N'mm'),
    (17, 15, N'closed', DATEADD(day, @d, CAST('2026-11-18T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-02T08:16:20.921' AS DATETIME2(3))), N'TB1-13 / Conference hall / Rome, Italy', N'mm'),
    (17, 16, N'closed', DATEADD(day, @d, CAST('2026-10-24T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2026-12-08T08:16:20.921' AS DATETIME2(3))), N'TB1-14 / Hotel lobby / Rome, Italy', N'mm'),
    (17, 17, N'closed', DATEADD(day, @d, CAST('2026-12-12T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-26T08:16:20.921' AS DATETIME2(3))), N'TB1-15 / Annex / Rome, Italy', N'mm'),
    (17, 18, N'closed', DATEADD(day, @d, CAST('2026-12-16T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-30T08:16:20.921' AS DATETIME2(3))), N'TB1-16 / Clubhouse / Rome, Italy', N'mm'),
    (17, 19, N'closed', DATEADD(day, @d, CAST('2026-09-28T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2026-11-12T08:16:20.921' AS DATETIME2(3))), N'TB1-17 / City apartment / Rome, Italy', N'mm'),
    (17, 20, N'quoted', DATEADD(day, @d, CAST('2026-12-17T08:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-31T08:16:20.921' AS DATETIME2(3))), N'TB1-18 / Workspace / Rome, Italy', N'mm'),
    (18, 21, N'pending', DATEADD(day, @d, CAST('2026-12-20T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-03T06:16:20.921' AS DATETIME2(3))), N'TB2-01 / Guest house / Lyon, France', N'mm'),
    (18, 22, N'assigned', DATEADD(day, @d, CAST('2026-12-19T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-02T06:16:20.921' AS DATETIME2(3))), N'TB2-02 / Cafe terrace / Lyon, France', N'mm'),
    (18, 23, N'assigned', DATEADD(day, @d, CAST('2026-12-18T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-01T06:16:20.921' AS DATETIME2(3))), N'TB2-03 / Training centre / Lyon, France', N'mm'),
    (18, 24, N'quoted', DATEADD(day, @d, CAST('2026-12-18T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-01T06:16:20.921' AS DATETIME2(3))), N'TB2-04 / Reading room / Lyon, France', N'mm'),
    (18, 25, N'quoted', DATEADD(day, @d, CAST('2026-12-14T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-28T06:16:20.921' AS DATETIME2(3))), N'TB2-05 / Meeting suite / Lyon, France', N'mm'),
    (18, 26, N'quoted', DATEADD(day, @d, CAST('2026-12-03T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-17T06:16:20.921' AS DATETIME2(3))), N'TB2-06 / Library extension / Lyon, France', N'mm'),
    (18, 27, N'cancelled', DATEADD(day, @d, CAST('2026-12-12T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-26T06:16:20.921' AS DATETIME2(3))), N'TB2-07 / Reception / Lyon, France', N'mm'),
    (18, 28, N'closed', DATEADD(day, @d, CAST('2026-12-16T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-30T06:16:20.921' AS DATETIME2(3))), N'TB2-08 / Private dining / Lyon, France', N'mm'),
    (18, 29, N'closed', DATEADD(day, @d, CAST('2026-12-15T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-29T06:16:20.921' AS DATETIME2(3))), N'TB2-09 / Oak dining set / Lyon, France', N'mm'),
    (18, 30, N'closed', DATEADD(day, @d, CAST('2026-12-15T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-29T06:16:20.921' AS DATETIME2(3))), N'TB2-10 / Studio / Lyon, France', N'mm'),
    (18, 31, N'closed', DATEADD(day, @d, CAST('2026-12-11T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-25T06:16:20.921' AS DATETIME2(3))), N'TB2-11 / Showroom / Lyon, France', N'mm'),
    (18, 32, N'closed', DATEADD(day, @d, CAST('2026-11-28T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-12T06:16:20.921' AS DATETIME2(3))), N'TB2-12 / Design lab / Lyon, France', N'mm'),
    (18, 33, N'closed', DATEADD(day, @d, CAST('2026-11-14T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2026-12-29T06:16:20.921' AS DATETIME2(3))), N'TB2-13 / Conference hall / Lyon, France', N'mm'),
    (18, 34, N'closed', DATEADD(day, @d, CAST('2026-10-20T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2026-12-04T06:16:20.921' AS DATETIME2(3))), N'TB2-14 / Hotel lobby / Lyon, France', N'mm'),
    (18, 35, N'closed', DATEADD(day, @d, CAST('2026-12-12T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-26T06:16:20.921' AS DATETIME2(3))), N'TB2-15 / Annex / Lyon, France', N'mm'),
    (18, 36, N'closed', DATEADD(day, @d, CAST('2026-12-16T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-30T06:16:20.921' AS DATETIME2(3))), N'TB2-16 / Clubhouse / Lyon, France', N'mm'),
    (18, 37, N'closed', DATEADD(day, @d, CAST('2026-09-24T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2026-11-08T06:16:20.921' AS DATETIME2(3))), N'TB2-17 / City apartment / Lyon, France', N'mm'),
    (18, 38, N'quoted', DATEADD(day, @d, CAST('2026-12-17T06:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-31T06:16:20.921' AS DATETIME2(3))), N'TB2-18 / Workspace / Lyon, France', N'mm'),
    (19, 39, N'pending', DATEADD(day, @d, CAST('2026-12-20T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-03T04:16:20.921' AS DATETIME2(3))), N'TB3-01 / Guest house / Boston, USA', N'mm'),
    (19, 40, N'assigned', DATEADD(day, @d, CAST('2026-12-19T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-02T04:16:20.921' AS DATETIME2(3))), N'TB3-02 / Cafe terrace / Boston, USA', N'mm'),
    (19, 41, N'assigned', DATEADD(day, @d, CAST('2026-12-18T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-01T04:16:20.921' AS DATETIME2(3))), N'TB3-03 / Training centre / Boston, USA', N'mm'),
    (19, 42, N'quoted', DATEADD(day, @d, CAST('2026-12-18T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-01T04:16:20.921' AS DATETIME2(3))), N'TB3-04 / Reading room / Boston, USA', N'mm'),
    (19, 43, N'quoted', DATEADD(day, @d, CAST('2026-12-14T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-28T04:16:20.921' AS DATETIME2(3))), N'TB3-05 / Meeting suite / Boston, USA', N'mm'),
    (19, 44, N'quoted', DATEADD(day, @d, CAST('2026-12-03T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-17T04:16:20.921' AS DATETIME2(3))), N'TB3-06 / Library extension / Boston, USA', N'mm'),
    (19, 45, N'cancelled', DATEADD(day, @d, CAST('2026-12-12T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-26T04:16:20.921' AS DATETIME2(3))), N'TB3-07 / Reception / Boston, USA', N'mm'),
    (19, 46, N'closed', DATEADD(day, @d, CAST('2026-12-16T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-30T04:16:20.921' AS DATETIME2(3))), N'TB3-08 / Private dining / Boston, USA', N'mm'),
    (19, 47, N'closed', DATEADD(day, @d, CAST('2026-12-15T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-29T04:16:20.921' AS DATETIME2(3))), N'TB3-09 / Oak dining set / Boston, USA', N'mm'),
    (19, 48, N'closed', DATEADD(day, @d, CAST('2026-12-15T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-29T04:16:20.921' AS DATETIME2(3))), N'TB3-10 / Studio / Boston, USA', N'mm'),
    (19, 49, N'closed', DATEADD(day, @d, CAST('2026-12-11T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-25T04:16:20.921' AS DATETIME2(3))), N'TB3-11 / Showroom / Boston, USA', N'mm'),
    (19, 50, N'closed', DATEADD(day, @d, CAST('2026-11-28T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-12T04:16:20.921' AS DATETIME2(3))), N'TB3-12 / Design lab / Boston, USA', N'mm'),
    (19, 51, N'closed', DATEADD(day, @d, CAST('2026-11-10T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2026-12-25T04:16:20.921' AS DATETIME2(3))), N'TB3-13 / Conference hall / Boston, USA', N'mm'),
    (19, 52, N'closed', DATEADD(day, @d, CAST('2026-10-16T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2026-11-30T04:16:20.921' AS DATETIME2(3))), N'TB3-14 / Hotel lobby / Boston, USA', N'mm'),
    (19, 53, N'closed', DATEADD(day, @d, CAST('2026-12-12T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-26T04:16:20.921' AS DATETIME2(3))), N'TB3-15 / Annex / Boston, USA', N'mm'),
    (19, 54, N'closed', DATEADD(day, @d, CAST('2026-12-16T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-30T04:16:20.921' AS DATETIME2(3))), N'TB3-16 / Clubhouse / Boston, USA', N'mm'),
    (19, 55, N'closed', DATEADD(day, @d, CAST('2026-09-20T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2026-11-04T04:16:20.921' AS DATETIME2(3))), N'TB3-17 / City apartment / Boston, USA', N'mm'),
    (19, 56, N'quoted', DATEADD(day, @d, CAST('2026-12-17T04:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-31T04:16:20.921' AS DATETIME2(3))), N'TB3-18 / Workspace / Boston, USA', N'mm'),
    (20, 57, N'pending', DATEADD(day, @d, CAST('2026-12-20T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-03T02:16:20.921' AS DATETIME2(3))), N'TB4-01 / Guest house / Giza, Egypt', N'mm'),
    (20, 58, N'assigned', DATEADD(day, @d, CAST('2026-12-19T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-02T02:16:20.921' AS DATETIME2(3))), N'TB4-02 / Cafe terrace / Giza, Egypt', N'mm'),
    (20, 59, N'assigned', DATEADD(day, @d, CAST('2026-12-18T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-01T02:16:20.921' AS DATETIME2(3))), N'TB4-03 / Training centre / Giza, Egypt', N'mm'),
    (20, 60, N'quoted', DATEADD(day, @d, CAST('2026-12-18T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-02-01T02:16:20.921' AS DATETIME2(3))), N'TB4-04 / Reading room / Giza, Egypt', N'mm'),
    (20, 61, N'quoted', DATEADD(day, @d, CAST('2026-12-14T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-28T02:16:20.921' AS DATETIME2(3))), N'TB4-05 / Meeting suite / Giza, Egypt', N'mm'),
    (20, 62, N'quoted', DATEADD(day, @d, CAST('2026-12-03T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-17T02:16:20.921' AS DATETIME2(3))), N'TB4-06 / Library extension / Giza, Egypt', N'mm'),
    (20, 63, N'cancelled', DATEADD(day, @d, CAST('2026-12-12T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-26T02:16:20.921' AS DATETIME2(3))), N'TB4-07 / Reception / Giza, Egypt', N'mm'),
    (20, 64, N'closed', DATEADD(day, @d, CAST('2026-12-16T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-30T02:16:20.921' AS DATETIME2(3))), N'TB4-08 / Private dining / Giza, Egypt', N'mm'),
    (20, 65, N'closed', DATEADD(day, @d, CAST('2026-12-15T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-29T02:16:20.921' AS DATETIME2(3))), N'TB4-09 / Oak dining set / Giza, Egypt', N'mm'),
    (20, 66, N'closed', DATEADD(day, @d, CAST('2026-12-15T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-29T02:16:20.921' AS DATETIME2(3))), N'TB4-10 / Studio / Giza, Egypt', N'mm'),
    (20, 67, N'closed', DATEADD(day, @d, CAST('2026-12-11T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-25T02:16:20.921' AS DATETIME2(3))), N'TB4-11 / Showroom / Giza, Egypt', N'mm'),
    (20, 68, N'closed', DATEADD(day, @d, CAST('2026-11-28T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-12T02:16:20.921' AS DATETIME2(3))), N'TB4-12 / Design lab / Giza, Egypt', N'mm'),
    (20, 69, N'closed', DATEADD(day, @d, CAST('2026-11-06T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2026-12-21T02:16:20.921' AS DATETIME2(3))), N'TB4-13 / Conference hall / Giza, Egypt', N'mm'),
    (20, 70, N'closed', DATEADD(day, @d, CAST('2026-10-12T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2026-11-26T02:16:20.921' AS DATETIME2(3))), N'TB4-14 / Hotel lobby / Giza, Egypt', N'mm'),
    (20, 71, N'closed', DATEADD(day, @d, CAST('2026-12-12T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-26T02:16:20.921' AS DATETIME2(3))), N'TB4-15 / Annex / Giza, Egypt', N'mm'),
    (20, 72, N'closed', DATEADD(day, @d, CAST('2026-12-16T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-30T02:16:20.921' AS DATETIME2(3))), N'TB4-16 / Clubhouse / Giza, Egypt', N'mm'),
    (20, 73, N'closed', DATEADD(day, @d, CAST('2026-09-16T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2026-10-31T02:16:20.921' AS DATETIME2(3))), N'TB4-17 / City apartment / Giza, Egypt', N'mm'),
    (20, 74, N'quoted', DATEADD(day, @d, CAST('2026-12-17T02:16:20.921' AS DATETIME2(3))), DATEADD(day, @d, CAST('2027-01-31T02:16:20.921' AS DATETIME2(3))), N'TB4-18 / Workspace / Giza, Egypt', N'mm');
SET IDENTITY_INSERT dbo.product_requests OFF;

-- assigned_to (128)
INSERT INTO dbo.assigned_to (request_id, supplier_id, assigned_date, assigned_by) VALUES
    (4, 21, DATEADD(day, @d, CAST('2026-12-19T12:16:20.921' AS DATETIME2(3))), 14),
    (4, 22, DATEADD(day, @d, CAST('2026-12-19T12:16:20.921' AS DATETIME2(3))), 14),
    (5, 21, DATEADD(day, @d, CAST('2026-12-18T12:16:20.921' AS DATETIME2(3))), 14),
    (5, 22, DATEADD(day, @d, CAST('2026-12-18T12:16:20.921' AS DATETIME2(3))), 14),
    (6, 21, DATEADD(day, @d, CAST('2026-12-18T12:16:20.921' AS DATETIME2(3))), 14),
    (6, 22, DATEADD(day, @d, CAST('2026-12-18T12:16:20.921' AS DATETIME2(3))), 14),
    (7, 21, DATEADD(day, @d, CAST('2026-12-14T12:16:20.921' AS DATETIME2(3))), 14),
    (7, 22, DATEADD(day, @d, CAST('2026-12-14T12:16:20.921' AS DATETIME2(3))), 14),
    (8, 22, DATEADD(day, @d, CAST('2026-12-03T12:16:20.921' AS DATETIME2(3))), 14),
    (8, 23, DATEADD(day, @d, CAST('2026-12-03T12:16:20.921' AS DATETIME2(3))), 14),
    (10, 21, DATEADD(day, @d, CAST('2026-12-16T12:16:20.921' AS DATETIME2(3))), 14),
    (10, 22, DATEADD(day, @d, CAST('2026-12-16T12:16:20.921' AS DATETIME2(3))), 14),
    (11, 21, DATEADD(day, @d, CAST('2026-12-15T12:16:20.921' AS DATETIME2(3))), 14),
    (11, 22, DATEADD(day, @d, CAST('2026-12-15T12:16:20.921' AS DATETIME2(3))), 14),
    (12, 22, DATEADD(day, @d, CAST('2026-12-15T12:16:20.921' AS DATETIME2(3))), 14),
    (12, 23, DATEADD(day, @d, CAST('2026-12-15T12:16:20.921' AS DATETIME2(3))), 14),
    (13, 21, DATEADD(day, @d, CAST('2026-12-11T12:16:20.921' AS DATETIME2(3))), 14),
    (13, 22, DATEADD(day, @d, CAST('2026-12-11T12:16:20.921' AS DATETIME2(3))), 14),
    (14, 21, DATEADD(day, @d, CAST('2026-11-28T12:16:20.921' AS DATETIME2(3))), 14),
    (14, 24, DATEADD(day, @d, CAST('2026-11-28T12:16:20.921' AS DATETIME2(3))), 14),
    (15, 21, DATEADD(day, @d, CAST('2026-11-18T12:16:20.921' AS DATETIME2(3))), 14),
    (15, 22, DATEADD(day, @d, CAST('2026-11-18T12:16:20.921' AS DATETIME2(3))), 14),
    (16, 22, DATEADD(day, @d, CAST('2026-10-24T12:16:20.921' AS DATETIME2(3))), 14),
    (16, 23, DATEADD(day, @d, CAST('2026-10-24T12:16:20.921' AS DATETIME2(3))), 14),
    (17, 23, DATEADD(day, @d, CAST('2026-12-12T12:16:20.921' AS DATETIME2(3))), 14),
    (17, 24, DATEADD(day, @d, CAST('2026-12-12T12:16:20.921' AS DATETIME2(3))), 14),
    (18, 21, DATEADD(day, @d, CAST('2026-12-16T12:16:20.921' AS DATETIME2(3))), 14),
    (18, 24, DATEADD(day, @d, CAST('2026-12-16T12:16:20.921' AS DATETIME2(3))), 14),
    (19, 21, DATEADD(day, @d, CAST('2026-09-28T12:16:20.921' AS DATETIME2(3))), 14),
    (19, 22, DATEADD(day, @d, CAST('2026-09-28T12:16:20.921' AS DATETIME2(3))), 14),
    (20, 22, DATEADD(day, @d, CAST('2026-12-17T12:16:20.921' AS DATETIME2(3))), 14),
    (20, 23, DATEADD(day, @d, CAST('2026-12-17T12:16:20.921' AS DATETIME2(3))), 14),
    (22, 22, DATEADD(day, @d, CAST('2026-12-19T10:16:20.921' AS DATETIME2(3))), 14),
    (22, 23, DATEADD(day, @d, CAST('2026-12-19T10:16:20.921' AS DATETIME2(3))), 14),
    (23, 22, DATEADD(day, @d, CAST('2026-12-18T10:16:20.921' AS DATETIME2(3))), 14),
    (23, 23, DATEADD(day, @d, CAST('2026-12-18T10:16:20.921' AS DATETIME2(3))), 14),
    (24, 22, DATEADD(day, @d, CAST('2026-12-18T10:16:20.921' AS DATETIME2(3))), 14),
    (24, 23, DATEADD(day, @d, CAST('2026-12-18T10:16:20.921' AS DATETIME2(3))), 14),
    (25, 22, DATEADD(day, @d, CAST('2026-12-14T10:16:20.921' AS DATETIME2(3))), 14),
    (25, 23, DATEADD(day, @d, CAST('2026-12-14T10:16:20.921' AS DATETIME2(3))), 14),
    (26, 23, DATEADD(day, @d, CAST('2026-12-03T10:16:20.921' AS DATETIME2(3))), 14),
    (26, 24, DATEADD(day, @d, CAST('2026-12-03T10:16:20.921' AS DATETIME2(3))), 14),
    (28, 22, DATEADD(day, @d, CAST('2026-12-16T10:16:20.921' AS DATETIME2(3))), 14),
    (28, 23, DATEADD(day, @d, CAST('2026-12-16T10:16:20.921' AS DATETIME2(3))), 14),
    (29, 22, DATEADD(day, @d, CAST('2026-12-15T10:16:20.921' AS DATETIME2(3))), 14),
    (29, 23, DATEADD(day, @d, CAST('2026-12-15T10:16:20.921' AS DATETIME2(3))), 14),
    (30, 23, DATEADD(day, @d, CAST('2026-12-15T10:16:20.921' AS DATETIME2(3))), 14),
    (30, 24, DATEADD(day, @d, CAST('2026-12-15T10:16:20.921' AS DATETIME2(3))), 14),
    (31, 22, DATEADD(day, @d, CAST('2026-12-11T10:16:20.921' AS DATETIME2(3))), 14),
    (31, 23, DATEADD(day, @d, CAST('2026-12-11T10:16:20.921' AS DATETIME2(3))), 14),
    (32, 21, DATEADD(day, @d, CAST('2026-11-28T10:16:20.921' AS DATETIME2(3))), 14),
    (32, 22, DATEADD(day, @d, CAST('2026-11-28T10:16:20.921' AS DATETIME2(3))), 14),
    (33, 22, DATEADD(day, @d, CAST('2026-11-14T10:16:20.921' AS DATETIME2(3))), 14),
    (33, 23, DATEADD(day, @d, CAST('2026-11-14T10:16:20.921' AS DATETIME2(3))), 14),
    (34, 23, DATEADD(day, @d, CAST('2026-10-20T10:16:20.921' AS DATETIME2(3))), 14),
    (34, 24, DATEADD(day, @d, CAST('2026-10-20T10:16:20.921' AS DATETIME2(3))), 14),
    (35, 21, DATEADD(day, @d, CAST('2026-12-12T10:16:20.921' AS DATETIME2(3))), 14),
    (35, 24, DATEADD(day, @d, CAST('2026-12-12T10:16:20.921' AS DATETIME2(3))), 14),
    (36, 21, DATEADD(day, @d, CAST('2026-12-16T10:16:20.921' AS DATETIME2(3))), 14),
    (36, 22, DATEADD(day, @d, CAST('2026-12-16T10:16:20.921' AS DATETIME2(3))), 14),
    (37, 22, DATEADD(day, @d, CAST('2026-09-24T10:16:20.921' AS DATETIME2(3))), 14),
    (37, 23, DATEADD(day, @d, CAST('2026-09-24T10:16:20.921' AS DATETIME2(3))), 14),
    (38, 23, DATEADD(day, @d, CAST('2026-12-17T10:16:20.921' AS DATETIME2(3))), 14),
    (38, 24, DATEADD(day, @d, CAST('2026-12-17T10:16:20.921' AS DATETIME2(3))), 14),
    (40, 23, DATEADD(day, @d, CAST('2026-12-19T08:16:20.921' AS DATETIME2(3))), 14),
    (40, 24, DATEADD(day, @d, CAST('2026-12-19T08:16:20.921' AS DATETIME2(3))), 14),
    (41, 23, DATEADD(day, @d, CAST('2026-12-18T08:16:20.921' AS DATETIME2(3))), 14),
    (41, 24, DATEADD(day, @d, CAST('2026-12-18T08:16:20.921' AS DATETIME2(3))), 14),
    (42, 23, DATEADD(day, @d, CAST('2026-12-18T08:16:20.921' AS DATETIME2(3))), 14),
    (42, 24, DATEADD(day, @d, CAST('2026-12-18T08:16:20.921' AS DATETIME2(3))), 14),
    (43, 23, DATEADD(day, @d, CAST('2026-12-14T08:16:20.921' AS DATETIME2(3))), 14),
    (43, 24, DATEADD(day, @d, CAST('2026-12-14T08:16:20.921' AS DATETIME2(3))), 14),
    (44, 21, DATEADD(day, @d, CAST('2026-12-03T08:16:20.921' AS DATETIME2(3))), 14),
    (44, 24, DATEADD(day, @d, CAST('2026-12-03T08:16:20.921' AS DATETIME2(3))), 14),
    (46, 23, DATEADD(day, @d, CAST('2026-12-16T08:16:20.921' AS DATETIME2(3))), 14),
    (46, 24, DATEADD(day, @d, CAST('2026-12-16T08:16:20.921' AS DATETIME2(3))), 14),
    (47, 23, DATEADD(day, @d, CAST('2026-12-15T08:16:20.921' AS DATETIME2(3))), 14),
    (47, 24, DATEADD(day, @d, CAST('2026-12-15T08:16:20.921' AS DATETIME2(3))), 14),
    (48, 21, DATEADD(day, @d, CAST('2026-12-15T08:16:20.921' AS DATETIME2(3))), 14),
    (48, 24, DATEADD(day, @d, CAST('2026-12-15T08:16:20.921' AS DATETIME2(3))), 14),
    (49, 23, DATEADD(day, @d, CAST('2026-12-11T08:16:20.921' AS DATETIME2(3))), 14),
    (49, 24, DATEADD(day, @d, CAST('2026-12-11T08:16:20.921' AS DATETIME2(3))), 14),
    (50, 22, DATEADD(day, @d, CAST('2026-11-28T08:16:20.921' AS DATETIME2(3))), 14),
    (50, 23, DATEADD(day, @d, CAST('2026-11-28T08:16:20.921' AS DATETIME2(3))), 14),
    (51, 23, DATEADD(day, @d, CAST('2026-11-10T08:16:20.921' AS DATETIME2(3))), 14),
    (51, 24, DATEADD(day, @d, CAST('2026-11-10T08:16:20.921' AS DATETIME2(3))), 14),
    (52, 21, DATEADD(day, @d, CAST('2026-10-16T08:16:20.921' AS DATETIME2(3))), 14),
    (52, 24, DATEADD(day, @d, CAST('2026-10-16T08:16:20.921' AS DATETIME2(3))), 14),
    (53, 21, DATEADD(day, @d, CAST('2026-12-12T08:16:20.921' AS DATETIME2(3))), 14),
    (53, 22, DATEADD(day, @d, CAST('2026-12-12T08:16:20.921' AS DATETIME2(3))), 14),
    (54, 22, DATEADD(day, @d, CAST('2026-12-16T08:16:20.921' AS DATETIME2(3))), 14),
    (54, 23, DATEADD(day, @d, CAST('2026-12-16T08:16:20.921' AS DATETIME2(3))), 14),
    (55, 23, DATEADD(day, @d, CAST('2026-09-20T08:16:20.921' AS DATETIME2(3))), 14),
    (55, 24, DATEADD(day, @d, CAST('2026-09-20T08:16:20.921' AS DATETIME2(3))), 14),
    (56, 21, DATEADD(day, @d, CAST('2026-12-17T08:16:20.921' AS DATETIME2(3))), 14),
    (56, 24, DATEADD(day, @d, CAST('2026-12-17T08:16:20.921' AS DATETIME2(3))), 14),
    (58, 21, DATEADD(day, @d, CAST('2026-12-19T06:16:20.921' AS DATETIME2(3))), 14),
    (58, 24, DATEADD(day, @d, CAST('2026-12-19T06:16:20.921' AS DATETIME2(3))), 14),
    (59, 21, DATEADD(day, @d, CAST('2026-12-18T06:16:20.921' AS DATETIME2(3))), 14),
    (59, 24, DATEADD(day, @d, CAST('2026-12-18T06:16:20.921' AS DATETIME2(3))), 14),
    (60, 21, DATEADD(day, @d, CAST('2026-12-18T06:16:20.921' AS DATETIME2(3))), 14),
    (60, 24, DATEADD(day, @d, CAST('2026-12-18T06:16:20.921' AS DATETIME2(3))), 14),
    (61, 21, DATEADD(day, @d, CAST('2026-12-14T06:16:20.921' AS DATETIME2(3))), 14),
    (61, 24, DATEADD(day, @d, CAST('2026-12-14T06:16:20.921' AS DATETIME2(3))), 14),
    (62, 21, DATEADD(day, @d, CAST('2026-12-03T06:16:20.921' AS DATETIME2(3))), 14),
    (62, 22, DATEADD(day, @d, CAST('2026-12-03T06:16:20.921' AS DATETIME2(3))), 14),
    (64, 21, DATEADD(day, @d, CAST('2026-12-16T06:16:20.921' AS DATETIME2(3))), 14),
    (64, 24, DATEADD(day, @d, CAST('2026-12-16T06:16:20.921' AS DATETIME2(3))), 14),
    (65, 21, DATEADD(day, @d, CAST('2026-12-15T06:16:20.921' AS DATETIME2(3))), 14),
    (65, 24, DATEADD(day, @d, CAST('2026-12-15T06:16:20.921' AS DATETIME2(3))), 14),
    (66, 21, DATEADD(day, @d, CAST('2026-12-15T06:16:20.921' AS DATETIME2(3))), 14),
    (66, 22, DATEADD(day, @d, CAST('2026-12-15T06:16:20.921' AS DATETIME2(3))), 14),
    (67, 21, DATEADD(day, @d, CAST('2026-12-11T06:16:20.921' AS DATETIME2(3))), 14),
    (67, 24, DATEADD(day, @d, CAST('2026-12-11T06:16:20.921' AS DATETIME2(3))), 14),
    (68, 23, DATEADD(day, @d, CAST('2026-11-28T06:16:20.921' AS DATETIME2(3))), 14),
    (68, 24, DATEADD(day, @d, CAST('2026-11-28T06:16:20.921' AS DATETIME2(3))), 14),
    (69, 21, DATEADD(day, @d, CAST('2026-11-06T06:16:20.921' AS DATETIME2(3))), 14),
    (69, 24, DATEADD(day, @d, CAST('2026-11-06T06:16:20.921' AS DATETIME2(3))), 14),
    (70, 21, DATEADD(day, @d, CAST('2026-10-12T06:16:20.921' AS DATETIME2(3))), 14),
    (70, 22, DATEADD(day, @d, CAST('2026-10-12T06:16:20.921' AS DATETIME2(3))), 14),
    (71, 22, DATEADD(day, @d, CAST('2026-12-12T06:16:20.921' AS DATETIME2(3))), 14),
    (71, 23, DATEADD(day, @d, CAST('2026-12-12T06:16:20.921' AS DATETIME2(3))), 14),
    (72, 23, DATEADD(day, @d, CAST('2026-12-16T06:16:20.921' AS DATETIME2(3))), 14),
    (72, 24, DATEADD(day, @d, CAST('2026-12-16T06:16:20.921' AS DATETIME2(3))), 14),
    (73, 21, DATEADD(day, @d, CAST('2026-09-16T06:16:20.921' AS DATETIME2(3))), 14),
    (73, 24, DATEADD(day, @d, CAST('2026-09-16T06:16:20.921' AS DATETIME2(3))), 14),
    (74, 21, DATEADD(day, @d, CAST('2026-12-17T06:16:20.921' AS DATETIME2(3))), 14),
    (74, 22, DATEADD(day, @d, CAST('2026-12-17T06:16:20.921' AS DATETIME2(3))), 14);

-- supplier_quotes (120)
SET IDENTITY_INSERT dbo.supplier_quotes ON;
INSERT INTO dbo.supplier_quotes (supplier_quote_id, supplier_id, request_id, status, price, currency, availability, production_time, created_at) VALUES
    (3, 22, 5, N'submitted', 102795.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-18T19:16:20.921' AS DATETIME2(3)))),
    (4, 21, 5, N'submitted', 97900.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-18T20:16:20.921' AS DATETIME2(3)))),
    (5, 22, 6, N'submitted', 124950.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-18T19:16:20.921' AS DATETIME2(3)))),
    (6, 21, 6, N'submitted', 119000.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-18T20:16:20.921' AS DATETIME2(3)))),
    (7, 22, 7, N'submitted', 47775.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-14T19:16:20.921' AS DATETIME2(3)))),
    (8, 21, 7, N'submitted', 45500.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-14T20:16:20.921' AS DATETIME2(3)))),
    (9, 23, 8, N'submitted', 128205.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-03T19:16:20.921' AS DATETIME2(3)))),
    (10, 22, 8, N'submitted', 122100.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-03T20:16:20.921' AS DATETIME2(3)))),
    (11, 22, 10, N'rejected', 147630.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-16T19:16:20.921' AS DATETIME2(3)))),
    (12, 21, 10, N'accepted', 140600.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-16T20:16:20.921' AS DATETIME2(3)))),
    (13, 22, 11, N'rejected', 105000.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-15T19:16:20.921' AS DATETIME2(3)))),
    (14, 21, 11, N'accepted', 100000.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-15T20:16:20.921' AS DATETIME2(3)))),
    (15, 23, 12, N'rejected', 94395.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-15T19:16:20.921' AS DATETIME2(3)))),
    (16, 22, 12, N'accepted', 89900.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-15T20:16:20.921' AS DATETIME2(3)))),
    (17, 22, 13, N'rejected', 123375.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-11T19:16:20.921' AS DATETIME2(3)))),
    (18, 21, 13, N'accepted', 117500.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-11T20:16:20.921' AS DATETIME2(3)))),
    (19, 21, 14, N'rejected', 175245.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-11-28T19:16:20.921' AS DATETIME2(3)))),
    (20, 24, 14, N'accepted', 166900.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-11-28T20:16:20.921' AS DATETIME2(3)))),
    (21, 22, 15, N'rejected', 27300.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-11-18T19:16:20.921' AS DATETIME2(3)))),
    (22, 21, 15, N'accepted', 26000.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-11-18T20:16:20.921' AS DATETIME2(3)))),
    (23, 23, 16, N'rejected', 72765.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-10-24T19:16:20.921' AS DATETIME2(3)))),
    (24, 22, 16, N'accepted', 69300.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-10-24T20:16:20.921' AS DATETIME2(3)))),
    (25, 24, 17, N'rejected', 105105.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-12T19:16:20.921' AS DATETIME2(3)))),
    (26, 23, 17, N'accepted', 100100.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-12T20:16:20.921' AS DATETIME2(3)))),
    (27, 21, 18, N'rejected', 129675.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-16T19:16:20.921' AS DATETIME2(3)))),
    (28, 24, 18, N'accepted', 123500.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-16T20:16:20.921' AS DATETIME2(3)))),
    (29, 22, 19, N'rejected', 47775.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-09-28T19:16:20.921' AS DATETIME2(3)))),
    (30, 21, 19, N'accepted', 45500.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-09-28T20:16:20.921' AS DATETIME2(3)))),
    (31, 23, 20, N'submitted', 128205.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-17T19:16:20.921' AS DATETIME2(3)))),
    (32, 22, 20, N'submitted', 122100.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-17T20:16:20.921' AS DATETIME2(3)))),
    (33, 23, 23, N'submitted', 2417.10, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-18T17:16:20.921' AS DATETIME2(3)))),
    (34, 22, 23, N'submitted', 2302.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-18T18:16:20.921' AS DATETIME2(3)))),
    (35, 23, 24, N'submitted', 3276.00, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-18T17:16:20.921' AS DATETIME2(3)))),
    (36, 22, 24, N'submitted', 3120.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-18T18:16:20.921' AS DATETIME2(3)))),
    (37, 23, 25, N'submitted', 672.00, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-14T17:16:20.921' AS DATETIME2(3)))),
    (38, 22, 25, N'submitted', 640.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-14T18:16:20.921' AS DATETIME2(3)))),
    (39, 24, 26, N'submitted', 1218.00, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-03T17:16:20.921' AS DATETIME2(3)))),
    (40, 23, 26, N'submitted', 1160.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-03T18:16:20.921' AS DATETIME2(3)))),
    (41, 23, 28, N'rejected', 2688.00, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-16T17:16:20.921' AS DATETIME2(3)))),
    (42, 22, 28, N'accepted', 2560.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-16T18:16:20.921' AS DATETIME2(3)))),
    (43, 23, 29, N'rejected', 1928.85, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-15T17:16:20.921' AS DATETIME2(3)))),
    (44, 22, 29, N'accepted', 1837.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-15T18:16:20.921' AS DATETIME2(3)))),
    (45, 24, 30, N'rejected', 1915.20, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-15T17:16:20.921' AS DATETIME2(3)))),
    (46, 23, 30, N'accepted', 1824.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-15T18:16:20.921' AS DATETIME2(3)))),
    (47, 23, 31, N'rejected', 1459.50, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-11T17:16:20.921' AS DATETIME2(3)))),
    (48, 22, 31, N'accepted', 1390.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-11T18:16:20.921' AS DATETIME2(3)))),
    (49, 22, 32, N'rejected', 1757.70, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-11-28T17:16:20.921' AS DATETIME2(3)))),
    (50, 21, 32, N'accepted', 1674.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-11-28T18:16:20.921' AS DATETIME2(3)))),
    (51, 23, 33, N'rejected', 945.00, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-11-14T17:16:20.921' AS DATETIME2(3)))),
    (52, 22, 33, N'accepted', 900.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-11-14T18:16:20.921' AS DATETIME2(3)))),
    (53, 24, 34, N'rejected', 1921.50, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-10-20T17:16:20.921' AS DATETIME2(3)))),
    (54, 23, 34, N'accepted', 1830.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-10-20T18:16:20.921' AS DATETIME2(3)))),
    (55, 21, 35, N'rejected', 2461.20, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-12T17:16:20.921' AS DATETIME2(3)))),
    (56, 24, 35, N'accepted', 2344.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-12T18:16:20.921' AS DATETIME2(3)))),
    (57, 22, 36, N'rejected', 3238.20, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-16T17:16:20.921' AS DATETIME2(3)))),
    (58, 21, 36, N'accepted', 3084.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-16T18:16:20.921' AS DATETIME2(3)))),
    (59, 23, 37, N'rejected', 672.00, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-09-24T17:16:20.921' AS DATETIME2(3)))),
    (60, 22, 37, N'accepted', 640.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-09-24T18:16:20.921' AS DATETIME2(3)))),
    (61, 24, 38, N'submitted', 1218.00, N'EUR', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-17T17:16:20.921' AS DATETIME2(3)))),
    (62, 23, 38, N'submitted', 1160.00, N'EUR', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-17T18:16:20.921' AS DATETIME2(3)))),
    (63, 24, 41, N'submitted', 2656.50, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-18T15:16:20.921' AS DATETIME2(3)))),
    (64, 23, 41, N'submitted', 2530.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-18T16:16:20.921' AS DATETIME2(3)))),
    (65, 24, 42, N'submitted', 2528.40, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-18T15:16:20.921' AS DATETIME2(3)))),
    (66, 23, 42, N'submitted', 2408.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-18T16:16:20.921' AS DATETIME2(3)))),
    (67, 24, 43, N'submitted', 1457.40, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-14T15:16:20.921' AS DATETIME2(3)))),
    (68, 23, 43, N'submitted', 1388.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-14T16:16:20.921' AS DATETIME2(3)))),
    (69, 21, 44, N'submitted', 2194.50, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-03T15:16:20.921' AS DATETIME2(3)))),
    (70, 24, 44, N'submitted', 2090.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-03T16:16:20.921' AS DATETIME2(3)))),
    (71, 24, 46, N'rejected', 3460.80, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-16T15:16:20.921' AS DATETIME2(3)))),
    (72, 23, 46, N'accepted', 3296.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-16T16:16:20.921' AS DATETIME2(3)))),
    (73, 24, 47, N'rejected', 2137.80, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-15T15:16:20.921' AS DATETIME2(3)))),
    (74, 23, 47, N'accepted', 2036.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-15T16:16:20.921' AS DATETIME2(3)))),
    (75, 21, 48, N'rejected', 1665.30, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-15T15:16:20.921' AS DATETIME2(3)))),
    (76, 24, 48, N'accepted', 1586.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-15T16:16:20.921' AS DATETIME2(3)))),
    (77, 24, 49, N'rejected', 2112.60, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-11T15:16:20.921' AS DATETIME2(3)))),
    (78, 23, 49, N'accepted', 2012.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-11T16:16:20.921' AS DATETIME2(3)))),
    (79, 23, 50, N'rejected', 3672.90, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-11-28T15:16:20.921' AS DATETIME2(3)))),
    (80, 22, 50, N'accepted', 3498.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-11-28T16:16:20.921' AS DATETIME2(3)))),
    (81, 24, 51, N'rejected', 2131.50, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-11-10T15:16:20.921' AS DATETIME2(3)))),
    (82, 23, 51, N'accepted', 2030.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-11-10T16:16:20.921' AS DATETIME2(3)))),
    (83, 21, 52, N'rejected', 2832.90, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-10-16T15:16:20.921' AS DATETIME2(3)))),
    (84, 24, 52, N'accepted', 2698.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-10-16T16:16:20.921' AS DATETIME2(3)))),
    (85, 22, 53, N'rejected', 2610.30, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-12T15:16:20.921' AS DATETIME2(3)))),
    (86, 21, 53, N'accepted', 2486.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-12T16:16:20.921' AS DATETIME2(3)))),
    (87, 23, 54, N'rejected', 2496.90, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-16T15:16:20.921' AS DATETIME2(3)))),
    (88, 22, 54, N'accepted', 2378.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-16T16:16:20.921' AS DATETIME2(3)))),
    (89, 24, 55, N'rejected', 1457.40, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-09-20T15:16:20.921' AS DATETIME2(3)))),
    (90, 23, 55, N'accepted', 1388.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-09-20T16:16:20.921' AS DATETIME2(3)))),
    (91, 21, 56, N'submitted', 2194.50, N'USD', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-17T15:16:20.921' AS DATETIME2(3)))),
    (92, 24, 56, N'submitted', 2090.00, N'USD', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-17T16:16:20.921' AS DATETIME2(3)))),
    (93, 21, 59, N'submitted', 128625.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-18T13:16:20.921' AS DATETIME2(3)))),
    (94, 24, 59, N'submitted', 122500.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-18T14:16:20.921' AS DATETIME2(3)))),
    (95, 21, 60, N'submitted', 79590.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-18T13:16:20.921' AS DATETIME2(3)))),
    (96, 24, 60, N'submitted', 75800.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-18T14:16:20.921' AS DATETIME2(3)))),
    (97, 21, 61, N'submitted', 88725.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-14T13:16:20.921' AS DATETIME2(3)))),
    (98, 24, 61, N'submitted', 84500.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-14T14:16:20.921' AS DATETIME2(3)))),
    (99, 22, 62, N'submitted', 148470.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-03T13:16:20.921' AS DATETIME2(3)))),
    (100, 21, 62, N'submitted', 141400.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-03T14:16:20.921' AS DATETIME2(3)))),
    (101, 21, 64, N'rejected', 35490.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-16T13:16:20.921' AS DATETIME2(3)))),
    (102, 24, 64, N'accepted', 33800.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-16T14:16:20.921' AS DATETIME2(3)))),
    (103, 21, 65, N'rejected', 107835.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-15T13:16:20.921' AS DATETIME2(3)))),
    (104, 24, 65, N'accepted', 102700.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-15T14:16:20.921' AS DATETIME2(3)))),
    (105, 22, 66, N'rejected', 109200.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-15T13:16:20.921' AS DATETIME2(3)))),
    (106, 21, 66, N'accepted', 104000.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-15T14:16:20.921' AS DATETIME2(3)))),
    (107, 21, 67, N'rejected', 166215.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-11T13:16:20.921' AS DATETIME2(3)))),
    (108, 24, 67, N'accepted', 158300.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-11T14:16:20.921' AS DATETIME2(3)))),
    (109, 24, 68, N'rejected', 107310.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-11-28T13:16:20.921' AS DATETIME2(3)))),
    (110, 23, 68, N'accepted', 102200.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-11-28T14:16:20.921' AS DATETIME2(3)))),
    (111, 21, 69, N'rejected', 44940.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-11-06T13:16:20.921' AS DATETIME2(3)))),
    (112, 24, 69, N'accepted', 42800.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-11-06T14:16:20.921' AS DATETIME2(3)))),
    (113, 22, 70, N'rejected', 109830.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-10-12T13:16:20.921' AS DATETIME2(3)))),
    (114, 21, 70, N'accepted', 104600.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-10-12T14:16:20.921' AS DATETIME2(3)))),
    (115, 23, 71, N'rejected', 125685.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-12T13:16:20.921' AS DATETIME2(3)))),
    (116, 22, 71, N'accepted', 119700.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-12T14:16:20.921' AS DATETIME2(3)))),
    (117, 24, 72, N'rejected', 78960.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-16T13:16:20.921' AS DATETIME2(3)))),
    (118, 23, 72, N'accepted', 75200.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-16T14:16:20.921' AS DATETIME2(3)))),
    (119, 21, 73, N'rejected', 88725.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-09-16T13:16:20.921' AS DATETIME2(3)))),
    (120, 24, 73, N'accepted', 84500.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-09-16T14:16:20.921' AS DATETIME2(3)))),
    (121, 22, 74, N'submitted', 148470.00, N'EGP', N'Available', N'16', DATEADD(day, @d, CAST('2026-12-17T13:16:20.921' AS DATETIME2(3)))),
    (122, 21, 74, N'submitted', 141400.00, N'EGP', N'Available', N'14', DATEADD(day, @d, CAST('2026-12-17T14:16:20.921' AS DATETIME2(3))));
SET IDENTITY_INSERT dbo.supplier_quotes OFF;

-- quotations (56)
SET IDENTITY_INSERT dbo.quotations ON;
INSERT INTO dbo.quotations (quotation_id, request_id, supplier_quote_id, quote_date, selling_price, currency, valid_until, approval_status, decided_by, decision_date) VALUES
    (2, 6, 6, DATEADD(day, @d, CAST('2026-12-19T08:16:20.921' AS DATETIME2(3))), 142800.00, N'EGP', DATEADD(day, @d + 7, CAST('2026-12-26T08:16:20.921' AS DATETIME2(3))), N'pending', NULL, NULL),
    (3, 7, 8, DATEADD(day, @d, CAST('2026-12-15T08:16:20.921' AS DATETIME2(3))), 54600.00, N'EGP', DATEADD(day, @d, CAST('2026-12-22T08:16:20.921' AS DATETIME2(3))), N'rejected', 17, DATEADD(day, @d, CAST('2026-12-15T20:16:20.921' AS DATETIME2(3)))),
    (4, 8, 10, DATEADD(day, @d, CAST('2026-12-04T08:16:20.921' AS DATETIME2(3))), 146520.00, N'EGP', DATEADD(day, @d, CAST('2026-12-11T08:16:20.921' AS DATETIME2(3))), N'expired', NULL, NULL),
    (5, 10, 12, DATEADD(day, @d, CAST('2026-12-17T08:16:20.921' AS DATETIME2(3))), 168720.00, N'EGP', DATEADD(day, @d, CAST('2026-12-24T08:16:20.921' AS DATETIME2(3))), N'approved', 17, DATEADD(day, @d, CAST('2026-12-17T20:16:20.921' AS DATETIME2(3)))),
    (6, 11, 14, DATEADD(day, @d, CAST('2026-12-16T08:16:20.921' AS DATETIME2(3))), 120000.00, N'EGP', DATEADD(day, @d, CAST('2026-12-23T08:16:20.921' AS DATETIME2(3))), N'approved', 17, DATEADD(day, @d, CAST('2026-12-16T20:16:20.921' AS DATETIME2(3)))),
    (7, 12, 16, DATEADD(day, @d, CAST('2026-12-16T08:16:20.921' AS DATETIME2(3))), 107880.00, N'EGP', DATEADD(day, @d, CAST('2026-12-23T08:16:20.921' AS DATETIME2(3))), N'approved', 17, DATEADD(day, @d, CAST('2026-12-16T20:16:20.921' AS DATETIME2(3)))),
    (8, 13, 18, DATEADD(day, @d, CAST('2026-12-12T08:16:20.921' AS DATETIME2(3))), 141000.00, N'EGP', DATEADD(day, @d, CAST('2026-12-19T08:16:20.921' AS DATETIME2(3))), N'approved', 17, DATEADD(day, @d, CAST('2026-12-12T20:16:20.921' AS DATETIME2(3)))),
    (9, 14, 20, DATEADD(day, @d, CAST('2026-11-29T08:16:20.921' AS DATETIME2(3))), 200280.00, N'EGP', DATEADD(day, @d, CAST('2026-12-06T08:16:20.921' AS DATETIME2(3))), N'approved', 17, DATEADD(day, @d, CAST('2026-11-29T20:16:20.921' AS DATETIME2(3)))),
    (10, 15, 22, DATEADD(day, @d, CAST('2026-11-19T08:16:20.921' AS DATETIME2(3))), 31200.00, N'EGP', DATEADD(day, @d, CAST('2026-11-26T08:16:20.921' AS DATETIME2(3))), N'approved', 17, DATEADD(day, @d, CAST('2026-11-19T20:16:20.921' AS DATETIME2(3)))),
    (11, 16, 24, DATEADD(day, @d, CAST('2026-10-25T08:16:20.921' AS DATETIME2(3))), 83160.00, N'EGP', DATEADD(day, @d, CAST('2026-11-01T08:16:20.921' AS DATETIME2(3))), N'approved', 17, DATEADD(day, @d, CAST('2026-10-25T20:16:20.921' AS DATETIME2(3)))),
    (12, 17, 26, DATEADD(day, @d, CAST('2026-12-13T08:16:20.921' AS DATETIME2(3))), 120120.00, N'EGP', DATEADD(day, @d, CAST('2026-12-20T08:16:20.921' AS DATETIME2(3))), N'approved', 17, DATEADD(day, @d, CAST('2026-12-13T20:16:20.921' AS DATETIME2(3)))),
    (13, 18, 28, DATEADD(day, @d, CAST('2026-12-17T08:16:20.921' AS DATETIME2(3))), 148200.00, N'EGP', DATEADD(day, @d, CAST('2026-12-24T08:16:20.921' AS DATETIME2(3))), N'approved', 17, DATEADD(day, @d, CAST('2026-12-17T20:16:20.921' AS DATETIME2(3)))),
    (14, 19, 30, DATEADD(day, @d, CAST('2026-09-29T08:16:20.921' AS DATETIME2(3))), 54600.00, N'EGP', DATEADD(day, @d, CAST('2026-10-06T08:16:20.921' AS DATETIME2(3))), N'approved', 17, DATEADD(day, @d, CAST('2026-09-29T20:16:20.921' AS DATETIME2(3)))),
    (15, 20, 32, DATEADD(day, @d, CAST('2026-12-18T08:16:20.921' AS DATETIME2(3))), 146520.00, N'EGP', DATEADD(day, @d + 7, CAST('2026-12-25T08:16:20.921' AS DATETIME2(3))), N'pending', NULL, NULL),
    (16, 24, 36, DATEADD(day, @d, CAST('2026-12-19T06:16:20.921' AS DATETIME2(3))), 3744.00, N'EUR', DATEADD(day, @d + 7, CAST('2026-12-26T06:16:20.921' AS DATETIME2(3))), N'pending', NULL, NULL),
    (17, 25, 38, DATEADD(day, @d, CAST('2026-12-15T06:16:20.921' AS DATETIME2(3))), 768.00, N'EUR', DATEADD(day, @d, CAST('2026-12-22T06:16:20.921' AS DATETIME2(3))), N'rejected', 18, DATEADD(day, @d, CAST('2026-12-15T18:16:20.921' AS DATETIME2(3)))),
    (18, 26, 40, DATEADD(day, @d, CAST('2026-12-04T06:16:20.921' AS DATETIME2(3))), 1392.00, N'EUR', DATEADD(day, @d, CAST('2026-12-11T06:16:20.921' AS DATETIME2(3))), N'expired', NULL, NULL),
    (19, 28, 42, DATEADD(day, @d, CAST('2026-12-17T06:16:20.921' AS DATETIME2(3))), 3072.00, N'EUR', DATEADD(day, @d, CAST('2026-12-24T06:16:20.921' AS DATETIME2(3))), N'approved', 18, DATEADD(day, @d, CAST('2026-12-17T18:16:20.921' AS DATETIME2(3)))),
    (20, 29, 44, DATEADD(day, @d, CAST('2026-12-16T06:16:20.921' AS DATETIME2(3))), 2204.40, N'EUR', DATEADD(day, @d, CAST('2026-12-23T06:16:20.921' AS DATETIME2(3))), N'approved', 18, DATEADD(day, @d, CAST('2026-12-16T18:16:20.921' AS DATETIME2(3)))),
    (21, 30, 46, DATEADD(day, @d, CAST('2026-12-16T06:16:20.921' AS DATETIME2(3))), 2188.80, N'EUR', DATEADD(day, @d, CAST('2026-12-23T06:16:20.921' AS DATETIME2(3))), N'approved', 18, DATEADD(day, @d, CAST('2026-12-16T18:16:20.921' AS DATETIME2(3)))),
    (22, 31, 48, DATEADD(day, @d, CAST('2026-12-12T06:16:20.921' AS DATETIME2(3))), 1668.00, N'EUR', DATEADD(day, @d, CAST('2026-12-19T06:16:20.921' AS DATETIME2(3))), N'approved', 18, DATEADD(day, @d, CAST('2026-12-12T18:16:20.921' AS DATETIME2(3)))),
    (23, 32, 50, DATEADD(day, @d, CAST('2026-11-29T06:16:20.921' AS DATETIME2(3))), 2008.80, N'EUR', DATEADD(day, @d, CAST('2026-12-06T06:16:20.921' AS DATETIME2(3))), N'approved', 18, DATEADD(day, @d, CAST('2026-11-29T18:16:20.921' AS DATETIME2(3)))),
    (24, 33, 52, DATEADD(day, @d, CAST('2026-11-15T06:16:20.921' AS DATETIME2(3))), 1080.00, N'EUR', DATEADD(day, @d, CAST('2026-11-22T06:16:20.921' AS DATETIME2(3))), N'approved', 18, DATEADD(day, @d, CAST('2026-11-15T18:16:20.921' AS DATETIME2(3)))),
    (25, 34, 54, DATEADD(day, @d, CAST('2026-10-21T06:16:20.921' AS DATETIME2(3))), 2196.00, N'EUR', DATEADD(day, @d, CAST('2026-10-28T06:16:20.921' AS DATETIME2(3))), N'approved', 18, DATEADD(day, @d, CAST('2026-10-21T18:16:20.921' AS DATETIME2(3)))),
    (26, 35, 56, DATEADD(day, @d, CAST('2026-12-13T06:16:20.921' AS DATETIME2(3))), 2812.80, N'EUR', DATEADD(day, @d, CAST('2026-12-20T06:16:20.921' AS DATETIME2(3))), N'approved', 18, DATEADD(day, @d, CAST('2026-12-13T18:16:20.921' AS DATETIME2(3)))),
    (27, 36, 58, DATEADD(day, @d, CAST('2026-12-17T06:16:20.921' AS DATETIME2(3))), 3700.80, N'EUR', DATEADD(day, @d, CAST('2026-12-24T06:16:20.921' AS DATETIME2(3))), N'approved', 18, DATEADD(day, @d, CAST('2026-12-17T18:16:20.921' AS DATETIME2(3)))),
    (28, 37, 60, DATEADD(day, @d, CAST('2026-09-25T06:16:20.921' AS DATETIME2(3))), 768.00, N'EUR', DATEADD(day, @d, CAST('2026-10-02T06:16:20.921' AS DATETIME2(3))), N'approved', 18, DATEADD(day, @d, CAST('2026-09-25T18:16:20.921' AS DATETIME2(3)))),
    (29, 38, 62, DATEADD(day, @d, CAST('2026-12-18T06:16:20.921' AS DATETIME2(3))), 1392.00, N'EUR', DATEADD(day, @d + 7, CAST('2026-12-25T06:16:20.921' AS DATETIME2(3))), N'pending', NULL, NULL),
    (30, 42, 66, DATEADD(day, @d, CAST('2026-12-19T04:16:20.921' AS DATETIME2(3))), 2889.60, N'USD', DATEADD(day, @d + 7, CAST('2026-12-26T04:16:20.921' AS DATETIME2(3))), N'pending', NULL, NULL),
    (31, 43, 68, DATEADD(day, @d, CAST('2026-12-15T04:16:20.921' AS DATETIME2(3))), 1665.60, N'USD', DATEADD(day, @d, CAST('2026-12-22T04:16:20.921' AS DATETIME2(3))), N'rejected', 19, DATEADD(day, @d, CAST('2026-12-15T16:16:20.921' AS DATETIME2(3)))),
    (32, 44, 70, DATEADD(day, @d, CAST('2026-12-04T04:16:20.921' AS DATETIME2(3))), 2508.00, N'USD', DATEADD(day, @d, CAST('2026-12-11T04:16:20.921' AS DATETIME2(3))), N'expired', NULL, NULL),
    (33, 46, 72, DATEADD(day, @d, CAST('2026-12-17T04:16:20.921' AS DATETIME2(3))), 3955.20, N'USD', DATEADD(day, @d, CAST('2026-12-24T04:16:20.921' AS DATETIME2(3))), N'approved', 19, DATEADD(day, @d, CAST('2026-12-17T16:16:20.921' AS DATETIME2(3)))),
    (34, 47, 74, DATEADD(day, @d, CAST('2026-12-16T04:16:20.921' AS DATETIME2(3))), 2443.20, N'USD', DATEADD(day, @d, CAST('2026-12-23T04:16:20.921' AS DATETIME2(3))), N'approved', 19, DATEADD(day, @d, CAST('2026-12-16T16:16:20.921' AS DATETIME2(3)))),
    (35, 48, 76, DATEADD(day, @d, CAST('2026-12-16T04:16:20.921' AS DATETIME2(3))), 1903.20, N'USD', DATEADD(day, @d, CAST('2026-12-23T04:16:20.921' AS DATETIME2(3))), N'approved', 19, DATEADD(day, @d, CAST('2026-12-16T16:16:20.921' AS DATETIME2(3)))),
    (36, 49, 78, DATEADD(day, @d, CAST('2026-12-12T04:16:20.921' AS DATETIME2(3))), 2414.40, N'USD', DATEADD(day, @d, CAST('2026-12-19T04:16:20.921' AS DATETIME2(3))), N'approved', 19, DATEADD(day, @d, CAST('2026-12-12T16:16:20.921' AS DATETIME2(3)))),
    (37, 50, 80, DATEADD(day, @d, CAST('2026-11-29T04:16:20.921' AS DATETIME2(3))), 4197.60, N'USD', DATEADD(day, @d, CAST('2026-12-06T04:16:20.921' AS DATETIME2(3))), N'approved', 19, DATEADD(day, @d, CAST('2026-11-29T16:16:20.921' AS DATETIME2(3)))),
    (38, 51, 82, DATEADD(day, @d, CAST('2026-11-11T04:16:20.921' AS DATETIME2(3))), 2436.00, N'USD', DATEADD(day, @d, CAST('2026-11-18T04:16:20.921' AS DATETIME2(3))), N'approved', 19, DATEADD(day, @d, CAST('2026-11-11T16:16:20.921' AS DATETIME2(3)))),
    (39, 52, 84, DATEADD(day, @d, CAST('2026-10-17T04:16:20.921' AS DATETIME2(3))), 3237.60, N'USD', DATEADD(day, @d, CAST('2026-10-24T04:16:20.921' AS DATETIME2(3))), N'approved', 19, DATEADD(day, @d, CAST('2026-10-17T16:16:20.921' AS DATETIME2(3)))),
    (40, 53, 86, DATEADD(day, @d, CAST('2026-12-13T04:16:20.921' AS DATETIME2(3))), 2983.20, N'USD', DATEADD(day, @d, CAST('2026-12-20T04:16:20.921' AS DATETIME2(3))), N'approved', 19, DATEADD(day, @d, CAST('2026-12-13T16:16:20.921' AS DATETIME2(3)))),
    (41, 54, 88, DATEADD(day, @d, CAST('2026-12-17T04:16:20.921' AS DATETIME2(3))), 2853.60, N'USD', DATEADD(day, @d, CAST('2026-12-24T04:16:20.921' AS DATETIME2(3))), N'approved', 19, DATEADD(day, @d, CAST('2026-12-17T16:16:20.921' AS DATETIME2(3)))),
    (42, 55, 90, DATEADD(day, @d, CAST('2026-09-21T04:16:20.921' AS DATETIME2(3))), 1665.60, N'USD', DATEADD(day, @d, CAST('2026-09-28T04:16:20.921' AS DATETIME2(3))), N'approved', 19, DATEADD(day, @d, CAST('2026-09-21T16:16:20.921' AS DATETIME2(3)))),
    (43, 56, 92, DATEADD(day, @d, CAST('2026-12-18T04:16:20.921' AS DATETIME2(3))), 2508.00, N'USD', DATEADD(day, @d + 7, CAST('2026-12-25T04:16:20.921' AS DATETIME2(3))), N'pending', NULL, NULL),
    (44, 60, 96, DATEADD(day, @d, CAST('2026-12-19T02:16:20.921' AS DATETIME2(3))), 90960.00, N'EGP', DATEADD(day, @d + 7, CAST('2026-12-26T02:16:20.921' AS DATETIME2(3))), N'pending', NULL, NULL),
    (45, 61, 98, DATEADD(day, @d, CAST('2026-12-15T02:16:20.921' AS DATETIME2(3))), 101400.00, N'EGP', DATEADD(day, @d, CAST('2026-12-22T02:16:20.921' AS DATETIME2(3))), N'rejected', 20, DATEADD(day, @d, CAST('2026-12-15T14:16:20.921' AS DATETIME2(3)))),
    (46, 62, 100, DATEADD(day, @d, CAST('2026-12-04T02:16:20.921' AS DATETIME2(3))), 169680.00, N'EGP', DATEADD(day, @d, CAST('2026-12-11T02:16:20.921' AS DATETIME2(3))), N'expired', NULL, NULL),
    (47, 64, 102, DATEADD(day, @d, CAST('2026-12-17T02:16:20.921' AS DATETIME2(3))), 40560.00, N'EGP', DATEADD(day, @d, CAST('2026-12-24T02:16:20.921' AS DATETIME2(3))), N'approved', 20, DATEADD(day, @d, CAST('2026-12-17T14:16:20.921' AS DATETIME2(3)))),
    (48, 65, 104, DATEADD(day, @d, CAST('2026-12-16T02:16:20.921' AS DATETIME2(3))), 123240.00, N'EGP', DATEADD(day, @d, CAST('2026-12-23T02:16:20.921' AS DATETIME2(3))), N'approved', 20, DATEADD(day, @d, CAST('2026-12-16T14:16:20.921' AS DATETIME2(3)))),
    (49, 66, 106, DATEADD(day, @d, CAST('2026-12-16T02:16:20.921' AS DATETIME2(3))), 124800.00, N'EGP', DATEADD(day, @d, CAST('2026-12-23T02:16:20.921' AS DATETIME2(3))), N'approved', 20, DATEADD(day, @d, CAST('2026-12-16T14:16:20.921' AS DATETIME2(3)))),
    (50, 67, 108, DATEADD(day, @d, CAST('2026-12-12T02:16:20.921' AS DATETIME2(3))), 189960.00, N'EGP', DATEADD(day, @d, CAST('2026-12-19T02:16:20.921' AS DATETIME2(3))), N'approved', 20, DATEADD(day, @d, CAST('2026-12-12T14:16:20.921' AS DATETIME2(3)))),
    (51, 68, 110, DATEADD(day, @d, CAST('2026-11-29T02:16:20.921' AS DATETIME2(3))), 122640.00, N'EGP', DATEADD(day, @d, CAST('2026-12-06T02:16:20.921' AS DATETIME2(3))), N'approved', 20, DATEADD(day, @d, CAST('2026-11-29T14:16:20.921' AS DATETIME2(3)))),
    (52, 69, 112, DATEADD(day, @d, CAST('2026-11-07T02:16:20.921' AS DATETIME2(3))), 51360.00, N'EGP', DATEADD(day, @d, CAST('2026-11-14T02:16:20.921' AS DATETIME2(3))), N'approved', 20, DATEADD(day, @d, CAST('2026-11-07T14:16:20.921' AS DATETIME2(3)))),
    (53, 70, 114, DATEADD(day, @d, CAST('2026-10-13T02:16:20.921' AS DATETIME2(3))), 125520.00, N'EGP', DATEADD(day, @d, CAST('2026-10-20T02:16:20.921' AS DATETIME2(3))), N'approved', 20, DATEADD(day, @d, CAST('2026-10-13T14:16:20.921' AS DATETIME2(3)))),
    (54, 71, 116, DATEADD(day, @d, CAST('2026-12-13T02:16:20.921' AS DATETIME2(3))), 143640.00, N'EGP', DATEADD(day, @d, CAST('2026-12-20T02:16:20.921' AS DATETIME2(3))), N'approved', 20, DATEADD(day, @d, CAST('2026-12-13T14:16:20.921' AS DATETIME2(3)))),
    (55, 72, 118, DATEADD(day, @d, CAST('2026-12-17T02:16:20.921' AS DATETIME2(3))), 90240.00, N'EGP', DATEADD(day, @d, CAST('2026-12-24T02:16:20.921' AS DATETIME2(3))), N'approved', 20, DATEADD(day, @d, CAST('2026-12-17T14:16:20.921' AS DATETIME2(3)))),
    (56, 73, 120, DATEADD(day, @d, CAST('2026-09-17T02:16:20.921' AS DATETIME2(3))), 101400.00, N'EGP', DATEADD(day, @d, CAST('2026-09-24T02:16:20.921' AS DATETIME2(3))), N'approved', 20, DATEADD(day, @d, CAST('2026-09-17T14:16:20.921' AS DATETIME2(3)))),
    (57, 74, 122, DATEADD(day, @d, CAST('2026-12-18T02:16:20.921' AS DATETIME2(3))), 169680.00, N'EGP', DATEADD(day, @d + 7, CAST('2026-12-25T02:16:20.921' AS DATETIME2(3))), N'pending', NULL, NULL);
SET IDENTITY_INSERT dbo.quotations OFF;

-- sales_orders (40)
SET IDENTITY_INSERT dbo.sales_orders ON;
INSERT INTO dbo.sales_orders (request_id, order_id, buyer_id, order_date, status, currency, total_value, quotation_id) VALUES
    (10, 2, 17, DATEADD(day, @d, CAST('2026-12-17T20:16:20.921' AS DATETIME2(3))), N'processing', N'EGP', 168720.00, 5),
    (11, 3, 17, DATEADD(day, @d, CAST('2026-12-16T20:16:20.921' AS DATETIME2(3))), N'processing', N'EGP', 120000.00, 6),
    (12, 4, 17, DATEADD(day, @d, CAST('2026-12-16T20:16:20.921' AS DATETIME2(3))), N'confirmed', N'EGP', 107880.00, 7),
    (13, 5, 17, DATEADD(day, @d, CAST('2026-12-12T20:16:20.921' AS DATETIME2(3))), N'processing', N'EGP', 141000.00, 8),
    (14, 6, 17, DATEADD(day, @d, CAST('2026-11-29T20:16:20.921' AS DATETIME2(3))), N'processing', N'EGP', 200280.00, 9),
    (15, 7, 17, DATEADD(day, @d, CAST('2026-11-19T20:16:20.921' AS DATETIME2(3))), N'shipped', N'EGP', 31200.00, 10),
    (16, 8, 17, DATEADD(day, @d, CAST('2026-10-25T20:16:20.921' AS DATETIME2(3))), N'completed', N'EGP', 83160.00, 11),
    (17, 9, 17, DATEADD(day, @d, CAST('2026-12-13T20:16:20.921' AS DATETIME2(3))), N'cancelled', N'EGP', 120120.00, 12),
    (18, 10, 17, DATEADD(day, @d, CAST('2026-12-17T20:16:20.921' AS DATETIME2(3))), N'pending', N'EGP', 148200.00, 13),
    (19, 11, 17, DATEADD(day, @d, CAST('2026-09-29T20:16:20.921' AS DATETIME2(3))), N'completed', N'EGP', 54600.00, 14),
    (28, 12, 18, DATEADD(day, @d, CAST('2026-12-17T18:16:20.921' AS DATETIME2(3))), N'processing', N'EUR', 3072.00, 19),
    (29, 13, 18, DATEADD(day, @d, CAST('2026-12-16T18:16:20.921' AS DATETIME2(3))), N'processing', N'EUR', 2204.40, 20),
    (30, 14, 18, DATEADD(day, @d, CAST('2026-12-16T18:16:20.921' AS DATETIME2(3))), N'confirmed', N'EUR', 2188.80, 21),
    (31, 15, 18, DATEADD(day, @d, CAST('2026-12-12T18:16:20.921' AS DATETIME2(3))), N'processing', N'EUR', 1668.00, 22),
    (32, 16, 18, DATEADD(day, @d, CAST('2026-11-29T18:16:20.921' AS DATETIME2(3))), N'processing', N'EUR', 2008.80, 23),
    (33, 17, 18, DATEADD(day, @d, CAST('2026-11-15T18:16:20.921' AS DATETIME2(3))), N'shipped', N'EUR', 1080.00, 24),
    (34, 18, 18, DATEADD(day, @d, CAST('2026-10-21T18:16:20.921' AS DATETIME2(3))), N'completed', N'EUR', 2196.00, 25),
    (35, 19, 18, DATEADD(day, @d, CAST('2026-12-13T18:16:20.921' AS DATETIME2(3))), N'cancelled', N'EUR', 2812.80, 26),
    (36, 20, 18, DATEADD(day, @d, CAST('2026-12-17T18:16:20.921' AS DATETIME2(3))), N'pending', N'EUR', 3700.80, 27),
    (37, 21, 18, DATEADD(day, @d, CAST('2026-09-25T18:16:20.921' AS DATETIME2(3))), N'completed', N'EUR', 768.00, 28),
    (46, 22, 19, DATEADD(day, @d, CAST('2026-12-17T16:16:20.921' AS DATETIME2(3))), N'processing', N'USD', 3955.20, 33),
    (47, 23, 19, DATEADD(day, @d, CAST('2026-12-16T16:16:20.921' AS DATETIME2(3))), N'processing', N'USD', 2443.20, 34),
    (48, 24, 19, DATEADD(day, @d, CAST('2026-12-16T16:16:20.921' AS DATETIME2(3))), N'confirmed', N'USD', 1903.20, 35),
    (49, 25, 19, DATEADD(day, @d, CAST('2026-12-12T16:16:20.921' AS DATETIME2(3))), N'processing', N'USD', 2414.40, 36),
    (50, 26, 19, DATEADD(day, @d, CAST('2026-11-29T16:16:20.921' AS DATETIME2(3))), N'processing', N'USD', 4197.60, 37),
    (51, 27, 19, DATEADD(day, @d, CAST('2026-11-11T16:16:20.921' AS DATETIME2(3))), N'shipped', N'USD', 2436.00, 38),
    (52, 28, 19, DATEADD(day, @d, CAST('2026-10-17T16:16:20.921' AS DATETIME2(3))), N'completed', N'USD', 3237.60, 39),
    (53, 29, 19, DATEADD(day, @d, CAST('2026-12-13T16:16:20.921' AS DATETIME2(3))), N'cancelled', N'USD', 2983.20, 40),
    (54, 30, 19, DATEADD(day, @d, CAST('2026-12-17T16:16:20.921' AS DATETIME2(3))), N'pending', N'USD', 2853.60, 41),
    (55, 31, 19, DATEADD(day, @d, CAST('2026-09-21T16:16:20.921' AS DATETIME2(3))), N'completed', N'USD', 1665.60, 42),
    (64, 32, 20, DATEADD(day, @d, CAST('2026-12-17T14:16:20.921' AS DATETIME2(3))), N'processing', N'EGP', 40560.00, 47),
    (65, 33, 20, DATEADD(day, @d, CAST('2026-12-16T14:16:20.921' AS DATETIME2(3))), N'processing', N'EGP', 123240.00, 48),
    (66, 34, 20, DATEADD(day, @d, CAST('2026-12-16T14:16:20.921' AS DATETIME2(3))), N'confirmed', N'EGP', 124800.00, 49),
    (67, 35, 20, DATEADD(day, @d, CAST('2026-12-12T14:16:20.921' AS DATETIME2(3))), N'processing', N'EGP', 189960.00, 50),
    (68, 36, 20, DATEADD(day, @d, CAST('2026-11-29T14:16:20.921' AS DATETIME2(3))), N'processing', N'EGP', 122640.00, 51),
    (69, 37, 20, DATEADD(day, @d, CAST('2026-11-07T14:16:20.921' AS DATETIME2(3))), N'shipped', N'EGP', 51360.00, 52),
    (70, 38, 20, DATEADD(day, @d, CAST('2026-10-13T14:16:20.921' AS DATETIME2(3))), N'completed', N'EGP', 125520.00, 53),
    (71, 39, 20, DATEADD(day, @d, CAST('2026-12-13T14:16:20.921' AS DATETIME2(3))), N'cancelled', N'EGP', 143640.00, 54),
    (72, 40, 20, DATEADD(day, @d, CAST('2026-12-17T14:16:20.921' AS DATETIME2(3))), N'pending', N'EGP', 90240.00, 55),
    (73, 41, 20, DATEADD(day, @d, CAST('2026-09-17T14:16:20.921' AS DATETIME2(3))), N'completed', N'EGP', 101400.00, 56);
SET IDENTITY_INSERT dbo.sales_orders OFF;

-- purchase_orders (32)
SET IDENTITY_INSERT dbo.purchase_orders ON;
INSERT INTO dbo.purchase_orders (po_id, order_id, supplier_id, po_date, currency, total_cost, production_status) VALUES
    (2, 3, 21, DATEADD(day, @d, CAST('2026-12-17T00:16:20.921' AS DATETIME2(3))), N'EGP', 100000.00, N'pending'),
    (3, 4, 22, DATEADD(day, @d, CAST('2026-12-17T00:16:20.921' AS DATETIME2(3))), N'EGP', 89900.00, N'pending'),
    (4, 5, 21, DATEADD(day, @d, CAST('2026-12-13T00:16:20.921' AS DATETIME2(3))), N'EGP', 117500.00, N'in_production'),
    (5, 6, 24, DATEADD(day, @d, CAST('2026-11-30T00:16:20.921' AS DATETIME2(3))), N'EGP', 166900.00, N'ready'),
    (6, 7, 21, DATEADD(day, @d, CAST('2026-11-20T00:16:20.921' AS DATETIME2(3))), N'EGP', 26000.00, N'completed'),
    (7, 8, 22, DATEADD(day, @d, CAST('2026-10-26T00:16:20.921' AS DATETIME2(3))), N'EGP', 69300.00, N'completed'),
    (8, 9, 23, DATEADD(day, @d, CAST('2026-12-14T00:16:20.921' AS DATETIME2(3))), N'EGP', 100100.00, N'cancelled'),
    (9, 11, 21, DATEADD(day, @d, CAST('2026-09-30T00:16:20.921' AS DATETIME2(3))), N'EGP', 45500.00, N'completed'),
    (10, 13, 22, DATEADD(day, @d, CAST('2026-12-16T22:16:20.921' AS DATETIME2(3))), N'EUR', 1837.00, N'pending'),
    (11, 14, 23, DATEADD(day, @d, CAST('2026-12-16T22:16:20.921' AS DATETIME2(3))), N'EUR', 1824.00, N'pending'),
    (12, 15, 22, DATEADD(day, @d, CAST('2026-12-12T22:16:20.921' AS DATETIME2(3))), N'EUR', 1390.00, N'in_production'),
    (13, 16, 21, DATEADD(day, @d, CAST('2026-11-29T22:16:20.921' AS DATETIME2(3))), N'EUR', 1674.00, N'ready'),
    (14, 17, 22, DATEADD(day, @d, CAST('2026-11-15T22:16:20.921' AS DATETIME2(3))), N'EUR', 900.00, N'completed'),
    (15, 18, 23, DATEADD(day, @d, CAST('2026-10-21T22:16:20.921' AS DATETIME2(3))), N'EUR', 1830.00, N'completed'),
    (16, 19, 24, DATEADD(day, @d, CAST('2026-12-13T22:16:20.921' AS DATETIME2(3))), N'EUR', 2344.00, N'cancelled'),
    (17, 21, 22, DATEADD(day, @d, CAST('2026-09-25T22:16:20.921' AS DATETIME2(3))), N'EUR', 640.00, N'completed'),
    (18, 23, 23, DATEADD(day, @d, CAST('2026-12-16T20:16:20.921' AS DATETIME2(3))), N'USD', 2036.00, N'pending'),
    (19, 24, 24, DATEADD(day, @d, CAST('2026-12-16T20:16:20.921' AS DATETIME2(3))), N'USD', 1586.00, N'pending'),
    (20, 25, 23, DATEADD(day, @d, CAST('2026-12-12T20:16:20.921' AS DATETIME2(3))), N'USD', 2012.00, N'in_production'),
    (21, 26, 22, DATEADD(day, @d, CAST('2026-11-29T20:16:20.921' AS DATETIME2(3))), N'USD', 3498.00, N'ready'),
    (22, 27, 23, DATEADD(day, @d, CAST('2026-11-11T20:16:20.921' AS DATETIME2(3))), N'USD', 2030.00, N'completed'),
    (23, 28, 24, DATEADD(day, @d, CAST('2026-10-17T20:16:20.921' AS DATETIME2(3))), N'USD', 2698.00, N'completed'),
    (24, 29, 21, DATEADD(day, @d, CAST('2026-12-13T20:16:20.921' AS DATETIME2(3))), N'USD', 2486.00, N'cancelled'),
    (25, 31, 23, DATEADD(day, @d, CAST('2026-09-21T20:16:20.921' AS DATETIME2(3))), N'USD', 1388.00, N'completed'),
    (26, 33, 24, DATEADD(day, @d, CAST('2026-12-16T18:16:20.921' AS DATETIME2(3))), N'EGP', 102700.00, N'pending'),
    (27, 34, 21, DATEADD(day, @d, CAST('2026-12-16T18:16:20.921' AS DATETIME2(3))), N'EGP', 104000.00, N'pending'),
    (28, 35, 24, DATEADD(day, @d, CAST('2026-12-12T18:16:20.921' AS DATETIME2(3))), N'EGP', 158300.00, N'in_production'),
    (29, 36, 23, DATEADD(day, @d, CAST('2026-11-29T18:16:20.921' AS DATETIME2(3))), N'EGP', 102200.00, N'ready'),
    (30, 37, 24, DATEADD(day, @d, CAST('2026-11-07T18:16:20.921' AS DATETIME2(3))), N'EGP', 42800.00, N'completed'),
    (31, 38, 21, DATEADD(day, @d, CAST('2026-10-13T18:16:20.921' AS DATETIME2(3))), N'EGP', 104600.00, N'completed'),
    (32, 39, 22, DATEADD(day, @d, CAST('2026-12-13T18:16:20.921' AS DATETIME2(3))), N'EGP', 119700.00, N'cancelled'),
    (33, 41, 24, DATEADD(day, @d, CAST('2026-09-17T18:16:20.921' AS DATETIME2(3))), N'EGP', 84500.00, N'completed');
SET IDENTITY_INSERT dbo.purchase_orders OFF;

-- order_items (80)
INSERT INTO dbo.order_items (order_id, line_no, product_id, quantity) VALUES
    (2, 1, 6, 11),
    (2, 2, 7, 2),
    (3, 1, 4, 4),
    (3, 2, 5, 5),
    (4, 1, 12, 5),
    (4, 2, 13, 4),
    (5, 1, 6, 8),
    (5, 2, 7, 5),
    (6, 1, 32, 11),
    (6, 2, 33, 6),
    (7, 1, 4, 2),
    (7, 2, 5, 1),
    (8, 1, 14, 5),
    (8, 2, 15, 2),
    (9, 1, 24, 8),
    (9, 2, 25, 3),
    (10, 1, 28, 11),
    (10, 2, 29, 4),
    (11, 1, 6, 2),
    (11, 2, 7, 5),
    (12, 1, 16, 12),
    (12, 2, 17, 4),
    (13, 1, 12, 4),
    (13, 2, 13, 5),
    (14, 1, 22, 6),
    (14, 2, 23, 6),
    (15, 1, 16, 9),
    (15, 2, 17, 1),
    (16, 1, 4, 12),
    (16, 2, 5, 2),
    (17, 1, 14, 3),
    (17, 2, 15, 3),
    (18, 1, 24, 6),
    (18, 2, 25, 4),
    (19, 1, 28, 9),
    (19, 2, 29, 5),
    (20, 1, 6, 12),
    (20, 2, 7, 6),
    (21, 1, 16, 3),
    (21, 2, 17, 1),
    (22, 1, 20, 13),
    (22, 2, 21, 6),
    (23, 1, 20, 4),
    (23, 2, 21, 5),
    (24, 1, 32, 7),
    (24, 2, 33, 2),
    (25, 1, 20, 10),
    (25, 2, 21, 3),
    (26, 1, 14, 13),
    (26, 2, 15, 4),
    (27, 1, 24, 4),
    (27, 2, 25, 5),
    (28, 1, 28, 7),
    (28, 2, 29, 6),
    (29, 1, 6, 10),
    (29, 2, 7, 1),
    (30, 1, 16, 13),
    (30, 2, 17, 2),
    (31, 1, 20, 4),
    (31, 2, 21, 3),
    (32, 1, 30, 2),
    (32, 2, 31, 2),
    (33, 1, 28, 4),
    (33, 2, 29, 5),
    (34, 1, 4, 8),
    (34, 2, 5, 4),
    (35, 1, 30, 11),
    (35, 2, 31, 5),
    (36, 1, 24, 2),
    (36, 2, 25, 6),
    (37, 1, 28, 5),
    (37, 2, 29, 1),
    (38, 1, 6, 8),
    (38, 2, 7, 2),
    (39, 1, 16, 11),
    (39, 2, 17, 3),
    (40, 1, 20, 2),
    (40, 2, 21, 4),
    (41, 1, 30, 5),
    (41, 2, 31, 5);

-- request_items (145)
INSERT INTO dbo.request_items (request_id, line_no, order_id, order_line_no, quantity, material, design, length, width, height, description) VALUES
    (2, 1, NULL, NULL, 1, N'Wood', N'Comfortable', 50.00, 70.00, 40.00, N'Chairs'),
    (3, 1, NULL, NULL, 2, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (3, 2, NULL, NULL, 1, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (4, 1, NULL, NULL, 5, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (4, 2, NULL, NULL, 2, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (5, 1, NULL, NULL, 8, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (5, 2, NULL, NULL, 3, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (6, 1, NULL, NULL, 11, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (6, 2, NULL, NULL, 4, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (7, 1, NULL, NULL, 2, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (7, 2, NULL, NULL, 5, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (8, 1, NULL, NULL, 5, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (8, 2, NULL, NULL, 6, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (9, 1, NULL, NULL, 8, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (9, 2, NULL, NULL, 1, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (10, 1, 2, 1, 11, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (10, 2, 2, 2, 2, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (11, 1, 3, 1, 4, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (11, 2, 3, 2, 5, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (12, 1, 4, 1, 5, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (12, 2, 4, 2, 4, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (13, 1, 5, 1, 8, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (13, 2, 5, 2, 5, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (14, 1, 6, 1, 11, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (14, 2, 6, 2, 6, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (15, 1, 7, 1, 2, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (15, 2, 7, 2, 1, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (16, 1, 8, 1, 5, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (16, 2, 8, 2, 2, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (17, 1, 9, 1, 8, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (17, 2, 9, 2, 3, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (18, 1, 10, 1, 11, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (18, 2, 10, 2, 4, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (19, 1, 11, 1, 2, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (19, 2, 11, 2, 5, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (20, 1, NULL, NULL, 5, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (20, 2, NULL, NULL, 6, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (21, 1, NULL, NULL, 3, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (21, 2, NULL, NULL, 3, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (22, 1, NULL, NULL, 6, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (22, 2, NULL, NULL, 4, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (23, 1, NULL, NULL, 9, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (23, 2, NULL, NULL, 5, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (24, 1, NULL, NULL, 12, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (24, 2, NULL, NULL, 6, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (25, 1, NULL, NULL, 3, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (25, 2, NULL, NULL, 1, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (26, 1, NULL, NULL, 6, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (26, 2, NULL, NULL, 2, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (27, 1, NULL, NULL, 9, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (27, 2, NULL, NULL, 3, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (28, 1, 12, 1, 12, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (28, 2, 12, 2, 4, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (29, 1, 13, 1, 4, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (29, 2, 13, 2, 5, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (30, 1, 14, 1, 6, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (30, 2, 14, 2, 6, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (31, 1, 15, 1, 9, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (31, 2, 15, 2, 1, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (32, 1, 16, 1, 12, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (32, 2, 16, 2, 2, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (33, 1, 17, 1, 3, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (33, 2, 17, 2, 3, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (34, 1, 18, 1, 6, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (34, 2, 18, 2, 4, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (35, 1, 19, 1, 9, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (35, 2, 19, 2, 5, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (36, 1, 20, 1, 12, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (36, 2, 20, 2, 6, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (37, 1, 21, 1, 3, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (37, 2, 21, 2, 1, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (38, 1, NULL, NULL, 6, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (38, 2, NULL, NULL, 2, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (39, 1, NULL, NULL, 4, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (39, 2, NULL, NULL, 5, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (40, 1, NULL, NULL, 7, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (40, 2, NULL, NULL, 6, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (41, 1, NULL, NULL, 10, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (41, 2, NULL, NULL, 1, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (42, 1, NULL, NULL, 13, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (42, 2, NULL, NULL, 2, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (43, 1, NULL, NULL, 4, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (43, 2, NULL, NULL, 3, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (44, 1, NULL, NULL, 7, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (44, 2, NULL, NULL, 4, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (45, 1, NULL, NULL, 10, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (45, 2, NULL, NULL, 5, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (46, 1, 22, 1, 13, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (46, 2, 22, 2, 6, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (47, 1, 23, 1, 4, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (47, 2, 23, 2, 5, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (48, 1, 24, 1, 7, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (48, 2, 24, 2, 2, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (49, 1, 25, 1, 10, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (49, 2, 25, 2, 3, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (50, 1, 26, 1, 13, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (50, 2, 26, 2, 4, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (51, 1, 27, 1, 4, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (51, 2, 27, 2, 5, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (52, 1, 28, 1, 7, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (52, 2, 28, 2, 6, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (53, 1, 29, 1, 10, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (53, 2, 29, 2, 1, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (54, 1, 30, 1, 13, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (54, 2, 30, 2, 2, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (55, 1, 31, 1, 4, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (55, 2, 31, 2, 3, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (56, 1, NULL, NULL, 7, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (56, 2, NULL, NULL, 4, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (57, 1, NULL, NULL, 5, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (57, 2, NULL, NULL, 1, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (58, 1, NULL, NULL, 8, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (58, 2, NULL, NULL, 2, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (59, 1, NULL, NULL, 11, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (59, 2, NULL, NULL, 3, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (60, 1, NULL, NULL, 2, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (60, 2, NULL, NULL, 4, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (61, 1, NULL, NULL, 5, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (61, 2, NULL, NULL, 5, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (62, 1, NULL, NULL, 8, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (62, 2, NULL, NULL, 6, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (63, 1, NULL, NULL, 11, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (63, 2, NULL, NULL, 1, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (64, 1, 32, 1, 2, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (64, 2, 32, 2, 2, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (65, 1, 33, 1, 4, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (65, 2, 33, 2, 5, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (66, 1, 34, 1, 8, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (66, 2, 34, 2, 4, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (67, 1, 35, 1, 11, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (67, 2, 35, 2, 5, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (68, 1, 36, 1, 2, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (68, 2, 36, 2, 6, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (69, 1, 37, 1, 5, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (69, 2, 37, 2, 1, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (70, 1, 38, 1, 8, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (70, 2, 38, 2, 2, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (71, 1, 39, 1, 11, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (71, 2, 39, 2, 3, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard'),
    (72, 1, 40, 1, 2, N'Oak', N'Curved back', 500.00, 500.00, 900.00, N'Dining chair'),
    (72, 2, 40, 2, 4, N'Oak', N'Six seats', 1600.00, 900.00, 750.00, N'Dining table'),
    (73, 1, 41, 1, 5, N'Walnut', N'Two drawers', 1400.00, 650.00, 750.00, N'Writing desk'),
    (73, 2, 41, 2, 5, N'Beech', N'Upholstered seat', 550.00, 540.00, 920.00, N'Office chair'),
    (74, 1, NULL, NULL, 8, N'Ash', N'Rounded corners', 1000.00, 550.00, 450.00, N'Coffee table'),
    (74, 2, NULL, NULL, 6, N'Ash', N'Sliding doors', 1600.00, 450.00, 800.00, N'Sideboard');

-- shipments (24)
SET IDENTITY_INSERT dbo.shipments ON;
INSERT INTO dbo.shipments (shipment_id, order_id, emp_id, carrier, tracking_no, origin, destination, est_delivery, status) VALUES
    (2, 3, 14, N'Atlas Freight', N'TB206-TB1-09', N'Cairo, Egypt', N'Rome, Italy', DATEADD(day, @d, CAST('2027-01-24T08:16:20.921' AS DATETIME2(3))), N'pending'),
    (3, 6, 14, N'Atlas Freight', N'TB206-TB1-12', N'Mansoura, Egypt', N'Rome, Italy', DATEADD(day, @d, CAST('2027-01-07T08:16:20.921' AS DATETIME2(3))), N'pending'),
    (4, 7, 14, N'Atlas Freight', N'TB206-TB1-13', N'Cairo, Egypt', N'Rome, Italy', DATEADD(day, @d, CAST('2026-12-28T08:16:20.921' AS DATETIME2(3))), N'in_transit'),
    (5, 8, 14, N'Atlas Freight', N'TB206-TB1-14', N'Alexandria, Egypt', N'Rome, Italy', DATEADD(day, @d, CAST('2026-12-03T08:16:20.921' AS DATETIME2(3))), N'delivered'),
    (6, 9, 14, N'Atlas Freight', N'TB206-TB1-15', N'Damietta, Egypt', N'Rome, Italy', DATEADD(day, @d, CAST('2027-01-21T08:16:20.921' AS DATETIME2(3))), N'cancelled'),
    (7, 11, 14, N'Atlas Freight', N'TB206-TB1-17', N'Cairo, Egypt', N'Rome, Italy', DATEADD(day, @d, CAST('2026-11-07T08:16:20.921' AS DATETIME2(3))), N'delivered'),
    (8, 13, 14, N'Med Cargo', N'TB206-TB2-09', N'Alexandria, Egypt', N'Lyon, France', DATEADD(day, @d, CAST('2027-01-24T06:16:20.921' AS DATETIME2(3))), N'pending'),
    (9, 16, 14, N'Med Cargo', N'TB206-TB2-12', N'Cairo, Egypt', N'Lyon, France', DATEADD(day, @d, CAST('2027-01-07T06:16:20.921' AS DATETIME2(3))), N'pending'),
    (10, 17, 14, N'Med Cargo', N'TB206-TB2-13', N'Alexandria, Egypt', N'Lyon, France', DATEADD(day, @d, CAST('2026-12-24T06:16:20.921' AS DATETIME2(3))), N'in_transit'),
    (11, 18, 14, N'Med Cargo', N'TB206-TB2-14', N'Damietta, Egypt', N'Lyon, France', DATEADD(day, @d, CAST('2026-11-29T06:16:20.921' AS DATETIME2(3))), N'delivered'),
    (12, 19, 14, N'Med Cargo', N'TB206-TB2-15', N'Mansoura, Egypt', N'Lyon, France', DATEADD(day, @d, CAST('2027-01-21T06:16:20.921' AS DATETIME2(3))), N'cancelled'),
    (13, 21, 14, N'Med Cargo', N'TB206-TB2-17', N'Alexandria, Egypt', N'Lyon, France', DATEADD(day, @d, CAST('2026-11-03T06:16:20.921' AS DATETIME2(3))), N'delivered'),
    (14, 23, 14, N'Harbor Lines', N'TB206-TB3-09', N'Damietta, Egypt', N'Boston, USA', DATEADD(day, @d, CAST('2027-01-24T04:16:20.921' AS DATETIME2(3))), N'pending'),
    (15, 26, 14, N'Harbor Lines', N'TB206-TB3-12', N'Alexandria, Egypt', N'Boston, USA', DATEADD(day, @d, CAST('2027-01-07T04:16:20.921' AS DATETIME2(3))), N'pending'),
    (16, 27, 14, N'Harbor Lines', N'TB206-TB3-13', N'Damietta, Egypt', N'Boston, USA', DATEADD(day, @d, CAST('2026-12-20T04:16:20.921' AS DATETIME2(3))), N'in_transit'),
    (17, 28, 14, N'Harbor Lines', N'TB206-TB3-14', N'Mansoura, Egypt', N'Boston, USA', DATEADD(day, @d, CAST('2026-11-25T04:16:20.921' AS DATETIME2(3))), N'delivered'),
    (18, 29, 14, N'Harbor Lines', N'TB206-TB3-15', N'Cairo, Egypt', N'Boston, USA', DATEADD(day, @d, CAST('2027-01-21T04:16:20.921' AS DATETIME2(3))), N'cancelled'),
    (19, 31, 14, N'Harbor Lines', N'TB206-TB3-17', N'Damietta, Egypt', N'Boston, USA', DATEADD(day, @d, CAST('2026-10-30T04:16:20.921' AS DATETIME2(3))), N'delivered'),
    (20, 33, 14, N'Nile Road', N'TB206-TB4-09', N'Mansoura, Egypt', N'Giza, Egypt', DATEADD(day, @d, CAST('2027-01-24T02:16:20.921' AS DATETIME2(3))), N'pending'),
    (21, 36, 14, N'Nile Road', N'TB206-TB4-12', N'Damietta, Egypt', N'Giza, Egypt', DATEADD(day, @d, CAST('2027-01-07T02:16:20.921' AS DATETIME2(3))), N'pending'),
    (22, 37, 14, N'Nile Road', N'TB206-TB4-13', N'Mansoura, Egypt', N'Giza, Egypt', DATEADD(day, @d, CAST('2026-12-16T02:16:20.921' AS DATETIME2(3))), N'in_transit'),
    (23, 38, 14, N'Nile Road', N'TB206-TB4-14', N'Cairo, Egypt', N'Giza, Egypt', DATEADD(day, @d, CAST('2026-11-21T02:16:20.921' AS DATETIME2(3))), N'delivered'),
    (24, 39, 14, N'Nile Road', N'TB206-TB4-15', N'Alexandria, Egypt', N'Giza, Egypt', DATEADD(day, @d, CAST('2027-01-21T02:16:20.921' AS DATETIME2(3))), N'cancelled'),
    (25, 41, 15, N'Nile Road', N'TB206-TB4-17', N'Mansoura, Egypt', N'Giza, Egypt', DATEADD(day, @d, CAST('2026-10-26T02:16:20.921' AS DATETIME2(3))), N'in_transit');
SET IDENTITY_INSERT dbo.shipments OFF;

-- shipment_updates (61)
INSERT INTO dbo.shipment_updates (shipment_id, update_no, updated_by, update_time, location, status, notes) VALUES
    (2, 1, 14, DATEADD(day, @d, CAST('2026-12-17T08:16:20.921' AS DATETIME2(3))), N'Cairo, Egypt', N'pending', N'Transport booking created'),
    (3, 1, 14, DATEADD(day, @d, CAST('2026-11-30T08:16:20.921' AS DATETIME2(3))), N'Mansoura, Egypt', N'pending', N'Transport booking created'),
    (4, 1, 14, DATEADD(day, @d, CAST('2026-11-20T08:16:20.921' AS DATETIME2(3))), N'Cairo, Egypt', N'pending', N'Transport booking created'),
    (4, 2, 14, DATEADD(day, @d, CAST('2026-12-07T08:16:20.921' AS DATETIME2(3))), N'Cairo, Egypt', N'in_transit', N'Collected from workshop'),
    (4, 3, 14, DATEADD(day, @d, CAST('2026-12-10T08:16:20.921' AS DATETIME2(3))), N'Port of Civitavecchia', N'in_transit', N'Arrived at destination terminal'),
    (5, 1, 14, DATEADD(day, @d, CAST('2026-10-26T08:16:20.921' AS DATETIME2(3))), N'Alexandria, Egypt', N'pending', N'Transport booking created'),
    (5, 2, 14, DATEADD(day, @d, CAST('2026-11-12T08:16:20.921' AS DATETIME2(3))), N'Alexandria, Egypt', N'in_transit', N'Collected from workshop'),
    (5, 3, 14, DATEADD(day, @d, CAST('2026-11-15T08:16:20.921' AS DATETIME2(3))), N'Port of Civitavecchia', N'in_transit', N'Arrived at destination terminal'),
    (5, 4, 14, DATEADD(day, @d, CAST('2026-11-22T08:16:20.921' AS DATETIME2(3))), N'Rome, Italy', N'delivered', N'Signed for at Hotel lobby'),
    (6, 1, 14, DATEADD(day, @d, CAST('2026-12-14T08:16:20.921' AS DATETIME2(3))), N'Damietta, Egypt', N'pending', N'Transport booking created'),
    (6, 2, 14, DATEADD(day, @d, CAST('2026-12-15T06:16:20.921' AS DATETIME2(3))), N'Damietta, Egypt', N'cancelled', N'Booking cancelled before collection'),
    (7, 1, 14, DATEADD(day, @d, CAST('2026-09-30T08:16:20.921' AS DATETIME2(3))), N'Cairo, Egypt', N'pending', N'Transport booking created'),
    (7, 2, 14, DATEADD(day, @d, CAST('2026-10-17T08:16:20.921' AS DATETIME2(3))), N'Cairo, Egypt', N'in_transit', N'Collected from workshop'),
    (7, 3, 14, DATEADD(day, @d, CAST('2026-10-20T08:16:20.921' AS DATETIME2(3))), N'Port of Civitavecchia', N'in_transit', N'Arrived at destination terminal'),
    (7, 4, 14, DATEADD(day, @d, CAST('2026-10-27T08:16:20.921' AS DATETIME2(3))), N'Rome, Italy', N'delivered', N'Signed for at City apartment'),
    (8, 1, 14, DATEADD(day, @d, CAST('2026-12-17T06:16:20.921' AS DATETIME2(3))), N'Alexandria, Egypt', N'pending', N'Transport booking created'),
    (9, 1, 14, DATEADD(day, @d, CAST('2026-11-30T06:16:20.921' AS DATETIME2(3))), N'Cairo, Egypt', N'pending', N'Transport booking created'),
    (10, 1, 14, DATEADD(day, @d, CAST('2026-11-16T06:16:20.921' AS DATETIME2(3))), N'Alexandria, Egypt', N'pending', N'Transport booking created'),
    (10, 2, 14, DATEADD(day, @d, CAST('2026-12-03T06:16:20.921' AS DATETIME2(3))), N'Alexandria, Egypt', N'in_transit', N'Collected from workshop'),
    (10, 3, 14, DATEADD(day, @d, CAST('2026-12-06T06:16:20.921' AS DATETIME2(3))), N'Marseille terminal', N'in_transit', N'Arrived at destination terminal'),
    (11, 1, 14, DATEADD(day, @d, CAST('2026-10-22T06:16:20.921' AS DATETIME2(3))), N'Damietta, Egypt', N'pending', N'Transport booking created'),
    (11, 2, 14, DATEADD(day, @d, CAST('2026-11-08T06:16:20.921' AS DATETIME2(3))), N'Damietta, Egypt', N'in_transit', N'Collected from workshop'),
    (11, 3, 14, DATEADD(day, @d, CAST('2026-11-11T06:16:20.921' AS DATETIME2(3))), N'Marseille terminal', N'in_transit', N'Arrived at destination terminal'),
    (11, 4, 14, DATEADD(day, @d, CAST('2026-11-18T06:16:20.921' AS DATETIME2(3))), N'Lyon, France', N'delivered', N'Signed for at Hotel lobby'),
    (12, 1, 14, DATEADD(day, @d, CAST('2026-12-14T06:16:20.921' AS DATETIME2(3))), N'Mansoura, Egypt', N'pending', N'Transport booking created'),
    (12, 2, 14, DATEADD(day, @d, CAST('2026-12-15T04:16:20.921' AS DATETIME2(3))), N'Mansoura, Egypt', N'cancelled', N'Booking cancelled before collection'),
    (13, 1, 14, DATEADD(day, @d, CAST('2026-09-26T06:16:20.921' AS DATETIME2(3))), N'Alexandria, Egypt', N'pending', N'Transport booking created'),
    (13, 2, 14, DATEADD(day, @d, CAST('2026-10-13T06:16:20.921' AS DATETIME2(3))), N'Alexandria, Egypt', N'in_transit', N'Collected from workshop'),
    (13, 3, 14, DATEADD(day, @d, CAST('2026-10-16T06:16:20.921' AS DATETIME2(3))), N'Marseille terminal', N'in_transit', N'Arrived at destination terminal'),
    (13, 4, 14, DATEADD(day, @d, CAST('2026-10-23T06:16:20.921' AS DATETIME2(3))), N'Lyon, France', N'delivered', N'Signed for at City apartment'),
    (14, 1, 14, DATEADD(day, @d, CAST('2026-12-17T04:16:20.921' AS DATETIME2(3))), N'Damietta, Egypt', N'pending', N'Transport booking created'),
    (15, 1, 14, DATEADD(day, @d, CAST('2026-11-30T04:16:20.921' AS DATETIME2(3))), N'Alexandria, Egypt', N'pending', N'Transport booking created'),
    (16, 1, 14, DATEADD(day, @d, CAST('2026-11-12T04:16:20.921' AS DATETIME2(3))), N'Damietta, Egypt', N'pending', N'Transport booking created'),
    (16, 2, 14, DATEADD(day, @d, CAST('2026-11-29T04:16:20.921' AS DATETIME2(3))), N'Damietta, Egypt', N'in_transit', N'Collected from workshop'),
    (16, 3, 14, DATEADD(day, @d, CAST('2026-12-02T04:16:20.921' AS DATETIME2(3))), N'Boston terminal', N'in_transit', N'Arrived at destination terminal'),
    (17, 1, 14, DATEADD(day, @d, CAST('2026-10-18T04:16:20.921' AS DATETIME2(3))), N'Mansoura, Egypt', N'pending', N'Transport booking created'),
    (17, 2, 14, DATEADD(day, @d, CAST('2026-11-04T04:16:20.921' AS DATETIME2(3))), N'Mansoura, Egypt', N'in_transit', N'Collected from workshop'),
    (17, 3, 14, DATEADD(day, @d, CAST('2026-11-07T04:16:20.921' AS DATETIME2(3))), N'Boston terminal', N'in_transit', N'Arrived at destination terminal'),
    (17, 4, 14, DATEADD(day, @d, CAST('2026-11-14T04:16:20.921' AS DATETIME2(3))), N'Boston, USA', N'delivered', N'Signed for at Hotel lobby'),
    (18, 1, 14, DATEADD(day, @d, CAST('2026-12-14T04:16:20.921' AS DATETIME2(3))), N'Cairo, Egypt', N'pending', N'Transport booking created'),
    (18, 2, 14, DATEADD(day, @d, CAST('2026-12-15T02:16:20.921' AS DATETIME2(3))), N'Cairo, Egypt', N'cancelled', N'Booking cancelled before collection'),
    (19, 1, 14, DATEADD(day, @d, CAST('2026-09-22T04:16:20.921' AS DATETIME2(3))), N'Damietta, Egypt', N'pending', N'Transport booking created'),
    (19, 2, 14, DATEADD(day, @d, CAST('2026-10-09T04:16:20.921' AS DATETIME2(3))), N'Damietta, Egypt', N'in_transit', N'Collected from workshop'),
    (19, 3, 14, DATEADD(day, @d, CAST('2026-10-12T04:16:20.921' AS DATETIME2(3))), N'Boston terminal', N'in_transit', N'Arrived at destination terminal'),
    (19, 4, 14, DATEADD(day, @d, CAST('2026-10-19T04:16:20.921' AS DATETIME2(3))), N'Boston, USA', N'delivered', N'Signed for at City apartment'),
    (20, 1, 14, DATEADD(day, @d, CAST('2026-12-17T02:16:20.921' AS DATETIME2(3))), N'Mansoura, Egypt', N'pending', N'Transport booking created'),
    (21, 1, 14, DATEADD(day, @d, CAST('2026-11-30T02:16:20.921' AS DATETIME2(3))), N'Damietta, Egypt', N'pending', N'Transport booking created'),
    (22, 1, 14, DATEADD(day, @d, CAST('2026-11-08T02:16:20.921' AS DATETIME2(3))), N'Mansoura, Egypt', N'pending', N'Transport booking created'),
    (22, 2, 14, DATEADD(day, @d, CAST('2026-11-25T02:16:20.921' AS DATETIME2(3))), N'Mansoura, Egypt', N'in_transit', N'Collected from workshop'),
    (22, 3, 14, DATEADD(day, @d, CAST('2026-11-28T02:16:20.921' AS DATETIME2(3))), N'Giza hub', N'in_transit', N'Arrived at destination terminal'),
    (23, 1, 14, DATEADD(day, @d, CAST('2026-10-14T02:16:20.921' AS DATETIME2(3))), N'Cairo, Egypt', N'pending', N'Transport booking created'),
    (23, 2, 14, DATEADD(day, @d, CAST('2026-10-31T02:16:20.921' AS DATETIME2(3))), N'Cairo, Egypt', N'in_transit', N'Collected from workshop'),
    (23, 3, 14, DATEADD(day, @d, CAST('2026-11-03T02:16:20.921' AS DATETIME2(3))), N'Giza hub', N'in_transit', N'Arrived at destination terminal'),
    (23, 4, 14, DATEADD(day, @d, CAST('2026-11-10T02:16:20.921' AS DATETIME2(3))), N'Giza, Egypt', N'delivered', N'Signed for at Hotel lobby'),
    (24, 1, 14, DATEADD(day, @d, CAST('2026-12-14T02:16:20.921' AS DATETIME2(3))), N'Alexandria, Egypt', N'pending', N'Transport booking created'),
    (24, 2, 14, DATEADD(day, @d, CAST('2026-12-15T00:16:20.921' AS DATETIME2(3))), N'Alexandria, Egypt', N'cancelled', N'Booking cancelled before collection'),
    (25, 1, 14, DATEADD(day, @d, CAST('2026-09-18T02:16:20.921' AS DATETIME2(3))), N'Mansoura, Egypt', N'pending', N'Transport booking created'),
    (25, 2, 14, DATEADD(day, @d, CAST('2026-10-05T02:16:20.921' AS DATETIME2(3))), N'Mansoura, Egypt', N'in_transit', N'Collected from workshop'),
    (25, 3, 14, DATEADD(day, @d, CAST('2026-10-08T02:16:20.921' AS DATETIME2(3))), N'Giza hub', N'in_transit', N'Arrived at destination terminal'),
    (25, 4, 14, DATEADD(day, @d, CAST('2026-10-15T02:16:20.921' AS DATETIME2(3))), N'Giza, Egypt', N'delivered', N'Signed for at City apartment'),
    (25, 5, 14, DATEADD(day, @d, CAST('2026-12-21T08:30:57.250' AS DATETIME2(3))), N'asdfafadfkapd', N'in_transit', N'aodf');

-- customs_records (19)
SET IDENTITY_INSERT dbo.customs_records ON;
INSERT INTO dbo.customs_records (customs_id, shipment_id, declaration_ref, clearance_status, clearance_date, direction, recorded_by, recorded_at) VALUES
    (1, 4, N'TB1-13-export', N'cleared', DATEADD(day, @d, CAST('2026-12-07T15:16:20.921' AS DATETIME2(3))), N'export', 14, DATEADD(day, @d, CAST('2026-12-07T09:16:20.921' AS DATETIME2(3)))),
    (2, 4, N'TB1-13-import', N'held', NULL, N'import', 14, DATEADD(day, @d, CAST('2026-12-10T09:16:20.921' AS DATETIME2(3)))),
    (3, 5, N'TB1-14-export', N'cleared', DATEADD(day, @d, CAST('2026-11-12T15:16:20.921' AS DATETIME2(3))), N'export', 14, DATEADD(day, @d, CAST('2026-11-12T09:16:20.921' AS DATETIME2(3)))),
    (4, 5, N'TB1-14-import', N'cleared', DATEADD(day, @d, CAST('2026-11-15T15:16:20.921' AS DATETIME2(3))), N'import', 14, DATEADD(day, @d, CAST('2026-11-15T09:16:20.921' AS DATETIME2(3)))),
    (5, 7, N'TB1-17-export', N'cleared', DATEADD(day, @d, CAST('2026-10-17T15:16:20.921' AS DATETIME2(3))), N'export', 14, DATEADD(day, @d, CAST('2026-10-17T09:16:20.921' AS DATETIME2(3)))),
    (6, 7, N'TB1-17-import', N'cleared', DATEADD(day, @d, CAST('2026-10-20T15:16:20.921' AS DATETIME2(3))), N'import', 14, DATEADD(day, @d, CAST('2026-10-20T09:16:20.921' AS DATETIME2(3)))),
    (7, 10, N'TB2-13-export', N'cleared', DATEADD(day, @d, CAST('2026-12-03T13:16:20.921' AS DATETIME2(3))), N'export', 14, DATEADD(day, @d, CAST('2026-12-03T07:16:20.921' AS DATETIME2(3)))),
    (8, 10, N'TB2-13-import', N'pending', NULL, N'import', 14, DATEADD(day, @d, CAST('2026-12-06T07:16:20.921' AS DATETIME2(3)))),
    (9, 11, N'TB2-14-export', N'cleared', DATEADD(day, @d, CAST('2026-11-08T13:16:20.921' AS DATETIME2(3))), N'export', 14, DATEADD(day, @d, CAST('2026-11-08T07:16:20.921' AS DATETIME2(3)))),
    (10, 11, N'TB2-14-import', N'cleared', DATEADD(day, @d, CAST('2026-11-11T13:16:20.921' AS DATETIME2(3))), N'import', 14, DATEADD(day, @d, CAST('2026-11-11T07:16:20.921' AS DATETIME2(3)))),
    (11, 13, N'TB2-17-export', N'cleared', DATEADD(day, @d, CAST('2026-10-13T13:16:20.921' AS DATETIME2(3))), N'export', 14, DATEADD(day, @d, CAST('2026-10-13T07:16:20.921' AS DATETIME2(3)))),
    (12, 13, N'TB2-17-import', N'cleared', DATEADD(day, @d, CAST('2026-10-16T13:16:20.921' AS DATETIME2(3))), N'import', 14, DATEADD(day, @d, CAST('2026-10-16T07:16:20.921' AS DATETIME2(3)))),
    (13, 16, N'TB3-13-export', N'cleared', DATEADD(day, @d, CAST('2026-11-29T11:16:20.921' AS DATETIME2(3))), N'export', 14, DATEADD(day, @d, CAST('2026-11-29T05:16:20.921' AS DATETIME2(3)))),
    (14, 16, N'TB3-13-import', N'pending', NULL, N'import', 14, DATEADD(day, @d, CAST('2026-12-02T05:16:20.921' AS DATETIME2(3)))),
    (15, 17, N'TB3-14-export', N'cleared', DATEADD(day, @d, CAST('2026-11-04T11:16:20.921' AS DATETIME2(3))), N'export', 14, DATEADD(day, @d, CAST('2026-11-04T05:16:20.921' AS DATETIME2(3)))),
    (16, 17, N'TB3-14-import', N'cleared', DATEADD(day, @d, CAST('2026-11-07T11:16:20.921' AS DATETIME2(3))), N'import', 14, DATEADD(day, @d, CAST('2026-11-07T05:16:20.921' AS DATETIME2(3)))),
    (17, 19, N'TB3-17-export', N'cleared', DATEADD(day, @d, CAST('2026-10-09T11:16:20.921' AS DATETIME2(3))), N'export', 14, DATEADD(day, @d, CAST('2026-10-09T05:16:20.921' AS DATETIME2(3)))),
    (18, 19, N'TB3-17-import', N'cleared', DATEADD(day, @d, CAST('2026-10-12T11:16:20.921' AS DATETIME2(3))), N'import', 14, DATEADD(day, @d, CAST('2026-10-12T05:16:20.921' AS DATETIME2(3)))),
    (19, 25, N'iuuhviuda', N'pending', NULL, N'export', 14, DATEADD(day, @d, CAST('2026-12-21T08:31:44.179' AS DATETIME2(3))));
SET IDENTITY_INSERT dbo.customs_records OFF;

-- payments (60)
SET IDENTITY_INSERT dbo.payments ON;
INSERT INTO dbo.payments (payment_id, order_id, amount, method, payment_date, status) VALUES
    (2, 3, 40000.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-17T03:16:20.921' AS DATETIME2(3))), N'completed'),
    (3, 4, 53940.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-17T04:16:20.921' AS DATETIME2(3))), N'pending'),
    (4, 5, 35250.00, N'card', DATEADD(day, @d, CAST('2026-12-13T02:16:20.921' AS DATETIME2(3))), N'failed'),
    (5, 5, 35250.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-13T14:16:20.921' AS DATETIME2(3))), N'completed'),
    (6, 6, 80112.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-11-30T05:16:20.921' AS DATETIME2(3))), N'completed'),
    (7, 6, 40056.00, N'card', DATEADD(day, @d, CAST('2026-12-03T21:16:20.921' AS DATETIME2(3))), N'completed'),
    (8, 7, 12480.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-11-20T05:16:20.921' AS DATETIME2(3))), N'completed'),
    (9, 7, 6240.00, N'card', DATEADD(day, @d, CAST('2026-11-23T21:16:20.921' AS DATETIME2(3))), N'completed'),
    (10, 8, 33264.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-10-26T05:16:20.921' AS DATETIME2(3))), N'completed'),
    (11, 8, 16632.00, N'card', DATEADD(day, @d, CAST('2026-10-29T21:16:20.921' AS DATETIME2(3))), N'completed'),
    (12, 8, 33264.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-11-20T08:16:20.921' AS DATETIME2(3))), N'completed'),
    (13, 9, 60060.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-14T05:16:20.921' AS DATETIME2(3))), N'cancelled'),
    (14, 11, 21840.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-09-30T05:16:20.921' AS DATETIME2(3))), N'completed'),
    (15, 11, 10920.00, N'card', DATEADD(day, @d, CAST('2026-10-03T21:16:20.921' AS DATETIME2(3))), N'completed'),
    (16, 11, 21840.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-10-25T08:16:20.921' AS DATETIME2(3))), N'completed'),
    (17, 13, 734.80, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-17T01:16:20.921' AS DATETIME2(3))), N'completed'),
    (18, 14, 1094.40, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-17T02:16:20.921' AS DATETIME2(3))), N'pending'),
    (19, 15, 417.00, N'card', DATEADD(day, @d, CAST('2026-12-13T00:16:20.921' AS DATETIME2(3))), N'failed'),
    (20, 15, 417.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-13T12:16:20.921' AS DATETIME2(3))), N'completed'),
    (21, 16, 803.52, N'bank_transfer', DATEADD(day, @d, CAST('2026-11-30T03:16:20.921' AS DATETIME2(3))), N'completed'),
    (22, 16, 401.76, N'card', DATEADD(day, @d, CAST('2026-12-03T19:16:20.921' AS DATETIME2(3))), N'completed'),
    (23, 17, 432.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-11-16T03:16:20.921' AS DATETIME2(3))), N'completed'),
    (24, 17, 216.00, N'card', DATEADD(day, @d, CAST('2026-11-19T19:16:20.921' AS DATETIME2(3))), N'completed'),
    (25, 18, 878.40, N'bank_transfer', DATEADD(day, @d, CAST('2026-10-22T03:16:20.921' AS DATETIME2(3))), N'completed'),
    (26, 18, 439.20, N'card', DATEADD(day, @d, CAST('2026-10-25T19:16:20.921' AS DATETIME2(3))), N'completed'),
    (27, 18, 878.40, N'bank_transfer', DATEADD(day, @d, CAST('2026-11-16T06:16:20.921' AS DATETIME2(3))), N'completed'),
    (28, 19, 1406.40, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-14T03:16:20.921' AS DATETIME2(3))), N'cancelled'),
    (29, 21, 307.20, N'bank_transfer', DATEADD(day, @d, CAST('2026-09-26T03:16:20.921' AS DATETIME2(3))), N'completed'),
    (30, 21, 153.60, N'card', DATEADD(day, @d, CAST('2026-09-29T19:16:20.921' AS DATETIME2(3))), N'completed'),
    (31, 21, 307.20, N'bank_transfer', DATEADD(day, @d, CAST('2026-10-21T06:16:20.921' AS DATETIME2(3))), N'completed'),
    (32, 23, 814.40, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-16T23:16:20.921' AS DATETIME2(3))), N'completed'),
    (33, 24, 951.60, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-17T00:16:20.921' AS DATETIME2(3))), N'pending'),
    (34, 25, 603.60, N'card', DATEADD(day, @d, CAST('2026-12-12T22:16:20.921' AS DATETIME2(3))), N'failed'),
    (35, 25, 603.60, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-13T10:16:20.921' AS DATETIME2(3))), N'completed'),
    (36, 26, 1679.04, N'bank_transfer', DATEADD(day, @d, CAST('2026-11-30T01:16:20.921' AS DATETIME2(3))), N'completed'),
    (37, 26, 839.52, N'card', DATEADD(day, @d, CAST('2026-12-03T17:16:20.921' AS DATETIME2(3))), N'completed'),
    (38, 27, 974.40, N'bank_transfer', DATEADD(day, @d, CAST('2026-11-12T01:16:20.921' AS DATETIME2(3))), N'completed'),
    (39, 27, 487.20, N'card', DATEADD(day, @d, CAST('2026-11-15T17:16:20.921' AS DATETIME2(3))), N'completed'),
    (40, 28, 1295.04, N'bank_transfer', DATEADD(day, @d, CAST('2026-10-18T01:16:20.921' AS DATETIME2(3))), N'completed'),
    (41, 28, 647.52, N'card', DATEADD(day, @d, CAST('2026-10-21T17:16:20.921' AS DATETIME2(3))), N'completed'),
    (42, 28, 1295.04, N'bank_transfer', DATEADD(day, @d, CAST('2026-11-12T04:16:20.921' AS DATETIME2(3))), N'completed'),
    (43, 29, 1491.60, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-14T01:16:20.921' AS DATETIME2(3))), N'cancelled'),
    (44, 31, 666.24, N'bank_transfer', DATEADD(day, @d, CAST('2026-09-22T01:16:20.921' AS DATETIME2(3))), N'completed'),
    (45, 31, 333.12, N'card', DATEADD(day, @d, CAST('2026-09-25T17:16:20.921' AS DATETIME2(3))), N'completed'),
    (46, 31, 666.24, N'bank_transfer', DATEADD(day, @d, CAST('2026-10-17T04:16:20.921' AS DATETIME2(3))), N'completed'),
    (47, 33, 41080.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-16T21:16:20.921' AS DATETIME2(3))), N'completed'),
    (48, 34, 62400.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-16T22:16:20.921' AS DATETIME2(3))), N'pending'),
    (49, 35, 47490.00, N'card', DATEADD(day, @d, CAST('2026-12-12T20:16:20.921' AS DATETIME2(3))), N'failed'),
    (50, 35, 47490.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-13T08:16:20.921' AS DATETIME2(3))), N'completed'),
    (51, 36, 49056.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-11-29T23:16:20.921' AS DATETIME2(3))), N'completed'),
    (52, 36, 24528.00, N'card', DATEADD(day, @d, CAST('2026-12-03T15:16:20.921' AS DATETIME2(3))), N'completed'),
    (53, 37, 20544.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-11-07T23:16:20.921' AS DATETIME2(3))), N'completed'),
    (54, 37, 10272.00, N'card', DATEADD(day, @d, CAST('2026-11-11T15:16:20.921' AS DATETIME2(3))), N'completed'),
    (55, 38, 50208.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-10-13T23:16:20.921' AS DATETIME2(3))), N'completed'),
    (56, 38, 25104.00, N'card', DATEADD(day, @d, CAST('2026-10-17T15:16:20.921' AS DATETIME2(3))), N'completed'),
    (57, 38, 50208.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-11-08T02:16:20.921' AS DATETIME2(3))), N'completed'),
    (58, 39, 71820.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-12-13T23:16:20.921' AS DATETIME2(3))), N'cancelled'),
    (59, 41, 40560.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-09-17T23:16:20.921' AS DATETIME2(3))), N'completed'),
    (60, 41, 20280.00, N'card', DATEADD(day, @d, CAST('2026-09-21T15:16:20.921' AS DATETIME2(3))), N'completed'),
    (61, 41, 40560.00, N'bank_transfer', DATEADD(day, @d, CAST('2026-10-13T02:16:20.921' AS DATETIME2(3))), N'completed');
SET IDENTITY_INSERT dbo.payments OFF;

-- comments (344)
SET IDENTITY_INSERT dbo.comments ON;
INSERT INTO dbo.comments (comment_id, user_id, request_id, order_id, content, comment_date, audience, supplier_id) VALUES
    (1, 17, 3, NULL, N'Please label each carton for Guest house and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-20T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (2, 17, 4, NULL, N'Please label each carton for Cafe terrace and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-19T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (3, 14, 4, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-19T13:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (4, 14, 4, NULL, N'Compare production lead times for TB1-02 before quoting.', DATEADD(day, @d, CAST('2026-12-19T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (5, 17, 5, NULL, N'Please label each carton for Training centre and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-18T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (6, 14, 5, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-18T13:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (7, 14, 5, NULL, N'Compare production lead times for TB1-03 before quoting.', DATEADD(day, @d, CAST('2026-12-18T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (8, 21, 5, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-18T17:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (9, 17, 6, NULL, N'Please label each carton for Reading room and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-18T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (10, 14, 6, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-18T13:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (11, 14, 6, NULL, N'Compare production lead times for TB1-04 before quoting.', DATEADD(day, @d, CAST('2026-12-18T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (12, 21, 6, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-18T17:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (13, 17, 7, NULL, N'Please label each carton for Meeting suite and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-14T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (14, 14, 7, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-14T13:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (15, 14, 7, NULL, N'Compare production lead times for TB1-05 before quoting.', DATEADD(day, @d, CAST('2026-12-14T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (16, 21, 7, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-14T17:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (17, 17, 7, NULL, N'Please revise the quantity and send a new quotation.', DATEADD(day, @d, CAST('2026-12-15T21:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (18, 17, 8, NULL, N'Please label each carton for Library extension and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-03T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (19, 14, 8, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-03T13:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (20, 14, 8, NULL, N'Compare production lead times for TB1-06 before quoting.', DATEADD(day, @d, CAST('2026-12-03T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (21, 22, 8, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-03T17:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (22, 17, 9, NULL, N'Please label each carton for Reception and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-12T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (23, 17, 10, NULL, N'Please label each carton for Private dining and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-16T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (24, 14, 10, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-16T13:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (25, 14, 10, NULL, N'Compare production lead times for TB1-08 before quoting.', DATEADD(day, @d, CAST('2026-12-16T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (26, 21, 10, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-16T17:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (27, 14, NULL, 2, N'We received your approval for TB1-08. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-17T21:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (28, 16, NULL, 2, N'Match remittances to TB1-08 in EGP.', DATEADD(day, @d, CAST('2026-12-17T22:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (29, 17, 11, NULL, N'Please label each carton for Oak dining set and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-15T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (30, 14, 11, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-15T13:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (31, 14, 11, NULL, N'Compare production lead times for TB1-09 before quoting.', DATEADD(day, @d, CAST('2026-12-15T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (32, 21, 11, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-15T17:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (33, 14, NULL, 3, N'We received your approval for TB1-09. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-16T21:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (34, 16, NULL, 3, N'Match remittances to TB1-09 in EGP.', DATEADD(day, @d, CAST('2026-12-16T22:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (35, 17, 12, NULL, N'Please label each carton for Studio and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-15T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (36, 14, 12, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-15T13:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (37, 14, 12, NULL, N'Compare production lead times for TB1-10 before quoting.', DATEADD(day, @d, CAST('2026-12-15T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (38, 22, 12, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-15T17:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (39, 14, NULL, 4, N'We received your approval for TB1-10. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-16T21:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (40, 16, NULL, 4, N'Match remittances to TB1-10 in EGP.', DATEADD(day, @d, CAST('2026-12-16T22:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (41, 17, 13, NULL, N'Please label each carton for Showroom and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-11T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (42, 14, 13, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-11T13:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (43, 14, 13, NULL, N'Compare production lead times for TB1-11 before quoting.', DATEADD(day, @d, CAST('2026-12-11T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (44, 21, 13, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-11T17:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (45, 14, NULL, 5, N'We received your approval for TB1-11. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-12T21:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (46, 16, NULL, 5, N'Match remittances to TB1-11 in EGP.', DATEADD(day, @d, CAST('2026-12-12T22:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (47, 17, 14, NULL, N'Please label each carton for Design lab and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-11-28T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (48, 14, 14, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-11-28T13:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (49, 14, 14, NULL, N'Compare production lead times for TB1-12 before quoting.', DATEADD(day, @d, CAST('2026-11-28T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (50, 24, 14, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-11-28T17:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (51, 14, NULL, 6, N'We received your approval for TB1-12. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-11-29T21:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (52, 16, NULL, 6, N'Match remittances to TB1-12 in EGP.', DATEADD(day, @d, CAST('2026-11-29T22:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (53, 17, 15, NULL, N'Please label each carton for Conference hall and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-11-18T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (54, 14, 15, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-11-18T13:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (55, 14, 15, NULL, N'Compare production lead times for TB1-13 before quoting.', DATEADD(day, @d, CAST('2026-11-18T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (56, 21, 15, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-11-18T17:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (57, 14, NULL, 7, N'We received your approval for TB1-13. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-11-19T21:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (58, 16, NULL, 7, N'Match remittances to TB1-13 in EGP.', DATEADD(day, @d, CAST('2026-11-19T22:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (59, 17, 16, NULL, N'Please label each carton for Hotel lobby and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-10-24T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (60, 14, 16, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-10-24T13:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (61, 14, 16, NULL, N'Compare production lead times for TB1-14 before quoting.', DATEADD(day, @d, CAST('2026-10-24T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (62, 22, 16, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-10-24T17:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (63, 14, NULL, 8, N'We received your approval for TB1-14. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-10-25T21:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (64, 16, NULL, 8, N'Match remittances to TB1-14 in EGP.', DATEADD(day, @d, CAST('2026-10-25T22:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (65, 17, 17, NULL, N'Please label each carton for Annex and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-12T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (66, 14, 17, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-12T13:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (67, 14, 17, NULL, N'Compare production lead times for TB1-15 before quoting.', DATEADD(day, @d, CAST('2026-12-12T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (68, 23, 17, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-12T17:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (69, 14, NULL, 9, N'We received your approval for TB1-15. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-13T21:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (70, 16, NULL, 9, N'Match remittances to TB1-15 in EGP.', DATEADD(day, @d, CAST('2026-12-13T22:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (71, 17, 18, NULL, N'Please label each carton for Clubhouse and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-16T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (72, 14, 18, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-16T13:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (73, 14, 18, NULL, N'Compare production lead times for TB1-16 before quoting.', DATEADD(day, @d, CAST('2026-12-16T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (74, 24, 18, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-16T17:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (75, 14, NULL, 10, N'We received your approval for TB1-16. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-17T21:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (76, 16, NULL, 10, N'Match remittances to TB1-16 in EGP.', DATEADD(day, @d, CAST('2026-12-17T22:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (77, 17, 19, NULL, N'Please label each carton for City apartment and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-09-28T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (78, 14, 19, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-09-28T13:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (79, 14, 19, NULL, N'Compare production lead times for TB1-17 before quoting.', DATEADD(day, @d, CAST('2026-09-28T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (80, 21, 19, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-09-28T17:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (81, 14, NULL, 11, N'We received your approval for TB1-17. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-09-29T21:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (82, 16, NULL, 11, N'Match remittances to TB1-17 in EGP.', DATEADD(day, @d, CAST('2026-09-29T22:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (83, 17, 20, NULL, N'Please label each carton for Workspace and confirm delivery to Rome, Italy.', DATEADD(day, @d, CAST('2026-12-17T09:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (84, 14, 20, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-17T13:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (85, 14, 20, NULL, N'Compare production lead times for TB1-18 before quoting.', DATEADD(day, @d, CAST('2026-12-17T14:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (86, 22, 20, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-17T17:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (87, 18, 21, NULL, N'Please label each carton for Guest house and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-20T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (88, 18, 22, NULL, N'Please label each carton for Cafe terrace and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-19T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (89, 14, 22, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-19T11:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (90, 14, 22, NULL, N'Compare production lead times for TB2-02 before quoting.', DATEADD(day, @d, CAST('2026-12-19T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (91, 18, 23, NULL, N'Please label each carton for Training centre and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-18T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (92, 14, 23, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-18T11:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (93, 14, 23, NULL, N'Compare production lead times for TB2-03 before quoting.', DATEADD(day, @d, CAST('2026-12-18T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (94, 22, 23, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-18T15:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (95, 18, 24, NULL, N'Please label each carton for Reading room and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-18T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (96, 14, 24, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-18T11:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (97, 14, 24, NULL, N'Compare production lead times for TB2-04 before quoting.', DATEADD(day, @d, CAST('2026-12-18T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (98, 22, 24, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-18T15:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (99, 18, 25, NULL, N'Please label each carton for Meeting suite and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-14T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (100, 14, 25, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-14T11:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (101, 14, 25, NULL, N'Compare production lead times for TB2-05 before quoting.', DATEADD(day, @d, CAST('2026-12-14T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (102, 22, 25, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-14T15:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (103, 18, 25, NULL, N'Please revise the quantity and send a new quotation.', DATEADD(day, @d, CAST('2026-12-15T19:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (104, 18, 26, NULL, N'Please label each carton for Library extension and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-03T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (105, 14, 26, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-03T11:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (106, 14, 26, NULL, N'Compare production lead times for TB2-06 before quoting.', DATEADD(day, @d, CAST('2026-12-03T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (107, 23, 26, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-03T15:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (108, 18, 27, NULL, N'Please label each carton for Reception and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-12T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (109, 18, 28, NULL, N'Please label each carton for Private dining and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-16T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (110, 14, 28, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-16T11:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (111, 14, 28, NULL, N'Compare production lead times for TB2-08 before quoting.', DATEADD(day, @d, CAST('2026-12-16T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (112, 22, 28, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-16T15:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (113, 14, NULL, 12, N'We received your approval for TB2-08. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-17T19:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (114, 16, NULL, 12, N'Match remittances to TB2-08 in EUR.', DATEADD(day, @d, CAST('2026-12-17T20:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (115, 18, 29, NULL, N'Please label each carton for Oak dining set and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-15T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (116, 14, 29, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-15T11:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (117, 14, 29, NULL, N'Compare production lead times for TB2-09 before quoting.', DATEADD(day, @d, CAST('2026-12-15T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (118, 22, 29, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-15T15:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (119, 14, NULL, 13, N'We received your approval for TB2-09. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-16T19:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (120, 16, NULL, 13, N'Match remittances to TB2-09 in EUR.', DATEADD(day, @d, CAST('2026-12-16T20:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (121, 18, 30, NULL, N'Please label each carton for Studio and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-15T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (122, 14, 30, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-15T11:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (123, 14, 30, NULL, N'Compare production lead times for TB2-10 before quoting.', DATEADD(day, @d, CAST('2026-12-15T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (124, 23, 30, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-15T15:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (125, 14, NULL, 14, N'We received your approval for TB2-10. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-16T19:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (126, 16, NULL, 14, N'Match remittances to TB2-10 in EUR.', DATEADD(day, @d, CAST('2026-12-16T20:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (127, 18, 31, NULL, N'Please label each carton for Showroom and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-11T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (128, 14, 31, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-11T11:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (129, 14, 31, NULL, N'Compare production lead times for TB2-11 before quoting.', DATEADD(day, @d, CAST('2026-12-11T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (130, 22, 31, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-11T15:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (131, 14, NULL, 15, N'We received your approval for TB2-11. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-12T19:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (132, 16, NULL, 15, N'Match remittances to TB2-11 in EUR.', DATEADD(day, @d, CAST('2026-12-12T20:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (133, 18, 32, NULL, N'Please label each carton for Design lab and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-11-28T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (134, 14, 32, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-11-28T11:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (135, 14, 32, NULL, N'Compare production lead times for TB2-12 before quoting.', DATEADD(day, @d, CAST('2026-11-28T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (136, 21, 32, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-11-28T15:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (137, 14, NULL, 16, N'We received your approval for TB2-12. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-11-29T19:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (138, 16, NULL, 16, N'Match remittances to TB2-12 in EUR.', DATEADD(day, @d, CAST('2026-11-29T20:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (139, 18, 33, NULL, N'Please label each carton for Conference hall and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-11-14T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (140, 14, 33, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-11-14T11:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (141, 14, 33, NULL, N'Compare production lead times for TB2-13 before quoting.', DATEADD(day, @d, CAST('2026-11-14T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (142, 22, 33, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-11-14T15:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (143, 14, NULL, 17, N'We received your approval for TB2-13. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-11-15T19:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (144, 16, NULL, 17, N'Match remittances to TB2-13 in EUR.', DATEADD(day, @d, CAST('2026-11-15T20:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (145, 18, 34, NULL, N'Please label each carton for Hotel lobby and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-10-20T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (146, 14, 34, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-10-20T11:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (147, 14, 34, NULL, N'Compare production lead times for TB2-14 before quoting.', DATEADD(day, @d, CAST('2026-10-20T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (148, 23, 34, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-10-20T15:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (149, 14, NULL, 18, N'We received your approval for TB2-14. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-10-21T19:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (150, 16, NULL, 18, N'Match remittances to TB2-14 in EUR.', DATEADD(day, @d, CAST('2026-10-21T20:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (151, 18, 35, NULL, N'Please label each carton for Annex and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-12T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (152, 14, 35, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-12T11:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (153, 14, 35, NULL, N'Compare production lead times for TB2-15 before quoting.', DATEADD(day, @d, CAST('2026-12-12T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (154, 24, 35, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-12T15:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (155, 14, NULL, 19, N'We received your approval for TB2-15. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-13T19:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (156, 16, NULL, 19, N'Match remittances to TB2-15 in EUR.', DATEADD(day, @d, CAST('2026-12-13T20:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (157, 18, 36, NULL, N'Please label each carton for Clubhouse and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-16T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (158, 14, 36, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-16T11:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (159, 14, 36, NULL, N'Compare production lead times for TB2-16 before quoting.', DATEADD(day, @d, CAST('2026-12-16T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (160, 21, 36, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-16T15:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (161, 14, NULL, 20, N'We received your approval for TB2-16. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-17T19:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (162, 16, NULL, 20, N'Match remittances to TB2-16 in EUR.', DATEADD(day, @d, CAST('2026-12-17T20:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (163, 18, 37, NULL, N'Please label each carton for City apartment and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-09-24T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (164, 14, 37, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-09-24T11:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (165, 14, 37, NULL, N'Compare production lead times for TB2-17 before quoting.', DATEADD(day, @d, CAST('2026-09-24T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (166, 22, 37, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-09-24T15:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (167, 14, NULL, 21, N'We received your approval for TB2-17. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-09-25T19:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (168, 16, NULL, 21, N'Match remittances to TB2-17 in EUR.', DATEADD(day, @d, CAST('2026-09-25T20:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (169, 18, 38, NULL, N'Please label each carton for Workspace and confirm delivery to Lyon, France.', DATEADD(day, @d, CAST('2026-12-17T07:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (170, 14, 38, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-17T11:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (171, 14, 38, NULL, N'Compare production lead times for TB2-18 before quoting.', DATEADD(day, @d, CAST('2026-12-17T12:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (172, 23, 38, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-17T15:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (173, 19, 39, NULL, N'Please label each carton for Guest house and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-20T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (174, 19, 40, NULL, N'Please label each carton for Cafe terrace and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-19T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (175, 14, 40, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-19T09:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (176, 14, 40, NULL, N'Compare production lead times for TB3-02 before quoting.', DATEADD(day, @d, CAST('2026-12-19T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (177, 19, 41, NULL, N'Please label each carton for Training centre and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-18T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (178, 14, 41, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-18T09:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (179, 14, 41, NULL, N'Compare production lead times for TB3-03 before quoting.', DATEADD(day, @d, CAST('2026-12-18T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (180, 23, 41, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-18T13:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (181, 19, 42, NULL, N'Please label each carton for Reading room and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-18T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (182, 14, 42, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-18T09:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (183, 14, 42, NULL, N'Compare production lead times for TB3-04 before quoting.', DATEADD(day, @d, CAST('2026-12-18T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (184, 23, 42, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-18T13:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (185, 19, 43, NULL, N'Please label each carton for Meeting suite and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-14T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (186, 14, 43, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-14T09:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (187, 14, 43, NULL, N'Compare production lead times for TB3-05 before quoting.', DATEADD(day, @d, CAST('2026-12-14T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (188, 23, 43, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-14T13:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (189, 19, 43, NULL, N'Please revise the quantity and send a new quotation.', DATEADD(day, @d, CAST('2026-12-15T17:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (190, 19, 44, NULL, N'Please label each carton for Library extension and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-03T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (191, 14, 44, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-03T09:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (192, 14, 44, NULL, N'Compare production lead times for TB3-06 before quoting.', DATEADD(day, @d, CAST('2026-12-03T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (193, 24, 44, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-03T13:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (194, 19, 45, NULL, N'Please label each carton for Reception and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-12T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (195, 19, 46, NULL, N'Please label each carton for Private dining and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-16T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (196, 14, 46, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-16T09:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (197, 14, 46, NULL, N'Compare production lead times for TB3-08 before quoting.', DATEADD(day, @d, CAST('2026-12-16T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (198, 23, 46, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-16T13:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (199, 14, NULL, 22, N'We received your approval for TB3-08. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-17T17:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (200, 16, NULL, 22, N'Match remittances to TB3-08 in USD.', DATEADD(day, @d, CAST('2026-12-17T18:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (201, 19, 47, NULL, N'Please label each carton for Oak dining set and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-15T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (202, 14, 47, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-15T09:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (203, 14, 47, NULL, N'Compare production lead times for TB3-09 before quoting.', DATEADD(day, @d, CAST('2026-12-15T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (204, 23, 47, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-15T13:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (205, 14, NULL, 23, N'We received your approval for TB3-09. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-16T17:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (206, 16, NULL, 23, N'Match remittances to TB3-09 in USD.', DATEADD(day, @d, CAST('2026-12-16T18:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (207, 19, 48, NULL, N'Please label each carton for Studio and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-15T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (208, 14, 48, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-15T09:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (209, 14, 48, NULL, N'Compare production lead times for TB3-10 before quoting.', DATEADD(day, @d, CAST('2026-12-15T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (210, 24, 48, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-15T13:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (211, 14, NULL, 24, N'We received your approval for TB3-10. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-16T17:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (212, 16, NULL, 24, N'Match remittances to TB3-10 in USD.', DATEADD(day, @d, CAST('2026-12-16T18:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (213, 19, 49, NULL, N'Please label each carton for Showroom and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-11T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (214, 14, 49, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-11T09:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (215, 14, 49, NULL, N'Compare production lead times for TB3-11 before quoting.', DATEADD(day, @d, CAST('2026-12-11T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (216, 23, 49, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-11T13:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (217, 14, NULL, 25, N'We received your approval for TB3-11. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-12T17:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (218, 16, NULL, 25, N'Match remittances to TB3-11 in USD.', DATEADD(day, @d, CAST('2026-12-12T18:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (219, 19, 50, NULL, N'Please label each carton for Design lab and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-11-28T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (220, 14, 50, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-11-28T09:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (221, 14, 50, NULL, N'Compare production lead times for TB3-12 before quoting.', DATEADD(day, @d, CAST('2026-11-28T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (222, 22, 50, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-11-28T13:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (223, 14, NULL, 26, N'We received your approval for TB3-12. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-11-29T17:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (224, 16, NULL, 26, N'Match remittances to TB3-12 in USD.', DATEADD(day, @d, CAST('2026-11-29T18:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (225, 19, 51, NULL, N'Please label each carton for Conference hall and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-11-10T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (226, 14, 51, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-11-10T09:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (227, 14, 51, NULL, N'Compare production lead times for TB3-13 before quoting.', DATEADD(day, @d, CAST('2026-11-10T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (228, 23, 51, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-11-10T13:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (229, 14, NULL, 27, N'We received your approval for TB3-13. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-11-11T17:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (230, 16, NULL, 27, N'Match remittances to TB3-13 in USD.', DATEADD(day, @d, CAST('2026-11-11T18:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (231, 19, 52, NULL, N'Please label each carton for Hotel lobby and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-10-16T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (232, 14, 52, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-10-16T09:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (233, 14, 52, NULL, N'Compare production lead times for TB3-14 before quoting.', DATEADD(day, @d, CAST('2026-10-16T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (234, 24, 52, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-10-16T13:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (235, 14, NULL, 28, N'We received your approval for TB3-14. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-10-17T17:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (236, 16, NULL, 28, N'Match remittances to TB3-14 in USD.', DATEADD(day, @d, CAST('2026-10-17T18:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (237, 19, 53, NULL, N'Please label each carton for Annex and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-12T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (238, 14, 53, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-12T09:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (239, 14, 53, NULL, N'Compare production lead times for TB3-15 before quoting.', DATEADD(day, @d, CAST('2026-12-12T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (240, 21, 53, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-12T13:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (241, 14, NULL, 29, N'We received your approval for TB3-15. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-13T17:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (242, 16, NULL, 29, N'Match remittances to TB3-15 in USD.', DATEADD(day, @d, CAST('2026-12-13T18:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (243, 19, 54, NULL, N'Please label each carton for Clubhouse and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-16T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (244, 14, 54, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-16T09:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (245, 14, 54, NULL, N'Compare production lead times for TB3-16 before quoting.', DATEADD(day, @d, CAST('2026-12-16T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (246, 22, 54, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-16T13:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (247, 14, NULL, 30, N'We received your approval for TB3-16. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-17T17:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (248, 16, NULL, 30, N'Match remittances to TB3-16 in USD.', DATEADD(day, @d, CAST('2026-12-17T18:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (249, 19, 55, NULL, N'Please label each carton for City apartment and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-09-20T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (250, 14, 55, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-09-20T09:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (251, 14, 55, NULL, N'Compare production lead times for TB3-17 before quoting.', DATEADD(day, @d, CAST('2026-09-20T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (252, 23, 55, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-09-20T13:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (253, 14, NULL, 31, N'We received your approval for TB3-17. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-09-21T17:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (254, 16, NULL, 31, N'Match remittances to TB3-17 in USD.', DATEADD(day, @d, CAST('2026-09-21T18:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (255, 19, 56, NULL, N'Please label each carton for Workspace and confirm delivery to Boston, USA.', DATEADD(day, @d, CAST('2026-12-17T05:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (256, 14, 56, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-17T09:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (257, 14, 56, NULL, N'Compare production lead times for TB3-18 before quoting.', DATEADD(day, @d, CAST('2026-12-17T10:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (258, 24, 56, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-17T13:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (259, 20, 57, NULL, N'Please label each carton for Guest house and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-20T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (260, 20, 58, NULL, N'Please label each carton for Cafe terrace and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-19T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (261, 14, 58, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-19T07:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (262, 14, 58, NULL, N'Compare production lead times for TB4-02 before quoting.', DATEADD(day, @d, CAST('2026-12-19T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (263, 20, 59, NULL, N'Please label each carton for Training centre and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-18T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (264, 14, 59, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-18T07:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (265, 14, 59, NULL, N'Compare production lead times for TB4-03 before quoting.', DATEADD(day, @d, CAST('2026-12-18T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (266, 24, 59, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-18T11:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (267, 20, 60, NULL, N'Please label each carton for Reading room and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-18T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (268, 14, 60, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-18T07:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (269, 14, 60, NULL, N'Compare production lead times for TB4-04 before quoting.', DATEADD(day, @d, CAST('2026-12-18T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (270, 24, 60, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-18T11:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (271, 20, 61, NULL, N'Please label each carton for Meeting suite and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-14T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (272, 14, 61, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-14T07:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (273, 14, 61, NULL, N'Compare production lead times for TB4-05 before quoting.', DATEADD(day, @d, CAST('2026-12-14T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (274, 24, 61, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-14T11:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (275, 20, 61, NULL, N'Please revise the quantity and send a new quotation.', DATEADD(day, @d, CAST('2026-12-15T15:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (276, 20, 62, NULL, N'Please label each carton for Library extension and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-03T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (277, 14, 62, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-03T07:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (278, 14, 62, NULL, N'Compare production lead times for TB4-06 before quoting.', DATEADD(day, @d, CAST('2026-12-03T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (279, 21, 62, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-03T11:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (280, 20, 63, NULL, N'Please label each carton for Reception and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-12T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (281, 20, 64, NULL, N'Please label each carton for Private dining and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-16T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (282, 14, 64, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-16T07:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (283, 14, 64, NULL, N'Compare production lead times for TB4-08 before quoting.', DATEADD(day, @d, CAST('2026-12-16T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (284, 24, 64, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-16T11:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (285, 14, NULL, 32, N'We received your approval for TB4-08. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-17T15:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (286, 16, NULL, 32, N'Match remittances to TB4-08 in EGP.', DATEADD(day, @d, CAST('2026-12-17T16:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (287, 20, 65, NULL, N'Please label each carton for Oak dining set and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-15T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (288, 14, 65, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-15T07:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (289, 14, 65, NULL, N'Compare production lead times for TB4-09 before quoting.', DATEADD(day, @d, CAST('2026-12-15T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (290, 24, 65, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-15T11:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (291, 14, NULL, 33, N'We received your approval for TB4-09. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-16T15:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (292, 16, NULL, 33, N'Match remittances to TB4-09 in EGP.', DATEADD(day, @d, CAST('2026-12-16T16:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (293, 20, 66, NULL, N'Please label each carton for Studio and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-15T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (294, 14, 66, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-15T07:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (295, 14, 66, NULL, N'Compare production lead times for TB4-10 before quoting.', DATEADD(day, @d, CAST('2026-12-15T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (296, 21, 66, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-15T11:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (297, 14, NULL, 34, N'We received your approval for TB4-10. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-16T15:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (298, 16, NULL, 34, N'Match remittances to TB4-10 in EGP.', DATEADD(day, @d, CAST('2026-12-16T16:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (299, 20, 67, NULL, N'Please label each carton for Showroom and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-11T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (300, 14, 67, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-11T07:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (301, 14, 67, NULL, N'Compare production lead times for TB4-11 before quoting.', DATEADD(day, @d, CAST('2026-12-11T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (302, 24, 67, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-11T11:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (303, 14, NULL, 35, N'We received your approval for TB4-11. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-12T15:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (304, 16, NULL, 35, N'Match remittances to TB4-11 in EGP.', DATEADD(day, @d, CAST('2026-12-12T16:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (305, 20, 68, NULL, N'Please label each carton for Design lab and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-11-28T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (306, 14, 68, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-11-28T07:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (307, 14, 68, NULL, N'Compare production lead times for TB4-12 before quoting.', DATEADD(day, @d, CAST('2026-11-28T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (308, 23, 68, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-11-28T11:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (309, 14, NULL, 36, N'We received your approval for TB4-12. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-11-29T15:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (310, 16, NULL, 36, N'Match remittances to TB4-12 in EGP.', DATEADD(day, @d, CAST('2026-11-29T16:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (311, 20, 69, NULL, N'Please label each carton for Conference hall and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-11-06T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (312, 14, 69, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-11-06T07:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (313, 14, 69, NULL, N'Compare production lead times for TB4-13 before quoting.', DATEADD(day, @d, CAST('2026-11-06T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (314, 24, 69, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-11-06T11:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (315, 14, NULL, 37, N'We received your approval for TB4-13. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-11-07T15:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (316, 16, NULL, 37, N'Match remittances to TB4-13 in EGP.', DATEADD(day, @d, CAST('2026-11-07T16:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (317, 20, 70, NULL, N'Please label each carton for Hotel lobby and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-10-12T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (318, 14, 70, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-10-12T07:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (319, 14, 70, NULL, N'Compare production lead times for TB4-14 before quoting.', DATEADD(day, @d, CAST('2026-10-12T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (320, 21, 70, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-10-12T11:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (321, 14, NULL, 38, N'We received your approval for TB4-14. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-10-13T15:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (322, 16, NULL, 38, N'Match remittances to TB4-14 in EGP.', DATEADD(day, @d, CAST('2026-10-13T16:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (323, 20, 71, NULL, N'Please label each carton for Annex and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-12T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (324, 14, 71, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-12T07:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (325, 14, 71, NULL, N'Compare production lead times for TB4-15 before quoting.', DATEADD(day, @d, CAST('2026-12-12T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (326, 22, 71, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-12T11:16:20.921' AS DATETIME2(3))), N'supplier', 22),
    (327, 14, NULL, 39, N'We received your approval for TB4-15. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-13T15:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (328, 16, NULL, 39, N'Match remittances to TB4-15 in EGP.', DATEADD(day, @d, CAST('2026-12-13T16:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (329, 20, 72, NULL, N'Please label each carton for Clubhouse and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-16T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (330, 14, 72, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-16T07:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (331, 14, 72, NULL, N'Compare production lead times for TB4-16 before quoting.', DATEADD(day, @d, CAST('2026-12-16T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (332, 23, 72, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-16T11:16:20.921' AS DATETIME2(3))), N'supplier', 23),
    (333, 14, NULL, 40, N'We received your approval for TB4-16. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-12-17T15:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (334, 16, NULL, 40, N'Match remittances to TB4-16 in EGP.', DATEADD(day, @d, CAST('2026-12-17T16:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (335, 20, 73, NULL, N'Please label each carton for City apartment and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-09-16T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (336, 14, 73, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-09-16T07:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (337, 14, 73, NULL, N'Compare production lead times for TB4-17 before quoting.', DATEADD(day, @d, CAST('2026-09-16T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (338, 24, 73, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-09-16T11:16:20.921' AS DATETIME2(3))), N'supplier', 24),
    (339, 14, NULL, 41, N'We received your approval for TB4-17. Please use this order number for transfers.', DATEADD(day, @d, CAST('2026-09-17T15:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (340, 16, NULL, 41, N'Match remittances to TB4-17 in EGP.', DATEADD(day, @d, CAST('2026-09-17T16:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (341, 20, 74, NULL, N'Please label each carton for Workspace and confirm delivery to Giza, Egypt.', DATEADD(day, @d, CAST('2026-12-17T03:16:20.921' AS DATETIME2(3))), N'buyer', NULL),
    (342, 14, 74, NULL, N'Please include protective packing for both lines in your offer.', DATEADD(day, @d, CAST('2026-12-17T07:16:20.921' AS DATETIME2(3))), N'supplier', 21),
    (343, 14, 74, NULL, N'Compare production lead times for TB4-18 before quoting.', DATEADD(day, @d, CAST('2026-12-17T08:16:20.921' AS DATETIME2(3))), N'internal', NULL),
    (344, 21, 74, NULL, N'We can supply both lines with corner protection in 14 production days.', DATEADD(day, @d, CAST('2026-12-17T11:16:20.921' AS DATETIME2(3))), N'supplier', 21);
SET IDENTITY_INSERT dbo.comments OFF;

COMMIT TRANSACTION;
PRINT 'Larger sample data loaded. Password for all accounts: Password123';
GO
