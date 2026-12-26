using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace DBMS_Project.Pages
{
    public class IndexModel : PageModel
    {
        private readonly DB _db;

        public IndexModel(DB db)
        {
            _db = db;
        }

        public IActionResult OnGet()
        {
            int? userId = HttpContext.Session.GetInt32("UserId");
            string role = HttpContext.Session.GetString("UserRole") ?? "";

            // Visitors see the landing page; signed-in users go straight to their workspace
            if (userId == null)
                return Page();

            if (role == "buyer")
                return RedirectToPage("/Orders/Index");

            if (role == "supplier")
                return RedirectToPage("/PurchaseOrders/Index");

            if (_db.HasPermission(userId.Value, "requests"))
                return RedirectToPage("/Requests/Index");

            if (_db.CanViewOrders(userId.Value, role))
                return RedirectToPage("/Orders/Index");

            if (_db.HasPermission(userId.Value, "reports"))
                return RedirectToPage("/Admin/DashboardReports");

            return RedirectToPage("/Account/MyAccount");
        }
    }
}
