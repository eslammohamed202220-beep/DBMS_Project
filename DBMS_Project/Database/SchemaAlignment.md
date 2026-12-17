# Schema alignment

Reference: user-supplied 02_Database_Creation (1).sql and 03_Page_Queries (1).sql, plus the 18-page TradeBridge_Web_Design_Team.pdf. Originals are unchanged. Database named by the user: Project_206; the original creation script targets a different database, so do not run it against an existing database.

The supplied schema already stores complete-request supplier_quotes.price and quotations.selling_price. sales_orders has unique request_id and quotation_id; purchase_orders and shipments already have unique order_id. No invented unit selling prices or new order_items are needed: order displays read immutable request specifications. The application closes a request using the existing `closed` status after acceptance.

Migration 001 adds only missing application fields: request_items.description; product_requests.dimension_unit; supplier quote creation timestamp; product creator ownership; explicit comment audience/recipient; tracking notes; customs direction/author/recorded time. Legacy comments default to internal, preventing accidental disclosure. Legacy product definitions have no owner and cannot be edited through supplier screens. Legacy dimension units are unknown: they remain NULL and display as “unit unverified”; new requests explicitly use mm. No existing dimensions are converted.

Original status keys are preserved, including payment cancelled and customs pending/held/cleared/rejected. No supplier-offer expiry column exists, so offers do not get an invented expiry; company quotations use the saved global policy, default 7 days. Existing stored quotation dates are immutable. Catalogue zero values remain valid. All money fields remain decimal(10,2).

Comments policy: buyer+staff, one assigned supplier+staff, or internal staff. Suppliers never receive company quotations or competitor offers; buyers never receive supplier costs. Report-only staff have reporting access without operational access. Existing commercial amounts are never rewritten. Completed overpayments are rejected under an order-row lock. Cancelled sales orders are excluded from sales/balance summaries.

The web process uses one trusted server database identity and enforces signed-in user authorization in services. Migration supplies a separate least-scope DML role for this architecture; do not combine it with the original tradebridge_app role, whose DENY entries would override grants. The original helper procedures remain unchanged and are not relied on by the web services.

Before applying, inspect the actual schema and records using Inspect.sql and take a backup. Migration checks duplicate accepted quotations/orders/POs/shipments before adding missing uniqueness rules and aborts on conflicts. It never deletes or guesses a mapping for existing records. Application startup never creates, migrates, resets, or seeds a database.

## Live database inspection (read only, 6 December 2026)

Project_206 is older than the supplied creation script: users.user_type and sales_orders.quotation_id are absent; both quote tables still require request_line_no; order_items retains unit_price; quotation_policy and one-per-order PO/shipment keys are absent. User, sales-order, PO and shipment counts were zero. The guarded legacy upgrade refuses any existing users, requests, supplier quotations or company quotations. It makes obsolete line columns nullable, adds whole-request relationships and policy storage, and leaves unit_price untouched and unused. No prices or item mappings are guessed. Run the legacy upgrade only after backing up and verifying the database is still empty, followed by 001 and 002.
