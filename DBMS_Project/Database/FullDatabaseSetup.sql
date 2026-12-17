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
