using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using System.Data;

namespace DBMS_Project.Pages.Account
{
    public class LoginModel : PageModel
    {
        private readonly DB _db;

        [BindProperty]
        public string Email { get; set; } = "";

        [BindProperty]
        public string Password { get; set; } = "";

        public string? ErrorMessage { get; set; }

        public LoginModel(DB db)
        {
            _db = db;
        }

        public IActionResult OnGet()
        {
            if (HttpContext.Session.GetInt32("UserId") != null)
                return RedirectToPage("/Index");

            return Page();
        }

        public IActionResult OnPost()
        {
            if (string.IsNullOrWhiteSpace(Email) || string.IsNullOrWhiteSpace(Password))
            {
                ErrorMessage = "Please enter both email and password.";
                return Page();
            }

            try
            {
                DataRow? user = _db.CheckLogin(Email, Password);
                if (user == null)
                {
                    ErrorMessage = "Invalid email or password.";
                    return Page();
                }

                // Save logged-in user info into Session
                HttpContext.Session.SetInt32("UserId", Convert.ToInt32(user["id"]));
                HttpContext.Session.SetString("UserRole", user["user_type"].ToString() ?? "");
                HttpContext.Session.SetString("UserName", $"{user["f_name"]} {user["l_name"]}");

                return RedirectToPage("/Index");
            }
            catch (Exception ex)
            {
                ErrorMessage = "Could not connect to the database: " + ex.Message;
                return Page();
            }
        }
    }
}
