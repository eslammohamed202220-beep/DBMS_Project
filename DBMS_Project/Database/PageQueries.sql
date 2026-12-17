-- TradeBridge final application queries. Reference catalogue; not a batch setup script.
-- Parameters are supplied with explicit SQL types/sizes in Data/Database.cs and the indicated service.
-- Resource/permission checks and transaction boundaries remain in the feature methods.
-- The supplied original page-query file is unchanged.

-- AccountService.cs: GetAsync
SELECT u.id,u.user_type,u.f_name,u.l_name,u.email,u.phone,u.password_hash,
                   b.country,b.city,b.street,b.postal_code,s.company_name,s.business_address,e.job_title,e.hire_date
            FROM dbo.users u
            LEFT JOIN dbo.buyers b ON b.buyer_id=u.id
            LEFT JOIN dbo.suppliers s ON s.supplier_id=u.id
            LEFT JOIN dbo.employees e ON e.emp_id=u.id
            WHERE u.id=@id;
            SELECT permission FROM dbo.employee_permissions WHERE emp_id=@id;
GO

-- AccountService.cs: AuthenticateAsync
SELECT id FROM dbo.users WHERE email=@email;
GO

-- AccountService.cs: CreateAccountAsync
INSERT dbo.users(user_type,f_name,l_name,email,phone,password_hash)
            OUTPUT INSERTED.id VALUES(@role,@first,@last,@email,@phone,@hash);
GO

-- AccountService.cs: CreateAccountAsync
INSERT dbo.buyers(buyer_id,country,city,street,postal_code) VALUES(@id,@country,@city,@street,@postal);
GO

-- AccountService.cs: CreateAccountAsync
INSERT dbo.suppliers(supplier_id,company_name,business_address) VALUES(@id,@company,@address);
GO

-- AccountService.cs: CreateAccountAsync
INSERT dbo.employees(emp_id,job_title,hire_date) VALUES(@id,@job,@hire);
GO

-- AccountService.cs: CreateAccountAsync
INSERT dbo.employee_permissions(emp_id,permission) VALUES(@id,@permission);
GO

-- AccountService.cs: CreateAccountAsync
IF NOT EXISTS(SELECT 1 FROM dbo.quotation_policy WITH(UPDLOCK,HOLDLOCK) WHERE policy_id=1) INSERT dbo.quotation_policy(policy_id,validity_days,updated_by) VALUES(1,7,@id);
GO

-- AccountService.cs: SaveProfileAsync
UPDATE dbo.users SET f_name=@first,l_name=@last,email=@email,phone=@phone WHERE id=@id;
GO

-- AccountService.cs: SaveProfileAsync
UPDATE dbo.buyers SET country=@country,city=@city,street=@street,postal_code=@postal WHERE buyer_id=@id;
GO

-- AccountService.cs: SaveProfileAsync
UPDATE dbo.suppliers SET company_name=@company,business_address=@address WHERE supplier_id=@id;
GO

-- AccountService.cs: ChangePasswordAsync
UPDATE dbo.users SET password_hash=@hash WHERE id=@id AND password_hash=@old;
GO

-- AccountService.cs: SuppliersAsync
SELECT supplier_id,company_name FROM dbo.suppliers ORDER BY company_name;
GO

-- AccountService.cs: PeopleAsync
SELECT id,f_name+' '+l_name,email,user_type FROM dbo.users ORDER BY f_name,l_name;
GO

-- AccountService.cs: SetPermissionsAsync
DELETE dbo.employee_permissions WHERE emp_id=@id;
GO

-- AccountService.cs: SetPermissionsAsync
INSERT dbo.employee_permissions(emp_id,permission) VALUES(@id,@permission);
GO

-- AccountService.cs: BootstrapAdminAsync
SELECT COUNT(*) FROM dbo.employee_permissions WHERE permission='administrator';
GO

-- CatalogueService.cs: ListAsync
SELECT p.product_id,p.name,COALESCE(p.category,''),COALESCE(p.material,''),COALESCE(p.specifications,''),
                   p.base_price,p.currency,o.offered_price,o.currency,TRY_CONVERT(int,o.lead_time),
                   CASE WHEN p.created_by=@supplier AND NOT EXISTS(SELECT 1 FROM dbo.offers x WHERE x.product_id=p.product_id AND x.supplier_id<>@supplier)
                     AND NOT EXISTS(SELECT 1 FROM dbo.order_items oi WHERE oi.product_id=p.product_id) THEN 1 ELSE 0 END
            FROM dbo.products p LEFT JOIN dbo.offers o ON o.product_id=p.product_id AND o.supplier_id=@supplier
            ORDER BY p.name;
