using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using System.Data;

namespace DBMS_Project.Pages.Orders
{
    public class DetailsModel : PageModel
    {
        private readonly DB _db;

        [BindProperty(SupportsGet = true)] public int Id { get; set; }

        public int RequestId { get; set; }
        public int QuotationId { get; set; }
        public decimal TotalValue { get; set; }
        public string Currency { get; set; } = "";
        public string Status { get; set; } = "";
        public decimal CompletedPaid { get; set; }
        public int? ShipmentId { get; set; }
        public DataRow? PurchaseOrderRow { get; set; }

        public DataTable ItemsTable { get; set; } = new DataTable();
        public DataTable PaymentsTable { get; set; } = new DataTable();
        public DataTable CommentsTable { get; set; } = new DataTable();

        public bool IsBuyer { get; set; }
        public bool IsEmployee { get; set; }
        public bool CanManagePayments { get; set; }
        public bool CanManagePurchasing { get; set; }
        public bool CanManageShipping { get; set; }
        public string? ErrorMessage { get; set; }
        public string? OpenDialog { get; set; }

        // Payment form
        [BindProperty] public decimal PaymentAmount { get; set; }
        [BindProperty] public string PaymentMethod { get; set; } = "bank_transfer";
        [BindProperty] public DateTime PaymentDate { get; set; } = DateTime.Today;
        [BindProperty] public string PaymentStatus { get; set; } = "completed";

        // Shipment form
        [BindProperty] public string Carrier { get; set; } = "";
        [BindProperty] public string TrackingNumber { get; set; } = "";
        [BindProperty] public string Origin { get; set; } = "";
        [BindProperty] public string Destination { get; set; } = "";
        [BindProperty] public DateTime Eta { get; set; } = DateTime.Today.AddDays(14);

        // Comment form
        [BindProperty] public string CommentBody { get; set; } = "";
        [BindProperty] public string CommentAudience { get; set; } = "buyer";

        public DetailsModel(DB db)
        {
            _db = db;
        }

        private IActionResult? LoadPage(out int userId, out string role)
        {
            int? id = HttpContext.Session.GetInt32("UserId");
            role = HttpContext.Session.GetString("UserRole") ?? "";
            if (id == null) { userId = 0; return RedirectToPage("/Account/Login"); }
            userId = id.Value;

            if (!_db.CanAccessOrder(Id, userId, role))
                return RedirectToPage("/Account/AccessDenied");

            DataRow? order = _db.GetOrderDetails(Id);
            if (order == null) return RedirectToPage("/Account/AccessDenied");

            IsBuyer = role == "buyer";
            IsEmployee = role == "employee";
            CanManagePayments = IsEmployee && _db.HasPermission(userId, "payments");
            CanManagePurchasing = IsEmployee && _db.HasPermission(userId, "purchasing");
            CanManageShipping = IsEmployee && _db.HasPermission(userId, "shipping");

            RequestId = Convert.ToInt32(order["request_id"]);
            QuotationId = Convert.ToInt32(order["quotation_id"]);
            TotalValue = Convert.ToDecimal(order["total_value"]);
            Currency = order["currency"].ToString() ?? "";
            Status = order["status"].ToString() ?? "";

            ItemsTable = _db.GetRequestItems(RequestId);
            PaymentsTable = _db.GetOrderPayments(Id);

            CompletedPaid = 0;
            foreach (DataRow p in PaymentsTable.Rows)
            {
                if (p["status"].ToString() == "completed")
                    CompletedPaid += Convert.ToDecimal(p["amount"]);
            }

            if (CanManagePurchasing)
                PurchaseOrderRow = _db.GetPurchaseOrderByOrderId(Id);

            ShipmentId = _db.GetShipmentIdByOrderId(Id);
            CommentsTable = _db.GetComments(null, Id, userId, role);

            return null;
        }

        public IActionResult OnGet()
        {
            var deny = LoadPage(out _, out _);
            return deny ?? Page();
        }

        public IActionResult OnPostRecordPayment()
        {
            var deny = LoadPage(out _, out _);
            if (deny != null) return deny;
            if (!CanManagePayments) return RedirectToPage("/Account/AccessDenied");

            string? err = _db.RecordPayment(Id, PaymentAmount, PaymentMethod, PaymentDate, PaymentStatus);
            if (err != null)
            {
                ErrorMessage = err;
                OpenDialog = "payment-dialog";
                return Page();
            }

            TempData["Success"] = "Payment recorded.";
            return RedirectToPage();
        }

        public IActionResult OnPostCreatePurchaseOrder()
        {
            var deny = LoadPage(out _, out _);
            if (deny != null) return deny;
            if (!CanManagePurchasing) return RedirectToPage("/Account/AccessDenied");

            string? err = _db.CreatePurchaseOrder(Id);
            if (err != null)
            {
                ErrorMessage = err;
                return Page();
            }

            TempData["Success"] = "Purchase order created from the accepted supplier offer.";
            return RedirectToPage();
        }

        public IActionResult OnPostCreateShipment()
        {
            var deny = LoadPage(out int userId, out _);
            if (deny != null) return deny;
            if (!CanManageShipping) return RedirectToPage("/Account/AccessDenied");

            string? err = _db.CreateShipment(Id, userId, Carrier, TrackingNumber, Origin, Destination, Eta);
            if (err != null)
            {
                ErrorMessage = err;
                OpenDialog = "shipment-dialog";
                return Page();
            }

            TempData["Success"] = "Shipment created.";
            return RedirectToPage();
        }

        public IActionResult OnPostComment()
        {
            var deny = LoadPage(out int userId, out string role);
            if (deny != null) return deny;

            string? err = _db.AddComment(userId, role, null, Id, CommentBody, CommentAudience, null);
            if (err != null)
            {
                ErrorMessage = err;
                return Page();
            }

            TempData["Success"] = "Comment added.";
            return RedirectToPage();
        }
    }
}
