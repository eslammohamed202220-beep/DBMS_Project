-- ONLY for a new empty database, selected by the caller. Based on the supplied creation script.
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