GO

-- CatalogueService.cs: SaveProductAsync
INSERT dbo.products(name,category,material,specifications,base_price,currency,created_by) VALUES(@name,@category,@material,@spec,@price,@currency,@supplier);
GO

-- CatalogueService.cs: SaveProductAsync
UPDATE dbo.products SET name=@name,category=@category,material=@material,specifications=@spec,base_price=@price,currency=@currency
                WHERE product_id=@id AND created_by=@supplier
                  AND NOT EXISTS(SELECT 1 FROM dbo.offers WHERE product_id=@id AND supplier_id<>@supplier)
                  AND NOT EXISTS(SELECT 1 FROM dbo.order_items WHERE product_id=@id);
GO

-- CatalogueService.cs: SaveOfferAsync
UPDATE dbo.offers SET offered_price=@price,currency=@currency,lead_time=@lead WHERE product_id=@id AND supplier_id=@supplier;
            IF @@ROWCOUNT=0 INSERT dbo.offers(supplier_id,product_id,offered_price,currency,lead_time) VALUES(@supplier,@id,@price,@currency,@lead);
GO

-- CatalogueService.cs: DeleteProductAsync
DELETE dbo.products WHERE product_id=@id AND created_by=@supplier
              AND NOT EXISTS(SELECT 1 FROM dbo.offers WHERE product_id=@id)
              AND NOT EXISTS(SELECT 1 FROM dbo.order_items WHERE product_id=@id);
GO

-- CommentService.cs: ListAsync
SELECT c.comment_id,c.content,u.f_name+' '+u.l_name,c.comment_date,c.audience
            FROM dbo.comments c JOIN dbo.users u ON u.id=c.user_id
            WHERE ((@request IS NOT NULL AND c.request_id=@request) OR (@order IS NOT NULL AND c.order_id=@order))
              AND (@staff=1 OR (@buyer=1 AND c.audience='buyer') OR (@supplier IS NOT NULL AND c.audience='supplier' AND c.supplier_id=@supplier))
            ORDER BY c.comment_date,c.comment_id;
GO

-- CommentService.cs: AddAsync
SELECT COUNT(*) FROM dbo.assigned_to WHERE request_id=@request AND supplier_id=@supplier;
GO

-- CommentService.cs: AddAsync
INSERT dbo.comments(user_id,request_id,order_id,content,audience,supplier_id)
            VALUES(@user,@request,@order,@body,@audience,@supplier);
GO

-- DemoSetupService.cs: CreateAsync
SELECT COUNT(*) FROM dbo.users;
GO

-- OrderService.cs: CheckAccessAsync
SELECT request_id,buyer_id,status FROM dbo.sales_orders WITH(UPDLOCK,HOLDLOCK) WHERE order_id=@id;
GO

-- OrderService.cs: CheckAccessAsync
SELECT request_id,buyer_id,status FROM dbo.sales_orders WHERE order_id=@id;
GO

-- OrderService.cs: ListAsync
SELECT o.order_id,o.request_id,o.total_value,o.currency,o.status,
                   COALESCE((SELECT SUM(p.amount) FROM dbo.payments p WHERE p.order_id=o.order_id AND p.status='completed'),0)
            FROM dbo.sales_orders o
            WHERE (@staff=1 OR o.buyer_id=@user) AND (@status IS NULL OR o.status=@status)
              AND (@search IS NULL OR CONVERT(varchar(12),o.order_id)=@search OR CONVERT(varchar(12),o.request_id)=@search)
            ORDER BY o.order_id DESC;
GO

-- OrderService.cs: DetailsAsync
SELECT request_id,buyer_id,quotation_id,total_value,currency,status FROM dbo.sales_orders WHERE order_id=@id;
GO

-- OrderService.cs: DetailsAsync
SELECT payment_id,amount,method,payment_date,status FROM dbo.payments WHERE order_id=@id ORDER BY payment_date,payment_id;
GO

