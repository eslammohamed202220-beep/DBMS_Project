using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using System.Data;

namespace DBMS_Project.Pages.Admin
{
    public class DashboardReportsModel : PageModel
    {
        private readonly DB _db;

        [BindProperty(SupportsGet = true)] public string Mode { get; set; } = "Orders";
        [BindProperty(SupportsGet = true)] public DateTime? From { get; set; }
        [BindProperty(SupportsGet = true)] public DateTime? To { get; set; }
        [BindProperty(SupportsGet = true)] public string? Status { get; set; }
        [BindProperty] public int ValidityDays { get; set; } = 7;

        public DataTable TotalsTable { get; set; } = new DataTable();
        public DataTable RowsTable { get; set; } = new DataTable();
        public DataTable ShippingCountsTable { get; set; } = new DataTable();
        public bool IsAdmin { get; set; }
        public string? ErrorMessage { get; set; }
        public string? OpenDialog { get; set; }

        public DashboardReportsModel(DB db)
        {
            _db = db;
        }

        private void LoadReport()
        {
            if (Mode != "Orders" && Mode != "Payments" && Mode != "Shipments")
                Mode = "Orders";

            if (From.HasValue && To.HasValue && From > To)
            {
                ErrorMessage = "Start date must be before end date.";
                return;
            }

            string? orderStatusFilter = Mode == "Orders" ? Status : null;
            string? shipStatusFilter = Mode == "Shipments" ? Status : null;

            TotalsTable = _db.GetReportTotalsByCurrency(From, To, orderStatusFilter);
            RowsTable = _db.GetReportRows(Mode, From, To, Status);
            ShippingCountsTable = _db.GetShippingStatusCounts(From, To, shipStatusFilter);
            ValidityDays = _db.GetQuotationValidityDays();
        }

        public IActionResult OnGet()
        {
            int? userId = HttpContext.Session.GetInt32("UserId");
            string role = HttpContext.Session.GetString("UserRole") ?? "";
            if (userId == null) return RedirectToPage("/Account/Login");
            if (role != "employee" || !_db.HasPermission(userId.Value, "reports"))
                return RedirectToPage("/Account/AccessDenied");

            IsAdmin = _db.HasPermission(userId.Value, "administrator");
            LoadReport();
            return Page();
        }

        public IActionResult OnPostSaveValidity()
        {
            int? userId = HttpContext.Session.GetInt32("UserId");
            string role = HttpContext.Session.GetString("UserRole") ?? "";
            if (userId == null) return RedirectToPage("/Account/Login");
            if (role != "employee" || !_db.HasPermission(userId.Value, "administrator"))
                return RedirectToPage("/Account/AccessDenied");

            IsAdmin = true;
            OpenDialog = "validity-dialog";

            string? err = _db.SaveQuotationValidityDays(ValidityDays, userId.Value);
            if (err != null)
            {
                ErrorMessage = err;
                LoadReport();
                return Page();
            }

            TempData["Success"] = "Quotation validity saved. Existing expiries are unchanged.";
            return RedirectToPage();
        }
    }
}
