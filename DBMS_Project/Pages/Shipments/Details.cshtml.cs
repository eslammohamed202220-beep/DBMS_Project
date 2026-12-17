using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using System.Data;

namespace DBMS_Project.Pages.Shipments
{
    public class DetailsModel : PageModel
    {
        private readonly DB _db;

        [BindProperty(SupportsGet = true)] public int Id { get; set; }

        public int OrderId { get; set; }
        public string Carrier { get; set; } = "";
        public string TrackingNumber { get; set; } = "";
        public string Origin { get; set; } = "";
        public string Destination { get; set; } = "";
        public DateTime? Eta { get; set; }
        public string Status { get; set; } = "";
        public bool CanManageShipping { get; set; }

        public DataTable EventsTable { get; set; } = new DataTable();
        public DataTable CustomsTable { get; set; } = new DataTable();
        public DataTable ShippingEmployeesTable { get; set; } = new DataTable();
        public string? ErrorMessage { get; set; }
        public string? OpenDialog { get; set; }

        // Tracking event form
        [BindProperty] public string EventStatus { get; set; } = "pending";
        [BindProperty] public string EventLocation { get; set; } = "";
        [BindProperty] public DateTime EventTime { get; set; } = DateTime.UtcNow;
        [BindProperty] public string? EventNotes { get; set; }

        // Customs form
        [BindProperty] public string DeclarationRef { get; set; } = "";
        [BindProperty] public string CustomsDirection { get; set; } = "export";
        [BindProperty] public string CustomsStatus { get; set; } = "pending";

        public DetailsModel(DB db)
        {
            _db = db;
        }

        private IActionResult? LoadPage(out int userId)
        {
            int? id = HttpContext.Session.GetInt32("UserId");
            string role = HttpContext.Session.GetString("UserRole") ?? "";
            if (id == null) { userId = 0; return RedirectToPage("/Account/Login"); }
            userId = id.Value;

            if (!_db.CanAccessShipment(Id, userId, role))
                return RedirectToPage("/Account/AccessDenied");

            DataRow? row = _db.GetShipmentDetails(Id);
            if (row == null) return RedirectToPage("/Account/AccessDenied");

            CanManageShipping = role == "employee" && _db.HasPermission(userId, "shipping");

            OrderId = Convert.ToInt32(row["order_id"]);
            Carrier = row["carrier"].ToString() ?? "";
            TrackingNumber = row["tracking_no"].ToString() ?? "";
            Origin = row["origin"].ToString() ?? "";
            Destination = row["destination"].ToString() ?? "";
            Eta = row["est_delivery"] == DBNull.Value ? null : Convert.ToDateTime(row["est_delivery"]);
            Status = row["status"].ToString() ?? "";

            EventsTable = _db.GetShipmentUpdates(Id);
            CustomsTable = _db.GetCustomsRecords(Id);

            if (CanManageShipping)
                ShippingEmployeesTable = _db.GetShippingEmployees();

            return null;
        }

        public IActionResult OnGet()
        {
            var deny = LoadPage(out _);
            return deny ?? Page();
        }

        public IActionResult OnPostAddEvent()
        {
            var deny = LoadPage(out int userId);
            if (deny != null) return deny;
            if (!CanManageShipping) return RedirectToPage("/Account/AccessDenied");

            string? err = _db.AddShipmentUpdate(Id, userId, EventStatus, EventLocation, EventTime, EventNotes);
            if (err != null)
            {
                ErrorMessage = err;
                OpenDialog = "tracking-dialog";
                return Page();
            }

            TempData["Success"] = "Tracking event added.";
            return RedirectToPage();
        }

        public IActionResult OnPostAddCustoms()
        {
            var deny = LoadPage(out int userId);
            if (deny != null) return deny;
            if (!CanManageShipping) return RedirectToPage("/Account/AccessDenied");

            string? err = _db.AddCustomsRecord(Id, userId, DeclarationRef, CustomsDirection, CustomsStatus);
            if (err != null)
            {
                ErrorMessage = err;
                OpenDialog = "customs-dialog";
                return Page();
            }

            TempData["Success"] = "Customs declaration recorded.";
            return RedirectToPage();
        }

        public IActionResult OnPostAssignEmployee(int employeeId)
        {
            var deny = LoadPage(out _);
            if (deny != null) return deny;
            if (!CanManageShipping) return RedirectToPage("/Account/AccessDenied");

            string? err = _db.AssignShipmentEmployee(Id, employeeId);
            if (err != null)
            {
                ErrorMessage = err;
                OpenDialog = "employee-dialog";
                return Page();
            }

            TempData["Success"] = "Shipping employee assigned.";
            return RedirectToPage();
        }
    }
}