-- OrderService.cs: DetailsAsync
SELECT p.po_id,s.company_name,p.total_cost,p.currency,p.production_status FROM dbo.purchase_orders p JOIN dbo.suppliers s ON s.supplier_id=p.supplier_id WHERE p.order_id=@id;
GO

-- OrderService.cs: DetailsAsync
SELECT shipment_id FROM dbo.shipments WHERE order_id=@id;
GO

-- OrderService.cs: RecordPaymentAsync
SELECT total_value,COALESCE((SELECT SUM(amount) FROM dbo.payments WHERE order_id=@id AND status='completed'),0) FROM dbo.sales_orders WHERE order_id=@id;
GO

-- OrderService.cs: RecordPaymentAsync
INSERT dbo.payments(order_id,amount,method,payment_date,status) VALUES(@id,@amount,@method,@date,@status);
GO

-- OrderService.cs: CreatePurchaseOrderAsync
INSERT dbo.purchase_orders(order_id,supplier_id,currency,total_cost)
            SELECT o.order_id,sq.supplier_id,sq.currency,sq.price
            FROM dbo.sales_orders o JOIN dbo.quotations q ON q.quotation_id=o.quotation_id AND q.approval_status='approved'
            JOIN dbo.supplier_quotes sq ON sq.supplier_quote_id=q.supplier_quote_id AND sq.status='accepted'
            WHERE o.order_id=@id AND NOT EXISTS(SELECT 1 FROM dbo.purchase_orders WHERE order_id=@id);
GO

-- OrderService.cs: PurchaseOrdersAsync
SELECT p.po_id,p.order_id,o.request_id,s.company_name,p.total_cost,p.currency,p.production_status
            FROM dbo.purchase_orders p JOIN dbo.sales_orders o ON o.order_id=p.order_id JOIN dbo.suppliers s ON s.supplier_id=p.supplier_id
            WHERE (@staff=1 OR p.supplier_id=@user) AND (@status IS NULL OR p.production_status=@status)
              AND (@search IS NULL OR CONVERT(varchar(12),p.po_id)=@search OR s.company_name LIKE '%'+@search+'%')
            ORDER BY p.po_id DESC;
GO

-- OrderService.cs: PurchaseOrderAsync
SELECT p.po_id,p.order_id,o.request_id,s.company_name,p.total_cost,p.currency,p.production_status
            FROM dbo.purchase_orders p JOIN dbo.sales_orders o ON o.order_id=p.order_id JOIN dbo.suppliers s ON s.supplier_id=p.supplier_id
            WHERE p.po_id=@id AND (@staff=1 OR p.supplier_id=@user);
GO

-- OrderService.cs: UpdateProductionAsync
UPDATE dbo.purchase_orders SET production_status=@status WHERE po_id=@id AND (@staff=1 OR supplier_id=@user);
GO

-- ReportService.cs: ValidityDaysAsync
SELECT COALESCE((SELECT validity_days FROM dbo.quotation_policy WHERE policy_id=1),7);
GO

-- ReportService.cs: SaveValidityAsync
UPDATE dbo.quotation_policy SET validity_days=@days,updated_by=@employee,updated_at=SYSUTCDATETIME() WHERE policy_id=1;
            IF @@ROWCOUNT=0 INSERT dbo.quotation_policy(policy_id,validity_days,updated_by) VALUES(1,@days,@employee);
GO

-- ReportService.cs: LoadAsync
SELECT o.currency,SUM(o.total_value),SUM(COALESCE(p.paid,0)),SUM(o.total_value-COALESCE(p.paid,0))
            FROM dbo.sales_orders o OUTER APPLY(SELECT SUM(amount) paid FROM dbo.payments WHERE order_id=o.order_id AND status='completed') p
            WHERE o.status<>'cancelled' AND (@from IS NULL OR o.order_date>=@from) AND (@to IS NULL OR o.order_date<@to)
              AND (@orderStatus IS NULL OR o.status=@orderStatus)
            GROUP BY o.currency;
GO

-- ReportService.cs: LoadAsync
SELECT order_id,order_id,order_date,status,total_value,currency,'Request #'+CONVERT(varchar(12),request_id)
                FROM dbo.sales_orders WHERE (@from IS NULL OR order_date>=@from) AND (@to IS NULL OR order_date<@to) AND (@status IS NULL OR status=@status) ORDER BY order_date DESC;
