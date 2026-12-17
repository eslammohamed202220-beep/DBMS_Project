using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using System.Data;

namespace DBMS_Project.Pages.Admin
{
    public class PeopleModel : PageModel
    {
        private readonly DB _db;

        public DataTable PeopleTable { get; set; } = new DataTable();
        public string ProfileRole { get; set; } = "employee";
        public string? ErrorMessage { get; set; }
        public string? OpenDialog { get; set; }

        // Create Employee fields
        [BindProperty] public string EmpFirstName { get; set; } = "";
        [BindProperty] public string EmpLastName { get; set; } = "";
        [BindProperty] public string EmpEmail { get; set; } = "";
        [BindProperty] public string EmpPhone { get; set; } = "";
        [BindProperty] public string EmpPassword { get; set; } = "";
        [BindProperty] public string EmpJobTitle { get; set; } = "";
        [BindProperty] public DateTime EmpHireDate { get; set; } = DateTime.Today;
        [BindProperty] public List<string> EmpPermissions { get; set; } = new List<string>();

        // Edit Profile / Permissions fields
        [BindProperty] public int PersonId { get; set; }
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
        [BindProperty] public List<string> Permissions { get; set; } = new List<string>();

        public PeopleModel(DB db)
        {
            _db = db;
        }

        private IActionResult? CheckAdmin(out int userId)
        {
            int? id = HttpContext.Session.GetInt32("UserId");
            string role = HttpContext.Session.GetString("UserRole") ?? "";
            if (id == null) { userId = 0; return RedirectToPage("/Account/Login"); }
            if (role != "employee" || !_db.HasPermission(id.Value, "administrator"))
            {
                userId = 0;
                return RedirectToPage("/Account/AccessDenied");
            }
            userId = id.Value;
            return null;
        }

        public IActionResult OnGet(int? editPerson, int? permissionPerson)
        {
            var deny = CheckAdmin(out _);
            if (deny != null) return deny;

            PeopleTable = _db.GetAllUsers();

            if (editPerson.HasValue)
            {
                DataRow? row = _db.GetUserById(editPerson.Value);
                if (row == null) return RedirectToPage("/Account/AccessDenied");

                PersonId = Convert.ToInt32(row["id"]);
                ProfileRole = row["user_type"].ToString() ?? "";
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
                OpenDialog = "profile-dialog";
            }

            if (permissionPerson.HasValue)
            {
                DataRow? row = _db.GetUserById(permissionPerson.Value);
                if (row == null || row["user_type"].ToString() != "employee")
                    return RedirectToPage("/Account/AccessDenied");

                PersonId = Convert.ToInt32(row["id"]);
                Permissions = _db.GetUserPermissions(PersonId);
                OpenDialog = "permissions-dialog";
            }

            return Page();
        }

        public IActionResult OnPostCreateEmployee()
        {
            var deny = CheckAdmin(out _);
            if (deny != null) return deny;

            PeopleTable = _db.GetAllUsers();
            OpenDialog = "employee-dialog";

            string? err = _db.CreateEmployee(
                EmpFirstName, EmpLastName, EmpEmail, EmpPhone,
                EmpPassword, EmpJobTitle, EmpHireDate, EmpPermissions);

            if (err != null)
            {
                ErrorMessage = err;
                return Page();
            }

            TempData["Success"] = "Employee created.";
            return RedirectToPage();
        }

        public IActionResult OnPostSaveProfile()
        {
            var deny = CheckAdmin(out _);
            if (deny != null) return deny;

            PeopleTable = _db.GetAllUsers();
            OpenDialog = "profile-dialog";

            DataRow? target = _db.GetUserById(PersonId);
            ProfileRole = target?["user_type"].ToString() ?? "employee";

            string? err = _db.UpdateProfile(
                PersonId, ProfileRole, FirstName, LastName, Email, Phone,
                Country, City, Street, PostalCode, CompanyName, BusinessAddress);

            if (err != null)
            {
                ErrorMessage = err;
                return Page();
            }

            TempData["Success"] = "Profile saved.";
            return RedirectToPage();
        }

        public IActionResult OnPostSetPermissions()
        {
            var deny = CheckAdmin(out int adminId);
            if (deny != null) return deny;

            PeopleTable = _db.GetAllUsers();
            OpenDialog = "permissions-dialog";

            string? err = _db.UpdateEmployeePermissions(adminId, PersonId, Permissions);
            if (err != null)
            {
                ErrorMessage = err;
                return Page();
            }

            TempData["Success"] = "Permissions saved.";
            return RedirectToPage();
        }
    }
}
