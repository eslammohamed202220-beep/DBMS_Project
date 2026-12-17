using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using System.Data;

namespace DBMS_Project.Pages.Orders
{
    public class IndexModel : PageModel
    {
        private readonly DB _db;

        [BindProperty(SupportsGet = true)] public string? Search { get; set; }
        [BindProperty(SupportsGet = true)] public string? Status { get; set; }

        public DataTable OrdersTable { get; set; } = new DataTable();
        public Dictionary<string, (decimal Sales, decimal Paid)> TotalsByCurrency { get; set; } = new();

        public IndexModel(DB db)
        {
            _db = db;
        }

        public IActionResult OnGet()
        {
            int? userId = HttpContext.Session.GetInt32("UserId");
            string role = HttpContext.Session.GetString("UserRole") ?? "";
            if (userId == null) return RedirectToPage("/Account/Login");
            if (!_db.CanViewOrders(userId.Value, role)) return RedirectToPage("/Account/AccessDenied");

            OrdersTable = _db.GetOrders(userId.Value, role, Search, Status);

            // Group totals by currency (never mix currencies)
            foreach (DataRow row in OrdersTable.Rows)
            {
                string cur = row["currency"].ToString() ?? "";
                decimal sales = Convert.ToDecimal(row["total_value"]);
                decimal paid = Convert.ToDecimal(row["paid_amount"]);

                if (!TotalsByCurrency.ContainsKey(cur))
                    TotalsByCurrency[cur] = (0, 0);

                var current = TotalsByCurrency[cur];
                TotalsByCurrency[cur] = (current.Sales + sales, current.Paid + paid);
            }

            return Page();
        }
    }
}
