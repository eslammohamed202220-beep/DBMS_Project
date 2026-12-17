namespace DBMS_Project.Models
{
    // Used on the "New Request" page to bind multiple item lines from the form.
    public class RequestLineInput
    {
        public string Description { get; set; } = "";
        public int Quantity { get; set; } = 1;
        public string Material { get; set; } = "";
        public string Design { get; set; } = "";
        public decimal Length { get; set; }
        public decimal Width { get; set; }
        public decimal Height { get; set; }
    }
}
