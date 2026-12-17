using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using System.Data;

namespace DBMS_Project.Pages.Account
{
    public class MyAccountModel : PageModel
    {
        private readonly DB _db;

        public string UserRole { get; set; } = "";
        public string? JobTitle { get; set; }
        public DateTime? HireDate { get; set; }
        public string? ErrorMessage { get; set; }
        public string? OpenDialog { get; set; }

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

        [BindProperty] public string CurrentPassword { get; set; } = "";
        [BindProperty] public string NewPassword { get; set; } = "";
        [BindProperty] public string ConfirmNewPassword { get; set; } = "";

        public MyAccountModel(DB db)
        {
            _db = db;
        }

        private bool LoadCurrentUser(int userId)
        {
            DataRow? row = _db.GetUserById(userId);
            if (row == null) return false;

            UserRole = row["user_type"].ToString() ?? "";
            FirstName = row["f_name"].ToString() ?? "";
            LastName = row["l_name"].ToString() ?? "";
            Email = row["email"].ToString() ?? "";
            Phone = row["phone"] == DBNull.Value ? "" : row["phone"].ToString()!;
            Country = row["country"] == DBNull.Value ? "" : row["country"].ToString();
            City = row["city"] == DBNull.Value ? "" : row["city"].ToString();
            Street = row["street"] == DBNull.Value ? "" : row["street"].ToString();
            PostalCode = row["postal_code"] == DBNull.Value ? "" : row["postal_code"].ToString();
            CompanyName = row["company_name"] == DBNull.Value ? "" : row["company_name"].ToString();
            BusinessAddress = row["business_address"] == DBNull.Value ? "" : row["business_address"].ToString();
            JobTitle = row["job_title"] == DBNull.Value ? "" : row["job_title"].ToString();
            HireDate = row["hire_date"] == DBNull.Value ? null : Convert.ToDateTime(row["hire_date"]);
            return true;
        }

        public IActionResult OnGet()
        {
            int? userId = HttpContext.Session.GetInt32("UserId");
            if (userId == null) return RedirectToPage("/Account/Login");

            if (!LoadCurrentUser(userId.Value))
            {
                HttpContext.Session.Clear();
                return RedirectToPage("/Account/Login");
            }
            return Page();
        }

        public IActionResult OnPostSave()
        {
            int? userId = HttpContext.Session.GetInt32("UserId");
            if (userId == null) return RedirectToPage("/Account/Login");

            UserRole = HttpContext.Session.GetString("UserRole") ?? "";

            string? err = _db.UpdateProfile(
                userId.Value, UserRole, FirstName, LastName, Email, Phone,
                Country, City, Street, PostalCode, CompanyName, BusinessAddress);

            if (err != null)
            {
                ErrorMessage = err;
                return Page();
            }

            HttpContext.Session.SetString("UserName", $"{FirstName.Trim()} {LastName.Trim()}");
            TempData["Success"] = "Profile saved.";
            return RedirectToPage();
        }

        public IActionResult OnPostChangePassword()
        {
            int? userId = HttpContext.Session.GetInt32("UserId");
            if (userId == null) return RedirectToPage("/Account/Login");

            LoadCurrentUser(userId.Value);
            OpenDialog = "password-dialog";

            if (NewPassword != ConfirmNewPassword)
            {
                ErrorMessage = "New password and confirmation do not match.";
                return Page();
            }

            string? err = _db.ChangePassword(userId.Value, CurrentPassword, NewPassword);
            if (err != null)
            {
                ErrorMessage = err;
                return Page();
            }

            TempData["Success"] = "Password changed.";
            return RedirectToPage();
        }
    }
}