GO

-- ReportService.cs: LoadAsync
SELECT p.payment_id,p.order_id,p.payment_date,p.status,p.amount,o.currency,p.method
                FROM dbo.payments p JOIN dbo.sales_orders o ON o.order_id=p.order_id
                WHERE (@from IS NULL OR p.payment_date>=@from) AND (@to IS NULL OR p.payment_date<@to) AND (@status IS NULL OR p.status=@status) ORDER BY p.payment_date DESC;
GO

-- ReportService.cs: LoadAsync
SELECT s.shipment_id,s.order_id,o.order_date,s.status,CAST(NULL AS decimal(10,2)),CAST(NULL AS varchar(3)),
                       CONCAT(s.carrier,' / ',s.tracking_no,' / Customs: ',COALESCE((SELECT STRING_AGG(CONCAT(c.declaration_ref,': ',c.clearance_status),'; ') FROM dbo.customs_records c WHERE c.shipment_id=s.shipment_id),'none'))
                FROM dbo.shipments s JOIN dbo.sales_orders o ON o.order_id=s.order_id
                WHERE (@from IS NULL OR o.order_date>=@from) AND (@to IS NULL OR o.order_date<@to) AND (@status IS NULL OR s.status=@status) ORDER BY s.shipment_id DESC;
GO

-- ReportService.cs: LoadAsync
SELECT s.status,COUNT(*) FROM dbo.shipments s JOIN dbo.sales_orders o ON o.order_id=s.order_id
            WHERE (@from IS NULL OR o.order_date>=@from) AND (@to IS NULL OR o.order_date<@to)
              AND (@status IS NULL OR s.status=@status) GROUP BY s.status;
GO

-- RequestService.cs: ListAsync
SELECT r.request_id,COALESCE(STRING_AGG(COALESCE(i.description,i.design,'Item')+' x'+CONVERT(varchar(12),i.quantity),'; '),'No items'),
                   COALESCE(r.deadline,r.request_date),r.status
            FROM dbo.product_requests r LEFT JOIN dbo.request_items i ON i.request_id=r.request_id
            WHERE (@staff=1 OR r.buyer_id=@buyer OR EXISTS(SELECT 1 FROM dbo.assigned_to a WHERE a.request_id=r.request_id AND a.supplier_id=@supplier))
              AND (@status IS NULL OR r.status=@status)
              AND (@search IS NULL OR CONVERT(varchar(12),r.request_id)=@search OR EXISTS(SELECT 1 FROM dbo.request_items x WHERE x.request_id=r.request_id AND (x.description LIKE '%'+@search+'%' OR x.design LIKE '%'+@search+'%')))
            GROUP BY r.request_id,r.deadline,r.request_date,r.status ORDER BY r.request_id DESC;
GO

-- RequestService.cs: CheckAccessAsync
SELECT buyer_id,status FROM dbo.product_requests WITH(UPDLOCK,HOLDLOCK) WHERE request_id=@id;
GO

-- RequestService.cs: CheckAccessAsync
SELECT buyer_id,status FROM dbo.product_requests WHERE request_id=@id;
GO

-- RequestService.cs: CheckAccessAsync
SELECT COUNT(*) FROM dbo.assigned_to WHERE request_id=@id AND supplier_id=@supplier;
GO

-- RequestService.cs: DetailsAsync
SELECT COALESCE(deadline,request_date),notes FROM dbo.product_requests WHERE request_id=@id;
GO

-- RequestService.cs: DetailsAsync
SELECT sq.supplier_quote_id,sq.supplier_id,s.company_name,sq.price,sq.currency,
                       COALESCE(sq.availability,''),COALESCE(TRY_CONVERT(int,sq.production_time),0),COALESCE(sq.created_at,r.request_date)
                FROM dbo.supplier_quotes sq JOIN dbo.suppliers s ON s.supplier_id=sq.supplier_id
                JOIN dbo.product_requests r ON r.request_id=sq.request_id
                WHERE sq.request_id=@id AND (@staff=1 OR sq.supplier_id=@supplier) ORDER BY sq.supplier_quote_id DESC;
GO

