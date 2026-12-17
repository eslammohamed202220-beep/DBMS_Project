using DBMS_Project.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using System.Data;

namespace DBMS_Project.Pages.Products
{
    public class IndexModel : PageModel
    {
        private readonly DB _db;

        public DataTable ProductsTable { get; set; } = new DataTable();
        public string? ErrorMessage { get; set; }
        public string? OpenDialog { get; set; }

        // Product form fields
        [BindProperty] public int ProductId { get; set; }
        [BindProperty] public string ProductName { get; set; } = "";
        [BindProperty] public string Category { get; set; } = "";
        [BindProperty] public string Material { get; set; } = "";
        [BindProperty] public string Specifications { get; set; } = "";
        [BindProperty] public decimal BasePrice { get; set; }
        [BindProperty] public string BaseCurrency { get; set; } = "EGP";

        // Catalogue offer form fields
        [BindProperty] public int OfferProductId { get; set; }
        [BindProperty] public decimal OfferPrice { get; set; }
        [BindProperty] public string OfferCurrency { get; set; } = "EGP";
        [BindProperty] public int OfferLeadDays { get; set; }

        public IndexModel(DB db)
        {
            _db = db;
        }

        private IActionResult? CheckSupplier(out int supplierId)
        {
            int? id = HttpContext.Session.GetInt32("UserId");
            string role = HttpContext.Session.GetString("UserRole") ?? "";
            if (id == null) { supplierId = 0; return RedirectToPage("/Account/Login"); }
            if (role != "supplier") { supplierId = 0; return RedirectToPage("/Account/AccessDenied"); }
            supplierId = id.Value;
            return null;
        }

        public IActionResult OnGet(int? editProduct, int? offerProduct)
        {
            var deny = CheckSupplier(out int supplierId);
            if (deny != null) return deny;

            ProductsTable = _db.GetSupplierProducts(supplierId);

            if (editProduct.HasValue)
            {
                foreach (DataRow row in ProductsTable.Rows)
                {
                    if (Convert.ToInt32(row["product_id"]) == editProduct.Value && Convert.ToInt32(row["can_edit"]) == 1)
                    {
                        ProductId = editProduct.Value;
                        ProductName = row["name"].ToString() ?? "";
                        Category = row["category"].ToString() ?? "";
                        Material = row["material"].ToString() ?? "";
                        Specifications = row["specifications"].ToString() ?? "";
                        BasePrice = Convert.ToDecimal(row["base_price"]);
                        BaseCurrency = row["base_currency"].ToString() ?? "EGP";
                        OpenDialog = "product-dialog";
                        break;
                    }
                }
            }

            if (offerProduct.HasValue)
            {
                foreach (DataRow row in ProductsTable.Rows)
                {
                    if (Convert.ToInt32(row["product_id"]) == offerProduct.Value)
                    {
                        OfferProductId = offerProduct.Value;
                        OfferPrice = row["offered_price"] == DBNull.Value ? 0 : Convert.ToDecimal(row["offered_price"]);
                        OfferCurrency = row["offer_currency"] == DBNull.Value ? (row["base_currency"].ToString() ?? "EGP") : row["offer_currency"].ToString()!;
                        int.TryParse(row["lead_time"]?.ToString(), out int days);
                        OfferLeadDays = days;
                        OpenDialog = "offer-dialog";
                        break;
                    }
                }
            }

            return Page();
        }

        public IActionResult OnPostSaveProduct()
        {
            var deny = CheckSupplier(out int supplierId);
            if (deny != null) return deny;

            string? err = _db.SaveProduct(ProductId, supplierId, ProductName, Category, Material, Specifications, BasePrice, BaseCurrency);
            if (err != null)
            {
                ProductsTable = _db.GetSupplierProducts(supplierId);
                ErrorMessage = err;
                OpenDialog = "product-dialog";
                return Page();
            }

            TempData["Success"] = "Product saved.";
            return RedirectToPage();
        }

        public IActionResult OnPostSaveOffer()
        {
            var deny = CheckSupplier(out int supplierId);
            if (deny != null) return deny;

            string? err = _db.SaveCatalogueOffer(OfferProductId, supplierId, OfferPrice, OfferCurrency, OfferLeadDays);
            if (err != null)
            {
                ProductsTable = _db.GetSupplierProducts(supplierId);
                ErrorMessage = err;
                OpenDialog = "offer-dialog";
                return Page();
            }

            TempData["Success"] = "Your catalogue offer was saved.";
            return RedirectToPage();
        }

        public IActionResult OnPostDeleteProduct(int productId)
        {
            var deny = CheckSupplier(out int supplierId);
            if (deny != null) return deny;

            string? err = _db.DeleteProduct(productId, supplierId);
            if (err != null)
            {
                ProductsTable = _db.GetSupplierProducts(supplierId);
                ErrorMessage = err;
                return Page();
            }

            TempData["Success"] = "Product deleted.";
            return RedirectToPage();
        }
    }
}
