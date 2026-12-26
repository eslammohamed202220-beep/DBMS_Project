# TradeBridge - DBMS Project

ASP.NET Core Razor Pages and SQL Server application for managing buyer requests, supplier quotations, sales orders, purchase orders, payments, shipments, and reports.

## Setup

You need the .NET 10 SDK and SQL Server (any edition, including LocalDB).

### 1. Database

1. Create a new database in SQL Server Management Studio (SSMS) named `Project_206`.
2. Select `Project_206` and execute `DBMS_Project/Database/FullDatabaseSetup.sql` to create all tables, constraints, triggers, and sample data.

Alternatively, you can run the individual scripts in order:
- `000_CreateEmpty.sql`
- `001_WebAlignment.sql`
- `002_ContractIntegrity.sql`
- `SeedDemoData.sql` (5 accounts and one finished order)
- `SeedLargeData.sql` (15 more accounts and 40 more orders, so the lists and reports have real content)

### 2. Connection String

Update `DBMS_Project/appsettings.json` with your SQL Server instance name:

```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Data Source=localhost; Initial Catalog=Project_206; Integrated Security=True; Trust Server Certificate=True"
  }
}
```

### 3. Run

```powershell
cd DBMS_Project
dotnet run --launch-profile http
```

Open `http://localhost:5277`.

Visitors see the landing page at `/`. Signed-in users go straight to the page for their role.

## Sample Accounts

Password for all sample accounts: `Password123`

| Role | Email |
| --- | --- |
| Admin | `admin@tradebridge.test` |
| Employee | `employee@tradebridge.test` |
| Buyer | `buyer@tradebridge.test` |
| Supplier 1 | `supplier1@tradebridge.test` |
| Supplier 2 | `supplier2@tradebridge.test` |

These accounts belong to the larger data set and have many requests, orders and shipments:

| Role | Email |
| --- | --- |
| Admin | `admin@showcase.test` |
| Employee (all work areas) | `ops@showcase.test` |
| Employee (payments and reports) | `finance@showcase.test` |
| Buyer | `buyer@showcase.test` |
| Supplier | `supplier@showcase.test` |

## Front End

- `wwwroot/css/site.css` - the whole design in one file. Change the colours in the `:root` block at the top.
- `wwwroot/img/` - 3D images made for this project. The font in `wwwroot/fonts/` is Host Grotesk (SIL Open Font License).
- `Pages/Index.cshtml` - the landing page.
- `Pages/Shared/` - `_Layout` (signed-in pages), `_AuthLayout` (sign in, sign up, error), `_TopNav`, and small partials.
- `Ui.cs` - display helpers for the views. It never touches the database.
- `wwwroot/js/site.js` - dialogs, mobile menu, landing walkthrough and size drawings. `request-lines.js` adds and removes request items.