-- RequestService.cs: DetailsAsync
SELECT quotation_id,selling_price,currency,quote_date,valid_until,
                       CASE WHEN approval_status='pending' AND valid_until<=SYSUTCDATETIME() THEN 'expired' ELSE approval_status END
                FROM dbo.quotations WHERE request_id=@id ORDER BY quotation_id DESC;
GO

-- RequestService.cs: DetailsAsync
SELECT s.supplier_id,s.company_name FROM dbo.assigned_to a JOIN dbo.suppliers s ON s.supplier_id=a.supplier_id WHERE a.request_id=@id;
GO

-- RequestService.cs: LoadItemsAsync
SELECT COALESCE(i.description,i.design,'Requested item'),i.quantity,COALESCE(i.material,''),COALESCE(i.design,''),
                   COALESCE(i.length,0),COALESCE(i.width,0),COALESCE(i.height,0),COALESCE(r.dimension_unit,'unit unverified')
            FROM dbo.request_items i JOIN dbo.product_requests r ON r.request_id=i.request_id
            WHERE i.request_id=@id ORDER BY i.line_no;
GO

-- RequestService.cs: CreateAsync
INSERT dbo.product_requests(buyer_id,deadline,notes,dimension_unit) OUTPUT INSERTED.request_id VALUES(@buyer,@deadline,@notes,'mm');
GO

-- RequestService.cs: CreateAsync
INSERT dbo.request_items(request_id,line_no,description,quantity,material,design,length,width,height)
                VALUES(@id,@line,@description,@quantity,@material,@design,@length,@width,@height);
GO

-- RequestService.cs: AssignSupplierAsync
INSERT dbo.assigned_to(request_id,supplier_id,assigned_by) VALUES(@id,@supplier,@employee);
            UPDATE dbo.product_requests SET status='assigned' WHERE request_id=@id AND status='pending';
GO

-- RequestService.cs: SubmitOfferAsync
INSERT dbo.supplier_quotes(supplier_id,request_id,status,price,currency,availability,production_time)
            VALUES(@supplier,@id,'submitted',@total,@currency,@availability,@production);
GO

-- RequestService.cs: IssueQuotationAsync
SELECT currency FROM dbo.supplier_quotes WITH(UPDLOCK,HOLDLOCK) WHERE supplier_quote_id=@offer AND request_id=@id AND status='submitted';
GO

-- RequestService.cs: IssueQuotationAsync
DECLARE @now datetime2(3)=SYSUTCDATETIME(),@days int;
            SELECT @days=validity_days FROM dbo.quotation_policy WITH(HOLDLOCK) WHERE policy_id=1;
            SET @days=COALESCE(@days,7);
            INSERT dbo.quotations(request_id,supplier_quote_id,selling_price,currency,quote_date,valid_until)
            VALUES(@id,@offer,@total,@currency,@now,DATEADD(day,@days,@now));
            UPDATE dbo.product_requests SET status='quoted' WHERE request_id=@id;
GO

-- RequestService.cs: DecideAsync
SELECT q.approval_status,q.valid_until,q.currency,sq.currency,sq.status,
                   CASE WHEN EXISTS(SELECT 1 FROM dbo.sales_orders WHERE request_id=@id) THEN 1 ELSE 0 END
            FROM dbo.quotations q WITH(UPDLOCK,HOLDLOCK)
            JOIN dbo.supplier_quotes sq WITH(UPDLOCK,HOLDLOCK) ON sq.supplier_quote_id=q.supplier_quote_id AND sq.request_id=q.request_id
            JOIN dbo.assigned_to a ON a.request_id=sq.request_id AND a.supplier_id=sq.supplier_id
            WHERE q.quotation_id=@quote AND q.request_id=@id;
GO

-- RequestService.cs: DecideAsync
UPDATE dbo.quotations SET approval_status=@decision,decided_by=@buyer,decision_date=SYSUTCDATETIME()
            WHERE quotation_id=@quote AND request_id=@id AND approval_status='pending' AND valid_until>SYSUTCDATETIME();
GO

-- RequestService.cs: DecideAsync
DECLARE @created TABLE(id int);
                INSERT dbo.sales_orders(request_id,buyer_id,status,currency,total_value,quotation_id)
                OUTPUT INSERTED.order_id INTO @created
                SELECT request_id,@buyer,'processing',currency,selling_price,quotation_id
                FROM dbo.quotations WHERE quotation_id=@quote AND approval_status='approved';
                SELECT id FROM @created;
