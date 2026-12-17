using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using System.Data;

namespace DBMS_Project.Pages.PurchaseOrders
{
    public class DetailsModel : PageModel
    {
        private readonly DB _db;

        [BindProperty(SupportsGet = true)] public int Id { get; set; }
        [BindProperty] public string Status { get; set; } = "pending";

        public int OrderId { get; set; }
        public int RequestId { get; set; }
        public string SupplierName { get; set; } = "";
        public decimal TotalCost { get; set; }
        public string Currency { get; set; } = "";
        public DataTable ItemsTable { get; set; } = new DataTable();
        public string? ErrorMessage { get; set; }
        public string? OpenDialog { get; set; }

        public DetailsModel(DB db)
        {
            _db = db;
        }

        private IActionResult? LoadPage(out int userId, out bool isStaff)
        {
            int? id = HttpContext.Session.GetInt32("UserId");
            string role = HttpContext.Session.GetString("UserRole") ?? "";
            if (id == null) { userId = 0; isStaff = false; return RedirectToPage("/Account/Login"); }
            userId = id.Value;

            isStaff = role == "employee" && _db.HasPermission(userId, "purchasing");
            if (role != "supplier" && !isStaff)
                return RedirectToPage("/Account/AccessDenied");

            DataRow? row = _db.GetPurchaseOrderDetails(Id, userId, isStaff);
            if (row == null) return RedirectToPage("/Account/AccessDenied");

            OrderId = Convert.ToInt32(row["order_id"]);
            RequestId = Convert.ToInt32(row["request_id"]);
            SupplierName = row["company_name"].ToString() ?? "";
            TotalCost = Convert.ToDecimal(row["total_cost"]);
            Currency = row["currency"].ToString() ?? "";
            Status = row["production_status"].ToString() ?? "pending";
            ItemsTable = _db.GetRequestItems(RequestId);

            return null;
        }

        public IActionResult OnGet()
        {
            var deny = LoadPage(out _, out _);
            return deny ?? Page();
        }

        public IActionResult OnPostUpdateProduction()
        {
            string newStatus = Status;
            var deny = LoadPage(out int userId, out bool isStaff);
            if (deny != null) return deny;

            string? err = _db.UpdateProductionStatus(Id, userId, isStaff, newStatus);
            if (err != null)
            {
                Status = newStatus;
                ErrorMessage = err;
                OpenDialog = "production-dialog";
                return Page();
            }

            TempData["Success"] = "Production status updated.";
            return RedirectToPage();
        }
    }
}
