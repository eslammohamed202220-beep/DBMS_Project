using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using System.Data;

namespace DBMS_Project.Pages.PurchaseOrders
{
    public class IndexModel : PageModel
    {
        private readonly DB _db;

        [BindProperty(SupportsGet = true)] public string? Search { get; set; }
        [BindProperty(SupportsGet = true)] public string? Status { get; set; }

        public DataTable PurchaseOrdersTable { get; set; } = new DataTable();
        public Dictionary<string, (decimal Total, int Count, int Completed)> TotalsByCurrency { get; set; } = new();

        public IndexModel(DB db)
        {
            _db = db;
        }

        public IActionResult OnGet()
        {
            int? userId = HttpContext.Session.GetInt32("UserId");
            string role = HttpContext.Session.GetString("UserRole") ?? "";
            if (userId == null) return RedirectToPage("/Account/Login");

            bool isStaff = role == "employee" && _db.HasPermission(userId.Value, "purchasing");
            if (role != "supplier" && !isStaff)
                return RedirectToPage("/Account/AccessDenied");

            PurchaseOrdersTable = _db.GetPurchaseOrders(userId.Value, isStaff, Search, Status);

            foreach (DataRow row in PurchaseOrdersTable.Rows)
            {
                string cur = row["currency"].ToString() ?? "";
                decimal cost = Convert.ToDecimal(row["total_cost"]);
                bool done = row["production_status"].ToString() == "completed";

                if (!TotalsByCurrency.ContainsKey(cur))
                    TotalsByCurrency[cur] = (0, 0, 0);

                var c = TotalsByCurrency[cur];
                TotalsByCurrency[cur] = (c.Total + cost, c.Count + 1, c.Completed + (done ? 1 : 0));
            }

            return Page();
        }
    }
}
