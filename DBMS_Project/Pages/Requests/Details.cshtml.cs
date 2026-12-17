using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using System.Data;

namespace DBMS_Project.Pages.Requests
{
    public class DetailsModel : PageModel
    {
        private readonly DB _db;

        [BindProperty(SupportsGet = true)] public int Id { get; set; }

        // Display properties
        public string Status { get; set; } = "";
        public DateTime Deadline { get; set; }
        public string Notes { get; set; } = "";
        public DataTable ItemsTable { get; set; } = new DataTable();
        public DataTable OffersTable { get; set; } = new DataTable();
        public DataTable QuotationsTable { get; set; } = new DataTable();
        public DataTable AssignedSuppliersTable { get; set; } = new DataTable();
        public DataTable AllSuppliersTable { get; set; } = new DataTable();
        public DataTable CommentsTable { get; set; } = new DataTable();

        public bool IsBuyer { get; set; }
        public bool IsSupplier { get; set; }
        public bool IsRequestsStaff { get; set; }
        public string? ErrorMessage { get; set; }
        public string? OpenDialog { get; set; }

        // Offer form fields
        [BindProperty] public decimal OfferTotal { get; set; }
        [BindProperty] public string OfferCurrency { get; set; } = "EGP";
        [BindProperty] public string OfferAvailability { get; set; } = "";
        [BindProperty] public int OfferProductionDays { get; set; }

        // Quotation form fields
        [BindProperty] public int QuoteOfferId { get; set; }
        [BindProperty] public decimal QuoteTotal { get; set; }
        [BindProperty] public string QuoteCurrency { get; set; } = "EGP";

        // Comment form fields
        [BindProperty] public string CommentBody { get; set; } = "";
        [BindProperty] public string CommentAudience { get; set; } = "buyer";
        [BindProperty] public int? CommentSupplierId { get; set; }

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

            if (!_db.CanAccessRequest(Id, userId, role))
                return RedirectToPage("/Account/AccessDenied");

            DataRow? req = _db.GetRequestDetails(Id);
            if (req == null) return RedirectToPage("/Account/AccessDenied");

            IsBuyer = role == "buyer";
            IsSupplier = role == "supplier";
            IsRequestsStaff = role == "employee" && _db.HasPermission(userId, "requests");

            Status = req["status"].ToString() ?? "";
            Deadline = Convert.ToDateTime(req["deadline"]);
            Notes = req["notes"] == DBNull.Value ? "" : req["notes"].ToString()!;

            ItemsTable = _db.GetRequestItems(Id);
            CommentsTable = _db.GetComments(Id, null, userId, role);

            if (IsRequestsStaff || IsSupplier)
                OffersTable = _db.GetSupplierOffers(Id, userId, IsRequestsStaff);

            if (!IsSupplier)
                QuotationsTable = _db.GetQuotations(Id);

            if (IsRequestsStaff)
            {
                AssignedSuppliersTable = _db.GetAssignedSuppliers(Id);
                AllSuppliersTable = _db.GetAllSuppliers();
            }

            return null;
        }

        public IActionResult OnGet()
        {
            var deny = LoadPage(out _, out _);
            return deny ?? Page();
        }

        public IActionResult OnPostAssignSupplier(int supplierId)
        {
            var deny = LoadPage(out int userId, out _);
            if (deny != null) return deny;
            if (!IsRequestsStaff) return RedirectToPage("/Account/AccessDenied");

            string? err = _db.AssignSupplier(Id, supplierId, userId);
            if (err != null)
            {
                ErrorMessage = err;
                OpenDialog = "assign-dialog";
                return Page();
            }

            TempData["Success"] = "Supplier assigned.";
            return RedirectToPage();
        }

        public IActionResult OnPostSubmitOffer()
        {
            var deny = LoadPage(out int userId, out _);
            if (deny != null) return deny;
            if (!IsSupplier) return RedirectToPage("/Account/AccessDenied");

            string? err = _db.SubmitSupplierOffer(Id, userId, OfferTotal, OfferCurrency, OfferAvailability, OfferProductionDays);
            if (err != null)
            {
                ErrorMessage = err;
                OpenDialog = "offer-dialog";
                return Page();
            }

            TempData["Success"] = "Whole-request offer submitted.";
            return RedirectToPage();
        }

        public IActionResult OnPostIssueQuotation()
        {
            var deny = LoadPage(out _, out _);
            if (deny != null) return deny;
            if (!IsRequestsStaff) return RedirectToPage("/Account/AccessDenied");

            string? err = _db.IssueQuotation(Id, QuoteOfferId, QuoteTotal, QuoteCurrency);
            if (err != null)
            {
                ErrorMessage = err;
                OpenDialog = "quote-dialog";
                return Page();
            }

            TempData["Success"] = "Quotation issued.";
            return RedirectToPage();
        }

        public IActionResult OnPostDecide(int quotationId, bool approve, bool confirmed)
        {
            var deny = LoadPage(out int userId, out _);
            if (deny != null) return deny;
            if (!IsBuyer) return RedirectToPage("/Account/AccessDenied");

            if (!confirmed)
            {
                ErrorMessage = "Please check the box to confirm your quotation decision.";
                return Page();
            }

            int? orderId = _db.DecideQuotation(Id, quotationId, userId, approve, out string? err);
            if (err != null)
            {
                ErrorMessage = err;
                return Page();
            }

            if (orderId.HasValue)
            {
                TempData["Success"] = "Quotation accepted and sales order created.";
                return RedirectToPage("/Orders/Details", new { id = orderId.Value });
            }

            TempData["Success"] = "Quotation rejected.";
            return RedirectToPage();
        }

        public IActionResult OnPostComment()
        {
            var deny = LoadPage(out int userId, out string role);
            if (deny != null) return deny;

            string? err = _db.AddComment(userId, role, Id, null, CommentBody, CommentAudience, CommentSupplierId);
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
