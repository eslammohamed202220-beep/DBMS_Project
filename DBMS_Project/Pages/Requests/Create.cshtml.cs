using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace DBMS_Project.Pages.Requests
{
    public class CreateModel : PageModel
    {
        private readonly DB _db;

        [BindProperty] public DateTime Deadline { get; set; } = DateTime.Today.AddDays(30);
        [BindProperty] public string? Notes { get; set; }
        [BindProperty] public List<RequestLineInput> Lines { get; set; } = new List<RequestLineInput> { new RequestLineInput() };

        public string? ErrorMessage { get; set; }

        public CreateModel(DB db)
        {
            _db = db;
        }

        public IActionResult OnGet()
        {
            int? userId = HttpContext.Session.GetInt32("UserId");
            string role = HttpContext.Session.GetString("UserRole") ?? "";
            if (userId == null) return RedirectToPage("/Account/Login");
            if (role != "buyer") return RedirectToPage("/Account/AccessDenied");

            return Page();
        }

        public IActionResult OnPost()
        {
            int? userId = HttpContext.Session.GetInt32("UserId");
            string role = HttpContext.Session.GetString("UserRole") ?? "";
            if (userId == null) return RedirectToPage("/Account/Login");
            if (role != "buyer") return RedirectToPage("/Account/AccessDenied");

            int requestId = _db.CreateRequest(userId.Value, Deadline, Notes, Lines, out string? error);
            if (error != null)
            {
                ErrorMessage = error;
                if (Lines.Count == 0) Lines.Add(new RequestLineInput());
                return Page();
            }

            TempData["Success"] = "Request submitted.";
            return RedirectToPage("Details", new { id = requestId });
        }
    }
}
