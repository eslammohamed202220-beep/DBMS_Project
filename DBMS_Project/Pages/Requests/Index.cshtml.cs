using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using System.Data;

namespace DBMS_Project.Pages.Requests
{
    public class IndexModel : PageModel
    {
        private readonly DB _db;

        [BindProperty(SupportsGet = true)] public string? Search { get; set; }
        [BindProperty(SupportsGet = true)] public string? Status { get; set; }

        public DataTable RequestsTable { get; set; } = new DataTable();
        public bool IsBuyer { get; set; }

        public IndexModel(DB db)
        {
            _db = db;
        }

        public IActionResult OnGet()
        {
            int? userId = HttpContext.Session.GetInt32("UserId");
            string role = HttpContext.Session.GetString("UserRole") ?? "";
            if (userId == null) return RedirectToPage("/Account/Login");
            if (!_db.CanViewRequests(userId.Value, role)) return RedirectToPage("/Account/AccessDenied");

            IsBuyer = role == "buyer";
            bool isStaff = role == "employee" && _db.HasPermission(userId.Value, "requests");
            RequestsTable = _db.GetRequests(userId.Value, role, isStaff, Search, Status);
            return Page();
        }
    }
}
