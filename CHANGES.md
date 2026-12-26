# Changes since the previous phase

The previous phase delivered the design and the database. This version is the complete, working application.

## Application

- Built the full web application (ASP.NET Core Razor Pages) for buyers, suppliers and employees.
- Connected every page to SQL Server through one class, `Models/DB.cs`. All queries use parameters.
- Covered the whole process: request, supplier offers, quotation, approval, sales order, purchase order, payments, production, shipping, customs, and reports.
- Added sign-up, sign-in, and access by role. Employees only see the work areas an administrator gives them.
- Steps that change several tables, such as approving a quotation, run in one transaction in C#. This replaces the stored procedures from the design phase.
- Forms check their input in the browser, and `Models/DB.cs` checks the business rules, such as payments above the balance, past deadlines and wrong statuses.
- Required text boxes that are left blank or hold only a space now show a clear message.

## Database

- `001_WebAlignment.sql` adds the columns the pages need (item descriptions, comment audience, shipment notes, customs direction) and unique indexes: one order per request, one purchase order and one shipment per order.
- `002_ContractIntegrity.sql` adds triggers that protect agreed prices, currencies and suppliers from being changed later.
- `SeedDemoData.sql` and `SeedLargeData.sql` add ready-to-use sample data: 20 accounts and 41 orders.
- `FullDatabaseSetup.sql` runs all of the above in one step.

## User interface

- Redesigned every page, with a new landing page, status tracks, size drawings for furniture, and a layout that works on phones.