GO

-- RequestService.cs: DecideAsync
UPDATE dbo.product_requests SET status='closed' WHERE request_id=@id;
                UPDATE dbo.supplier_quotes SET status='accepted' WHERE supplier_quote_id=(SELECT supplier_quote_id FROM dbo.quotations WHERE quotation_id=@quote);
GO

-- ShipmentService.cs: CreateAsync
INSERT dbo.shipments(order_id,emp_id,carrier,tracking_no,origin,destination,est_delivery)
            OUTPUT INSERTED.shipment_id
            SELECT @order,@employee,@carrier,@tracking,@origin,@destination,@eta
            WHERE NOT EXISTS(SELECT 1 FROM dbo.shipments WHERE order_id=@order);
GO

-- ShipmentService.cs: CreateAsync
INSERT dbo.shipment_updates(shipment_id,update_no,updated_by,location,status) VALUES(@id,1,@employee,@location,'pending');
GO

-- ShipmentService.cs: CheckAccessAsync
SELECT o.buyer_id FROM dbo.shipments s WITH(UPDLOCK,HOLDLOCK) JOIN dbo.sales_orders o ON o.order_id=s.order_id WHERE s.shipment_id=@id;
GO

-- ShipmentService.cs: CheckAccessAsync
SELECT o.buyer_id FROM dbo.shipments s JOIN dbo.sales_orders o ON o.order_id=s.order_id WHERE s.shipment_id=@id;
GO

-- ShipmentService.cs: DetailsAsync
SELECT order_id,carrier,COALESCE(tracking_no,''),origin,destination,COALESCE(est_delivery,CONVERT(datetime2,'19000101')),status FROM dbo.shipments WHERE shipment_id=@id;
GO

-- ShipmentService.cs: DetailsAsync
SELECT su.update_time,COALESCE(su.location,''),su.status,u.f_name+' '+u.l_name,su.notes
            FROM dbo.shipment_updates su JOIN dbo.users u ON u.id=su.updated_by
            WHERE su.shipment_id=@id ORDER BY su.update_time,su.update_no;
GO

-- ShipmentService.cs: DetailsAsync
SELECT c.declaration_ref,COALESCE(c.direction,'unrecorded'),c.clearance_status,
                   COALESCE(c.recorded_at,c.clearance_date,CONVERT(datetime2,'19000101')),COALESCE(u.f_name+' '+u.l_name,'Legacy record')
            FROM dbo.customs_records c LEFT JOIN dbo.users u ON u.id=c.recorded_by
            WHERE c.shipment_id=@id ORDER BY c.customs_id;
GO

-- ShipmentService.cs: DetailsAsync
SELECT e.emp_id,u.f_name+' '+u.l_name FROM dbo.employees e JOIN dbo.users u ON u.id=e.emp_id WHERE EXISTS(SELECT 1 FROM dbo.employee_permissions ep WHERE ep.emp_id=e.emp_id AND ep.permission IN ('administrator','shipping')) ORDER BY u.f_name;
GO

-- ShipmentService.cs: AddEventAsync
INSERT dbo.shipment_updates(shipment_id,update_no,updated_by,update_time,location,status,notes)
            SELECT @id,COALESCE(MAX(update_no),0)+1,@employee,@time,@location,@status,@notes FROM dbo.shipment_updates WHERE shipment_id=@id;
            UPDATE dbo.shipments SET status=(SELECT TOP(1) status FROM dbo.shipment_updates WHERE shipment_id=@id ORDER BY update_time DESC,update_no DESC) WHERE shipment_id=@id;
GO

-- ShipmentService.cs: AddCustomsAsync
INSERT dbo.customs_records(shipment_id,declaration_ref,clearance_status,clearance_date,direction,recorded_by)
            VALUES(@id,@reference,@status,CASE WHEN @status='cleared' THEN SYSUTCDATETIME() ELSE NULL END,@direction,@employee);
GO

-- ShipmentService.cs: AssignEmployeeAsync
UPDATE dbo.shipments SET emp_id=@employee WHERE shipment_id=@id
              AND EXISTS(SELECT 1 FROM dbo.employee_permissions WHERE emp_id=@employee AND permission IN ('administrator','shipping'));
GO
