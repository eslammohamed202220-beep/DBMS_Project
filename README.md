# TradeBridge — CIE206 DBMS Project (Simplified Lab-Style Backend)

ASP.NET Core Razor Pages + SQL Server project built using the **exact same backend & ADO.NET pattern** taught in **CIE206 Lab 7**:

- **`Program.cs`** — Registers Razor Pages, `AddSingleton<DB>()`, and `AddSession()` for simple login sessions.
- **`Models/DB.cs`** — Single, well-organized database class using `Microsoft.Data.SqlClient` (`SqlConnection`, `SqlCommand`, `cmd.Parameters.AddWithValue(...)`, `DataTable`, `ExecuteReader`, `ExecuteNonQuery`, `ExecuteScalar`, and `SqlTransaction`).
- **`Pages/*.cshtml(.cs)`** — Standard Razor Pages injecting `DB _db`, binding form inputs with `[BindProperty]`, loading SQL results into `DataTable`, and using simple synchronous `OnGet()` / `OnPost...()` handlers.

---

## Quick Setup Guide

### 1. Set Up the SQL Server Database

1. Open **SQL Server Management Studio (SSMS)** and create a database named `Project_206` (or select your existing empty database).
2. Run the scripts in `DBMS_Project/Database/` in order:
   1. `000_CreateEmpty.sql` (for a brand-new empty DB) *or* `000_UpgradeLegacyEmpty.sql` (if upgrading an older empty `Project_206`)
   2. `001_WebAlignment.sql`
   3. `002_ContractIntegrity.sql`
   4. *(Optional)* `SeedDemoData.sql` — inserts sample accounts and a full demo workflow.

### 2. Configure Your Connection String

Edit `DBMS_Project/appsettings.json` and change `Data Source` to your SQL Server name (e.g., `localhost`, `.`, `(localdb)\MSSQLLocalDB`, or your machine name):

```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Data Source=localhost; Initial Catalog=Project_206; Integrated Security=True; Trust Server Certificate=True"
  }
}
```

### 3. Run the Application

```powershell
cd DBMS_Project
dotnet run --launch-profile http
```

Then open **http://localhost:5277** in your browser.

Visitors see the landing page at `/`. Signed-in users are sent straight to the page for their role.

---

## Demo Accounts (if you ran `Database/SeedDemoData.sql`)

All demo accounts share the password: **`Password123`**

| Role | Email | Permissions |
| --- | --- | --- |
| Admin Employee | `admin@tradebridge.test` | Full administrator access |
| Staff Employee | `employee@tradebridge.test` | requests, purchasing, shipping, payments, reports |
| Buyer | `buyer@tradebridge.test` | Create requests, approve quotations, view orders & shipments |
| Supplier 1 | `supplier1@tradebridge.test` | Submit offers, manage products & purchase orders |
| Supplier 2 | `supplier2@tradebridge.test` | Submit offers, manage products & purchase orders |

---

## How the Backend Works (Quick Study Guide for Presentation)

1. **Database Connection (`Models/DB.cs`)**
   - Every SQL operation opens a `SqlConnection`, creates a `SqlCommand` with `@parameters` (`cmd.Parameters.AddWithValue(...)` to prevent SQL injection), and either loads rows into a `DataTable` (`dt.Load(cmd.ExecuteReader())`) or runs `cmd.ExecuteNonQuery()` / `cmd.ExecuteScalar()`.
   - Multi-step operations (like Signup, Create Request + Items, Approve Quotation + Create Sales Order, Create Shipment + Initial Tracking Update) use `SqlTransaction` (`tx.Commit()` / `tx.Rollback()`) so partial changes are never saved on error.
2. **Authentication & Sessions (`Pages/Account/Login.cshtml.cs`)**
   - Passwords are hashed with SHA-256 (`DB.HashPassword`).
   - On successful login, `UserId`, `UserRole`, and `UserName` are saved in `HttpContext.Session`.
   - Every protected page checks `HttpContext.Session.GetInt32("UserId")` and `_db.HasPermission(...)`.
   - Logout calls `HttpContext.Session.Clear()`.
3. **Page-to-DB Flow**
   - `OnGet()` calls `_db.Get...()` and stores the returned `DataTable` in a public property, which the `.cshtml` view loops through with `@foreach (DataRow row in Model.SomeTable.Rows)`.
   - `OnPost...()` reads `[BindProperty]` form values, calls `_db.Insert/Update/Delete...()`, shows `ErrorMessage` if an error occurred, or redirects with `TempData["Success"]` on success.

---

## How the Front End Is Organised

- **`wwwroot/css/site.css`** — The whole design system in one file (colours, type, forms, tables, landing page). Change the colours in the `:root` block at the top.
- **`wwwroot/img/`** — 3D images made for this project. The font in `wwwroot/fonts/` is Host Grotesk (SIL Open Font License).
- **`Pages/Index.cshtml`** — The landing page.
- **`Pages/Shared/`** — `_Layout` (signed-in pages), `_AuthLayout` (sign in, sign up, error), `_TopNav`, and small partials such as `_StatusTrack` and `_Items`.
- **`Ui.cs`** — Display helpers for the views (status badges, money, dates). It never touches the database.
- **`wwwroot/js/site.js`** — Dialogs, mobile menu, buyer/supplier fields, landing walkthrough and the size drawings. `request-lines.js` adds and removes request items.
