using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace DBMS_Project.Pages.Account
{
    public class SignupModel : PageModel
    {
        private readonly DB _db;

        [BindProperty] public string Role { get; set; } = "buyer";
        [BindProperty] public string FirstName { get; set; } = "";
        [BindProperty] public string LastName { get; set; } = "";
        [BindProperty] public string Email { get; set; } = "";
        [BindProperty] public string Phone { get; set; } = "";
        [BindProperty] public string? Country { get; set; }
        [BindProperty] public string? City { get; set; }
        [BindProperty] public string? Street { get; set; }
        [BindProperty] public string? PostalCode { get; set; }
        [BindProperty] public string? CompanyName { get; set; }
        [BindProperty] public string? BusinessAddress { get; set; }
        [BindProperty] public string Password { get; set; } = "";
        [BindProperty] public string ConfirmPassword { get; set; } = "";

        public string? ErrorMessage { get; set; }

        public SignupModel(DB db)
        {
            _db = db;
        }

        public void OnGet()
        {
        }

        public IActionResult OnPost()
        {
            if (string.IsNullOrWhiteSpace(FirstName) || string.IsNullOrWhiteSpace(LastName) || string.IsNullOrWhiteSpace(Email))
            {
                ErrorMessage = "First name, last name, and email are required.";
                return Page();
            }

            if (string.IsNullOrWhiteSpace(Password) || Password.Length < 6)
            {
                ErrorMessage = "Password must be at least 6 characters.";
                return Page();
            }

            if (Password != ConfirmPassword)
            {
                ErrorMessage = "Passwords do not match.";
                return Page();
            }

            string? err = _db.SignupUser(
                Role, FirstName, LastName, Email, Phone, Password,
                Country, City, Street, PostalCode,
                CompanyName, BusinessAddress);

            if (err != null)
            {
                ErrorMessage = err;
                return Page();
            }

            TempData["Success"] = "Account created. You can now sign in.";
            return RedirectToPage("Login");
        }
    }
}
