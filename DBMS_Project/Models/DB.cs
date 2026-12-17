using Microsoft.Data.SqlClient;
using System.Data;
using System.Security.Cryptography;
using System.Text;

namespace DBMS_Project.Models
{
    // =========================================================================
    // Simple Database Helper Class (follows the CIE206 Lab 7 ADO.NET pattern)
    // All SQL queries and database operations live here in one easy-to-read file.
    // Uses SqlConnection, SqlCommand, Parameters.AddWithValue, and DataTable.
    // =========================================================================
    public class DB
    {
        private readonly string conString;

        // Allowed values used across dropdowns and validation checks
        public static readonly string[] AllPermissions =
            { "administrator", "requests", "purchasing", "shipping", "payments", "reports" };

        public static readonly string[] ProductionStatuses =
            { "pending", "in_production", "ready", "completed", "cancelled" };

        public static readonly string[] ShipmentStatuses =
            { "pending", "in_transit", "delivered", "cancelled" };

        public static readonly string[] PaymentStatuses =
            { "pending", "completed", "failed", "cancelled" };

        public static readonly string[] CustomsStatuses =
            { "pending", "held", "cleared", "rejected" };

        public DB(IConfiguration configuration)
        {
            // Reads the connection string from appsettings.json (or uses the default below)
            conString = configuration.GetConnectionString("DefaultConnection")
                ?? "Data Source=localhost; Initial Catalog=Project_206; Integrated Security=True; Trust Server Certificate=True";
        }

        // =====================================================================
        // 1. BASIC HELPER METHODS (Same style as CIE206 Lab 7)
        // =====================================================================

        // Hashes a password with SHA-256 so we never store plain-text passwords in SQL
        public string HashPassword(string password)
        {
            byte[] bytes = SHA256.HashData(Encoding.UTF8.GetBytes(password));
            return Convert.ToHexString(bytes);
        }

        // Helper to turn empty/null strings into DBNull.Value for SQL Server
        private static object ToDbValue(string? value)
        {
            return string.IsNullOrWhiteSpace(value) ? DBNull.Value : value.Trim();
        }

        // Runs a SELECT query and returns the result as a DataTable
        public DataTable ExecuteQuery(string query, Dictionary<string, object?>? parameters = null)
        {
            DataTable dt = new DataTable();
            SqlConnection con = new SqlConnection(conString);
            try
            {
                con.Open();
                SqlCommand cmd = new SqlCommand(query, con);
                if (parameters != null)
                {
                    foreach (var p in parameters)
                    {
                        cmd.Parameters.AddWithValue(p.Key, p.Value ?? DBNull.Value);
                    }
                }
                dt.Load(cmd.ExecuteReader());
            }
            finally
            {
                con.Close();
            }
            return dt;
        }

        // Runs an INSERT, UPDATE, or DELETE query and returns number of affected rows
        public int ExecuteNonQuery(string query, Dictionary<string, object?>? parameters = null)
        {
            int rows = 0;
            SqlConnection con = new SqlConnection(conString);
            try
            {
                con.Open();
                SqlCommand cmd = new SqlCommand(query, con);
                if (parameters != null)
                {
                    foreach (var p in parameters)
                    {
                        cmd.Parameters.AddWithValue(p.Key, p.Value ?? DBNull.Value);
                    }
                }
                rows = cmd.ExecuteNonQuery();
            }
            finally
            {
                con.Close();
            }
            return rows;
        }

        // Runs a query that returns a single value (like COUNT(*) or an ID)
        public object? ExecuteScalar(string query, Dictionary<string, object?>? parameters = null)
        {
            object? result = null;
            SqlConnection con = new SqlConnection(conString);
            try
            {
                con.Open();
                SqlCommand cmd = new SqlCommand(query, con);
                if (parameters != null)
                {
                    foreach (var p in parameters)
                    {
                        cmd.Parameters.AddWithValue(p.Key, p.Value ?? DBNull.Value);
                    }
                }
                result = cmd.ExecuteScalar();
            }
            finally
            {
                con.Close();
            }
            return result;
        }

        // Turns common SQL Server error numbers into readable messages
        private static string FormatSqlError(SqlException ex)
        {
            if (ex.Number == 2601 || ex.Number == 2627)
                return "A record with this unique value (such as email, phone, tracking number, or declaration) already exists.";
            if (ex.Number == 547)
                return "This action conflicts with related records or database constraints.";
            return ex.Message;
        }

        // =====================================================================
        // 2. LOGIN, SIGNUP, PROFILE & PERMISSIONS
        // =====================================================================

        public DataRow? CheckLogin(string email, string password)
        {
            string hashed = HashPassword(password);
            string query = @"
                SELECT id, user_type, f_name, l_name, email
                FROM dbo.users
                WHERE email = @email AND password_hash = @passwordHash";

            DataTable dt = ExecuteQuery(query, new Dictionary<string, object?>
            {
                ["@email"] = email.Trim().ToLowerInvariant(),
                ["@passwordHash"] = hashed
            });

            return dt.Rows.Count > 0 ? dt.Rows[0] : null;
        }

        public DataRow? GetUserById(int userId)
        {
            string query = @"
                SELECT u.id, u.user_type, u.f_name, u.l_name, u.email, u.phone,
                       b.country, b.city, b.street, b.postal_code,
                       s.company_name, s.business_address,
                       e.job_title, e.hire_date
                FROM dbo.users u
                LEFT JOIN dbo.buyers b ON b.buyer_id = u.id
                LEFT JOIN dbo.suppliers s ON s.supplier_id = u.id
                LEFT JOIN dbo.employees e ON e.emp_id = u.id
                WHERE u.id = @id";

            DataTable dt = ExecuteQuery(query, new Dictionary<string, object?> { ["@id"] = userId });
            return dt.Rows.Count > 0 ? dt.Rows[0] : null;
        }

        public List<string> GetUserPermissions(int userId)
        {
            string query = "SELECT permission FROM dbo.employee_permissions WHERE emp_id = @id";
            DataTable dt = ExecuteQuery(query, new Dictionary<string, object?> { ["@id"] = userId });

            List<string> list = new List<string>();
            foreach (DataRow row in dt.Rows)
            {
                list.Add(row["permission"].ToString() ?? "");
            }
            return list;
        }

        public bool HasPermission(int userId, string permission)
        {
            string query = @"
                SELECT COUNT(*)
                FROM dbo.employee_permissions
                WHERE emp_id = @id AND (permission = 'administrator' OR permission = @perm)";

            object? count = ExecuteScalar(query, new Dictionary<string, object?>
            {
                ["@id"] = userId,
                ["@perm"] = permission
            });

            return Convert.ToInt32(count) > 0;
        }

        public bool CanViewRequests(int userId, string role)
        {
            return role == "buyer" || role == "supplier" || (role == "employee" && HasPermission(userId, "requests"));
        }

        public bool CanViewOrders(int userId, string role)
        {
            if (role == "buyer") return true;
            if (role != "employee") return false;
            return HasPermission(userId, "requests")
                || HasPermission(userId, "purchasing")
                || HasPermission(userId, "shipping")
                || HasPermission(userId, "payments");
        }

        public string? SignupUser(
            string role, string firstName, string lastName, string email, string phone, string password,
            string? country, string? city, string? street, string? postalCode,
            string? companyName, string? businessAddress)
        {
            if (role != "buyer" && role != "supplier")
                return "Public signup is only allowed for buyers and suppliers.";

            if (role == "buyer" && (string.IsNullOrWhiteSpace(country) || string.IsNullOrWhiteSpace(city) ||
                string.IsNullOrWhiteSpace(street) || string.IsNullOrWhiteSpace(postalCode)))
                return "Buyers must enter country, city, street, and postal code.";

            if (role == "supplier" && (string.IsNullOrWhiteSpace(companyName) || string.IsNullOrWhiteSpace(businessAddress)))
                return "Suppliers must enter company name and business address.";

            SqlConnection con = new SqlConnection(conString);
            SqlTransaction? tx = null;
            try
            {
                con.Open();
                tx = con.BeginTransaction();

                // 1) Insert into users table and get the new ID
                string userSql = @"
                    INSERT INTO dbo.users (user_type, f_name, l_name, email, phone, password_hash)
                    VALUES (@role, @fName, @lName, @email, @phone, @hash);
                    SELECT CAST(SCOPE_IDENTITY() AS INT);";

                SqlCommand userCmd = new SqlCommand(userSql, con, tx);
                userCmd.Parameters.AddWithValue("@role", role);
                userCmd.Parameters.AddWithValue("@fName", firstName.Trim());
                userCmd.Parameters.AddWithValue("@lName", lastName.Trim());
                userCmd.Parameters.AddWithValue("@email", email.Trim().ToLowerInvariant());
                userCmd.Parameters.AddWithValue("@phone", ToDbValue(phone));
                userCmd.Parameters.AddWithValue("@hash", HashPassword(password));
                int newId = Convert.ToInt32(userCmd.ExecuteScalar());

                // 2) Insert into the matching subtype table (buyers or suppliers)
                if (role == "buyer")
                {
                    string buyerSql = @"
                        INSERT INTO dbo.buyers (buyer_id, country, city, street, postal_code)
                        VALUES (@id, @country, @city, @street, @postal)";
                    SqlCommand subCmd = new SqlCommand(buyerSql, con, tx);
                    subCmd.Parameters.AddWithValue("@id", newId);
                    subCmd.Parameters.AddWithValue("@country", country!.Trim());
                    subCmd.Parameters.AddWithValue("@city", city!.Trim());
                    subCmd.Parameters.AddWithValue("@street", street!.Trim());
                    subCmd.Parameters.AddWithValue("@postal", postalCode!.Trim());
                    subCmd.ExecuteNonQuery();
                }
                else
                {
                    string supplierSql = @"
                        INSERT INTO dbo.suppliers (supplier_id, company_name, business_address)
                        VALUES (@id, @company, @address)";
                    SqlCommand subCmd = new SqlCommand(supplierSql, con, tx);
                    subCmd.Parameters.AddWithValue("@id", newId);
                    subCmd.Parameters.AddWithValue("@company", companyName!.Trim());
                    subCmd.Parameters.AddWithValue("@address", businessAddress!.Trim());
                    subCmd.ExecuteNonQuery();
                }

                tx.Commit();
                return null; // Success
            }
            catch (SqlException ex)
            {
                tx?.Rollback();
                return FormatSqlError(ex);
            }
            finally
            {
                con.Close();
            }
        }

        public string? UpdateProfile(
            int userId, string role, string firstName, string lastName, string email, string phone,
            string? country, string? city, string? street, string? postalCode,
            string? companyName, string? businessAddress)
        {
            if (role == "buyer" && (string.IsNullOrWhiteSpace(country) || string.IsNullOrWhiteSpace(city) ||
                string.IsNullOrWhiteSpace(street) || string.IsNullOrWhiteSpace(postalCode)))
                return "Buyers must provide their complete address.";

            if (role == "supplier" && (string.IsNullOrWhiteSpace(companyName) || string.IsNullOrWhiteSpace(businessAddress)))
                return "Suppliers must provide company name and business address.";

            SqlConnection con = new SqlConnection(conString);
            SqlTransaction? tx = null;
            try
            {
                con.Open();
                tx = con.BeginTransaction();

                string userSql = @"
                    UPDATE dbo.users
                    SET f_name = @fName, l_name = @lName, email = @email, phone = @phone
                    WHERE id = @id";
                SqlCommand cmd = new SqlCommand(userSql, con, tx);
                cmd.Parameters.AddWithValue("@id", userId);
                cmd.Parameters.AddWithValue("@fName", firstName.Trim());
                cmd.Parameters.AddWithValue("@lName", lastName.Trim());
                cmd.Parameters.AddWithValue("@email", email.Trim().ToLowerInvariant());
                cmd.Parameters.AddWithValue("@phone", ToDbValue(phone));
                cmd.ExecuteNonQuery();

                if (role == "buyer")
                {
                    string buyerSql = @"
                        UPDATE dbo.buyers
                        SET country = @country, city = @city, street = @street, postal_code = @postal
                        WHERE buyer_id = @id";
                    SqlCommand subCmd = new SqlCommand(buyerSql, con, tx);
                    subCmd.Parameters.AddWithValue("@id", userId);
                    subCmd.Parameters.AddWithValue("@country", country!.Trim());
                    subCmd.Parameters.AddWithValue("@city", city!.Trim());
                    subCmd.Parameters.AddWithValue("@street", street!.Trim());
                    subCmd.Parameters.AddWithValue("@postal", postalCode!.Trim());
                    subCmd.ExecuteNonQuery();
                }
                else if (role == "supplier")
                {
                    string supSql = @"
                        UPDATE dbo.suppliers
                        SET company_name = @company, business_address = @address
                        WHERE supplier_id = @id";
                    SqlCommand subCmd = new SqlCommand(supSql, con, tx);
                    subCmd.Parameters.AddWithValue("@id", userId);
                    subCmd.Parameters.AddWithValue("@company", companyName!.Trim());
                    subCmd.Parameters.AddWithValue("@address", businessAddress!.Trim());
                    subCmd.ExecuteNonQuery();
                }

                tx.Commit();
                return null;
            }
            catch (SqlException ex)
            {
                tx?.Rollback();
                return FormatSqlError(ex);
            }
            finally
            {
                con.Close();
            }
        }

        public string? ChangePassword(int userId, string currentPassword, string newPassword)
        {
            if (newPassword.Length < 6)
                return "New password must be at least 6 characters long.";

            string oldHash = HashPassword(currentPassword);
            string newHash = HashPassword(newPassword);

            string query = @"
                UPDATE dbo.users
                SET password_hash = @newHash
                WHERE id = @id AND password_hash = @oldHash";

            int updated = ExecuteNonQuery(query, new Dictionary<string, object?>
            {
                ["@id"] = userId,
                ["@oldHash"] = oldHash,
                ["@newHash"] = newHash
            });

            return updated == 1 ? null : "Current password is incorrect.";
        }

        // =====================================================================
        // 3. ADMIN: PEOPLE & PERMISSIONS
        // =====================================================================

        public DataTable GetAllUsers()
        {
            string query = @"
                SELECT id, f_name + ' ' + l_name AS full_name, email, user_type
                FROM dbo.users
                ORDER BY f_name, l_name";
            return ExecuteQuery(query);
        }

        public string? CreateEmployee(
            string firstName, string lastName, string email, string phone, string password,
            string jobTitle, DateTime hireDate, List<string> permissions)
        {
            if (hireDate.Date > DateTime.Today)
                return "Hire date cannot be in the future.";

            if (password.Length < 6)
                return "Password must be at least 6 characters long.";

            foreach (string p in permissions)
            {
                if (!AllPermissions.Contains(p))
                    return "Invalid permission selected.";
            }

            SqlConnection con = new SqlConnection(conString);
            SqlTransaction? tx = null;
            try
            {
                con.Open();
                tx = con.BeginTransaction();

                string userSql = @"
                    INSERT INTO dbo.users (user_type, f_name, l_name, email, phone, password_hash)
                    VALUES ('employee', @fName, @lName, @email, @phone, @hash);
                    SELECT CAST(SCOPE_IDENTITY() AS INT);";
                SqlCommand userCmd = new SqlCommand(userSql, con, tx);
                userCmd.Parameters.AddWithValue("@fName", firstName.Trim());
                userCmd.Parameters.AddWithValue("@lName", lastName.Trim());
                userCmd.Parameters.AddWithValue("@email", email.Trim().ToLowerInvariant());
                userCmd.Parameters.AddWithValue("@phone", ToDbValue(phone));
                userCmd.Parameters.AddWithValue("@hash", HashPassword(password));
                int empId = Convert.ToInt32(userCmd.ExecuteScalar());

                string empSql = @"
                    INSERT INTO dbo.employees (emp_id, job_title, hire_date)
                    VALUES (@id, @jobTitle, @hireDate)";
                SqlCommand empCmd = new SqlCommand(empSql, con, tx);
                empCmd.Parameters.AddWithValue("@id", empId);
                empCmd.Parameters.AddWithValue("@jobTitle", jobTitle.Trim());
                empCmd.Parameters.AddWithValue("@hireDate", hireDate.Date);
                empCmd.ExecuteNonQuery();

                foreach (string perm in permissions.Distinct())
                {
                    string permSql = "INSERT INTO dbo.employee_permissions (emp_id, permission) VALUES (@id, @perm)";
                    SqlCommand permCmd = new SqlCommand(permSql, con, tx);
                    permCmd.Parameters.AddWithValue("@id", empId);
                    permCmd.Parameters.AddWithValue("@perm", perm);
                    permCmd.ExecuteNonQuery();
                }

                // Make sure quotation_policy has a default row if this is an admin
                if (permissions.Contains("administrator"))
                {
                    string policySql = @"
                        IF NOT EXISTS (SELECT 1 FROM dbo.quotation_policy WHERE policy_id = 1)
                            INSERT INTO dbo.quotation_policy (policy_id, validity_days, updated_by)
                            VALUES (1, 7, @id)";
                    SqlCommand policyCmd = new SqlCommand(policySql, con, tx);
                    policyCmd.Parameters.AddWithValue("@id", empId);
                    policyCmd.ExecuteNonQuery();
                }

                tx.Commit();
                return null;
            }
            catch (SqlException ex)
            {
                tx?.Rollback();
                return FormatSqlError(ex);
            }
            finally
            {
                con.Close();
            }
        }

        public string? UpdateEmployeePermissions(int currentAdminId, int employeeId, List<string> permissions)
        {
            if (employeeId == currentAdminId)
                return "Another administrator must change your own permissions.";

            foreach (string p in permissions)
            {
                if (!AllPermissions.Contains(p))
                    return "Invalid permission selected.";
            }

            DataRow? user = GetUserById(employeeId);
            if (user == null || user["user_type"].ToString() != "employee")
                return "Only employees can have permissions.";

            SqlConnection con = new SqlConnection(conString);
            SqlTransaction? tx = null;
            try
            {
                con.Open();
                tx = con.BeginTransaction();

                SqlCommand delCmd = new SqlCommand("DELETE FROM dbo.employee_permissions WHERE emp_id = @id", con, tx);
                delCmd.Parameters.AddWithValue("@id", employeeId);
                delCmd.ExecuteNonQuery();

                foreach (string perm in permissions.Distinct())
                {
                    SqlCommand insCmd = new SqlCommand(
                        "INSERT INTO dbo.employee_permissions (emp_id, permission) VALUES (@id, @perm)", con, tx);
                    insCmd.Parameters.AddWithValue("@id", employeeId);
                    insCmd.Parameters.AddWithValue("@perm", perm);
                    insCmd.ExecuteNonQuery();
                }

                tx.Commit();
                return null;
            }
            catch (SqlException ex)
            {
                tx?.Rollback();
                return FormatSqlError(ex);
            }
            finally
            {
                con.Close();
            }
        }

        // =====================================================================
        // 4. REQUESTS, SUPPLIER OFFERS & QUOTATIONS
        // =====================================================================

        public DataTable GetRequests(int userId, string role, bool isStaff, string? search, string? status)
        {
            string query = @"
                SELECT r.request_id,
                       COALESCE(STRING_AGG(COALESCE(i.description, i.design, 'Item') + ' x' + CONVERT(varchar(12), i.quantity), '; '), 'No items') AS items_summary,
                       COALESCE(r.deadline, r.request_date) AS deadline,
                       r.status
                FROM dbo.product_requests r
                LEFT JOIN dbo.request_items i ON i.request_id = r.request_id
                WHERE (@isStaff = 1
                       OR r.buyer_id = @buyerId
                       OR EXISTS (SELECT 1 FROM dbo.assigned_to a WHERE a.request_id = r.request_id AND a.supplier_id = @supplierId))
                  AND (@status IS NULL OR r.status = @status)
                  AND (@search IS NULL
                       OR CONVERT(varchar(12), r.request_id) = @search
                       OR EXISTS (SELECT 1 FROM dbo.request_items x
                                  WHERE x.request_id = r.request_id
                                    AND (x.description LIKE '%' + @search + '%' OR x.design LIKE '%' + @search + '%')))
                GROUP BY r.request_id, r.deadline, r.request_date, r.status
                ORDER BY r.request_id DESC";

            return ExecuteQuery(query, new Dictionary<string, object?>
            {
                ["@isStaff"] = isStaff ? 1 : 0,
                ["@buyerId"] = role == "buyer" ? userId : 0,
                ["@supplierId"] = role == "supplier" ? userId : 0,
                ["@status"] = string.IsNullOrWhiteSpace(status) ? DBNull.Value : status.Trim(),
                ["@search"] = string.IsNullOrWhiteSpace(search) ? DBNull.Value : search.Trim()
            });
        }

        public bool CanAccessRequest(int requestId, int userId, string role)
        {
            if (role == "employee" && HasPermission(userId, "requests"))
                return true;

            if (role == "buyer")
            {
                object? count = ExecuteScalar(
                    "SELECT COUNT(*) FROM dbo.product_requests WHERE request_id = @reqId AND buyer_id = @userId",
                    new Dictionary<string, object?> { ["@reqId"] = requestId, ["@userId"] = userId });
                return Convert.ToInt32(count) > 0;
            }

            if (role == "supplier")
            {
                object? count = ExecuteScalar(
                    "SELECT COUNT(*) FROM dbo.assigned_to WHERE request_id = @reqId AND supplier_id = @userId",
                    new Dictionary<string, object?> { ["@reqId"] = requestId, ["@userId"] = userId });
                return Convert.ToInt32(count) > 0;
            }

            return false;
        }

        public DataRow? GetRequestDetails(int requestId)
        {
            string query = @"
                SELECT request_id, buyer_id, status, COALESCE(deadline, request_date) AS deadline, notes
                FROM dbo.product_requests
                WHERE request_id = @id";

            DataTable dt = ExecuteQuery(query, new Dictionary<string, object?> { ["@id"] = requestId });
            return dt.Rows.Count > 0 ? dt.Rows[0] : null;
        }

        public DataTable GetRequestItems(int requestId)
        {
            string query = @"
                SELECT COALESCE(i.description, i.design, 'Requested item') AS description,
                       i.quantity,
                       COALESCE(i.material, '') AS material,
                       COALESCE(i.design, '') AS design,
                       COALESCE(i.length, 0) AS length,
                       COALESCE(i.width, 0) AS width,
                       COALESCE(i.height, 0) AS height,
                       COALESCE(r.dimension_unit, 'unit unverified') AS dimension_unit
                FROM dbo.request_items i
                JOIN dbo.product_requests r ON r.request_id = i.request_id
                WHERE i.request_id = @id
                ORDER BY i.line_no";

            return ExecuteQuery(query, new Dictionary<string, object?> { ["@id"] = requestId });
        }

        public DataTable GetAllSuppliers()
        {
            return ExecuteQuery("SELECT supplier_id, company_name FROM dbo.suppliers ORDER BY company_name");
        }

        public DataTable GetAssignedSuppliers(int requestId)
        {
            string query = @"
                SELECT s.supplier_id, s.company_name
                FROM dbo.assigned_to a
                JOIN dbo.suppliers s ON s.supplier_id = a.supplier_id
                WHERE a.request_id = @id
                ORDER BY s.company_name";

            return ExecuteQuery(query, new Dictionary<string, object?> { ["@id"] = requestId });
        }

        public DataTable GetSupplierOffers(int requestId, int userId, bool isStaff)
        {
            // Suppliers only see their own offers; staff see all offers for this request
            string query = @"
                SELECT sq.supplier_quote_id, sq.supplier_id, s.company_name,
                       sq.price, sq.currency, COALESCE(sq.availability, '') AS availability,
                       COALESCE(sq.production_time, '0') AS production_time
                FROM dbo.supplier_quotes sq
                JOIN dbo.suppliers s ON s.supplier_id = sq.supplier_id
                WHERE sq.request_id = @reqId AND (@isStaff = 1 OR sq.supplier_id = @userId)
                ORDER BY sq.supplier_quote_id DESC";

            return ExecuteQuery(query, new Dictionary<string, object?>
            {
                ["@reqId"] = requestId,
                ["@isStaff"] = isStaff ? 1 : 0,
                ["@userId"] = userId
            });
        }

        public DataTable GetQuotations(int requestId)
        {
            string query = @"
                SELECT quotation_id, selling_price, currency, quote_date, valid_until,
                       CASE
                           WHEN approval_status = 'pending' AND valid_until <= SYSUTCDATETIME() THEN 'expired'
                           ELSE approval_status
                       END AS status
                FROM dbo.quotations
                WHERE request_id = @reqId
                ORDER BY quotation_id DESC";

            return ExecuteQuery(query, new Dictionary<string, object?> { ["@reqId"] = requestId });
        }

        public int CreateRequest(int buyerId, DateTime deadline, string? notes, List<RequestLineInput> lines, out string? error)
        {
            error = null;
            if (deadline.Date <= DateTime.Today)
            {
                error = "Deadline must be after today.";
                return 0;
            }
            if (lines == null || lines.Count == 0)
            {
                error = "Please add at least one item line.";
                return 0;
            }
            foreach (var line in lines)
            {
                if (string.IsNullOrWhiteSpace(line.Description) || line.Quantity <= 0 ||
                    line.Length <= 0 || line.Width <= 0 || line.Height <= 0)
                {
                    error = "Each item must have a description, positive quantity, and positive dimensions.";
                    return 0;
                }
            }

            SqlConnection con = new SqlConnection(conString);
            SqlTransaction? tx = null;
            try
            {
                con.Open();
                tx = con.BeginTransaction();

                string reqSql = @"
                    INSERT INTO dbo.product_requests (buyer_id, deadline, notes, dimension_unit)
                    VALUES (@buyerId, @deadline, @notes, 'mm');
                    SELECT CAST(SCOPE_IDENTITY() AS INT);";
                SqlCommand reqCmd = new SqlCommand(reqSql, con, tx);
                reqCmd.Parameters.AddWithValue("@buyerId", buyerId);
                reqCmd.Parameters.AddWithValue("@deadline", deadline);
                reqCmd.Parameters.AddWithValue("@notes", ToDbValue(notes));
                int requestId = Convert.ToInt32(reqCmd.ExecuteScalar());

                for (int i = 0; i < lines.Count; i++)
                {
                    var line = lines[i];
                    string itemSql = @"
                        INSERT INTO dbo.request_items (request_id, line_no, description, quantity, material, design, length, width, height)
                        VALUES (@reqId, @lineNo, @desc, @qty, @material, @design, @len, @wid, @hgt)";
                    SqlCommand itemCmd = new SqlCommand(itemSql, con, tx);
                    itemCmd.Parameters.AddWithValue("@reqId", requestId);
                    itemCmd.Parameters.AddWithValue("@lineNo", i + 1);
                    itemCmd.Parameters.AddWithValue("@desc", line.Description.Trim());
                    itemCmd.Parameters.AddWithValue("@qty", line.Quantity);
                    itemCmd.Parameters.AddWithValue("@material", ToDbValue(line.Material));
                    itemCmd.Parameters.AddWithValue("@design", ToDbValue(line.Design));
                    itemCmd.Parameters.AddWithValue("@len", line.Length);
                    itemCmd.Parameters.AddWithValue("@wid", line.Width);
                    itemCmd.Parameters.AddWithValue("@hgt", line.Height);
                    itemCmd.ExecuteNonQuery();
                }

                tx.Commit();
                return requestId;
            }
            catch (SqlException ex)
            {
                tx?.Rollback();
                error = FormatSqlError(ex);
                return 0;
            }
            finally
            {
                con.Close();
            }
        }

        public string? AssignSupplier(int requestId, int supplierId, int empId)
        {
            DataRow? req = GetRequestDetails(requestId);
            if (req == null) return "Request not found.";
            string status = req["status"].ToString() ?? "";
            if (status == "closed" || status == "cancelled")
                return "This request is already closed or cancelled.";

            SqlConnection con = new SqlConnection(conString);
            SqlTransaction? tx = null;
            try
            {
                con.Open();
                tx = con.BeginTransaction();

                SqlCommand cmd1 = new SqlCommand(
                    "INSERT INTO dbo.assigned_to (request_id, supplier_id, assigned_by) VALUES (@reqId, @supId, @empId)", con, tx);
                cmd1.Parameters.AddWithValue("@reqId", requestId);
                cmd1.Parameters.AddWithValue("@supId", supplierId);
                cmd1.Parameters.AddWithValue("@empId", empId);
                cmd1.ExecuteNonQuery();

                SqlCommand cmd2 = new SqlCommand(
                    "UPDATE dbo.product_requests SET status = 'assigned' WHERE request_id = @reqId AND status = 'pending'", con, tx);
                cmd2.Parameters.AddWithValue("@reqId", requestId);
                cmd2.ExecuteNonQuery();

                tx.Commit();
                return null;
            }
            catch (SqlException ex)
            {
                tx?.Rollback();
                return FormatSqlError(ex);
            }
            finally
            {
                con.Close();
            }
        }

        public string? SubmitSupplierOffer(int requestId, int supplierId, decimal total, string currency, string availability, int productionDays)
        {
            if (total < 0) return "Total price cannot be negative.";
            if (string.IsNullOrWhiteSpace(currency) || currency.Trim().Length != 3)
                return "Currency must be a 3-letter code (e.g., EGP, USD).";

            DataRow? req = GetRequestDetails(requestId);
            if (req == null) return "Request not found.";
            string status = req["status"].ToString() ?? "";
            if (status == "closed" || status == "cancelled")
                return "This request is closed.";

            try
            {
                string sql = @"
                    INSERT INTO dbo.supplier_quotes (supplier_id, request_id, status, price, currency, availability, production_time)
                    VALUES (@supId, @reqId, 'submitted', @price, @currency, @avail, @days)";

                ExecuteNonQuery(sql, new Dictionary<string, object?>
                {
                    ["@supId"] = supplierId,
                    ["@reqId"] = requestId,
                    ["@price"] = total,
                    ["@currency"] = currency.Trim().ToUpperInvariant(),
                    ["@avail"] = availability.Trim(),
                    ["@days"] = productionDays.ToString()
                });
                return null;
            }
            catch (SqlException ex)
            {
                return FormatSqlError(ex);
            }
        }

        public string? IssueQuotation(int requestId, int supplierQuoteId, decimal sellingPrice, string currency)
        {
            if (sellingPrice < 0) return "Selling total cannot be negative.";
            string cleanCurrency = currency.Trim().ToUpperInvariant();

            DataRow? req = GetRequestDetails(requestId);
            if (req == null) return "Request not found.";
            string reqStatus = req["status"].ToString() ?? "";
            if (reqStatus == "closed" || reqStatus == "cancelled")
                return "This request is closed.";

            // Make sure the chosen supplier offer belongs to this request and has the same currency
            object? offerCurrency = ExecuteScalar(
                "SELECT currency FROM dbo.supplier_quotes WHERE supplier_quote_id = @sqId AND request_id = @reqId AND status = 'submitted'",
                new Dictionary<string, object?> { ["@sqId"] = supplierQuoteId, ["@reqId"] = requestId });

            if (offerCurrency == null || offerCurrency.ToString() != cleanCurrency)
                return "Choose a submitted supplier offer for this request with matching currency.";

            int validityDays = GetQuotationValidityDays();

            SqlConnection con = new SqlConnection(conString);
            SqlTransaction? tx = null;
            try
            {
                con.Open();
                tx = con.BeginTransaction();

                string insertSql = @"
                    DECLARE @now DATETIME2(3) = SYSUTCDATETIME();
                    INSERT INTO dbo.quotations (request_id, supplier_quote_id, selling_price, currency, quote_date, valid_until)
                    VALUES (@reqId, @sqId, @price, @currency, @now, DATEADD(day, @days, @now))";
                SqlCommand cmd1 = new SqlCommand(insertSql, con, tx);
                cmd1.Parameters.AddWithValue("@reqId", requestId);
                cmd1.Parameters.AddWithValue("@sqId", supplierQuoteId);
                cmd1.Parameters.AddWithValue("@price", sellingPrice);
                cmd1.Parameters.AddWithValue("@currency", cleanCurrency);
                cmd1.Parameters.AddWithValue("@days", validityDays);
                cmd1.ExecuteNonQuery();

                SqlCommand cmd2 = new SqlCommand(
                    "UPDATE dbo.product_requests SET status = 'quoted' WHERE request_id = @reqId", con, tx);
                cmd2.Parameters.AddWithValue("@reqId", requestId);
                cmd2.ExecuteNonQuery();

                tx.Commit();
                return null;
            }
            catch (SqlException ex)
            {
                tx?.Rollback();
                return FormatSqlError(ex);
            }
            finally
            {
                con.Close();
            }
        }

        public int? DecideQuotation(int requestId, int quotationId, int buyerId, bool approve, out string? error)
        {
            error = null;
            SqlConnection con = new SqlConnection(conString);
            SqlTransaction? tx = null;
            try
            {
                con.Open();
                tx = con.BeginTransaction();

                // 1) Update quotation decision (only if still pending and not expired)
                string updateQuoteSql = @"
                    UPDATE dbo.quotations
                    SET approval_status = @decision,
                        decided_by = @buyerId,
                        decision_date = SYSUTCDATETIME()
                    WHERE quotation_id = @qId
                      AND request_id = @reqId
                      AND approval_status = 'pending'
                      AND valid_until > SYSUTCDATETIME()";

                SqlCommand qCmd = new SqlCommand(updateQuoteSql, con, tx);
                qCmd.Parameters.AddWithValue("@decision", approve ? "approved" : "rejected");
                qCmd.Parameters.AddWithValue("@buyerId", buyerId);
                qCmd.Parameters.AddWithValue("@qId", quotationId);
                qCmd.Parameters.AddWithValue("@reqId", requestId);

                if (qCmd.ExecuteNonQuery() != 1)
                {
                    tx.Rollback();
                    error = "This quotation is no longer pending or has already expired.";
                    return null;
                }

                int? newOrderId = null;
                if (approve)
                {
                    // 2) Create the sales order from the approved quotation
                    string orderSql = @"
                        INSERT INTO dbo.sales_orders (request_id, buyer_id, status, currency, total_value, quotation_id)
                        SELECT request_id, @buyerId, 'processing', currency, selling_price, quotation_id
                        FROM dbo.quotations
                        WHERE quotation_id = @qId AND approval_status = 'approved';
                        SELECT CAST(SCOPE_IDENTITY() AS INT);";

                    SqlCommand oCmd = new SqlCommand(orderSql, con, tx);
                    oCmd.Parameters.AddWithValue("@buyerId", buyerId);
                    oCmd.Parameters.AddWithValue("@qId", quotationId);
                    newOrderId = Convert.ToInt32(oCmd.ExecuteScalar());

                    // 3) Close the request and mark the selected supplier offer as accepted
                    SqlCommand closeReqCmd = new SqlCommand(
                        "UPDATE dbo.product_requests SET status = 'closed' WHERE request_id = @reqId", con, tx);
                    closeReqCmd.Parameters.AddWithValue("@reqId", requestId);
                    closeReqCmd.ExecuteNonQuery();

                    SqlCommand acceptOfferCmd = new SqlCommand(@"
                        UPDATE dbo.supplier_quotes
                        SET status = 'accepted'
                        WHERE supplier_quote_id = (SELECT supplier_quote_id FROM dbo.quotations WHERE quotation_id = @qId)", con, tx);
                    acceptOfferCmd.Parameters.AddWithValue("@qId", quotationId);
                    acceptOfferCmd.ExecuteNonQuery();
                }

                tx.Commit();
                return newOrderId;
            }
            catch (SqlException ex)
            {
                tx?.Rollback();
                error = FormatSqlError(ex);
                return null;
            }
            finally
            {
                con.Close();
            }
        }

        // =====================================================================
        // 5. ORDERS & PAYMENTS
        // =====================================================================

        public DataTable GetOrders(int userId, string role, string? search, string? status)
        {
            string query = @"
                SELECT o.order_id, o.request_id, o.total_value, o.currency, o.status,
                       COALESCE((SELECT SUM(p.amount) FROM dbo.payments p WHERE p.order_id = o.order_id AND p.status = 'completed'), 0) AS paid_amount
                FROM dbo.sales_orders o
                WHERE (@isStaff = 1 OR o.buyer_id = @userId)
                  AND (@status IS NULL OR o.status = @status)
                  AND (@search IS NULL OR CONVERT(varchar(12), o.order_id) = @search OR CONVERT(varchar(12), o.request_id) = @search)
                ORDER BY o.order_id DESC";

            return ExecuteQuery(query, new Dictionary<string, object?>
            {
                ["@isStaff"] = role == "employee" ? 1 : 0,
                ["@userId"] = userId,
                ["@status"] = string.IsNullOrWhiteSpace(status) ? DBNull.Value : status.Trim(),
                ["@search"] = string.IsNullOrWhiteSpace(search) ? DBNull.Value : search.Trim()
            });
        }

        public bool CanAccessOrder(int orderId, int userId, string role)
        {
            if (role == "employee" && CanViewOrders(userId, role))
                return true;

            if (role == "buyer")
            {
                object? count = ExecuteScalar(
                    "SELECT COUNT(*) FROM dbo.sales_orders WHERE order_id = @id AND buyer_id = @userId",
                    new Dictionary<string, object?> { ["@id"] = orderId, ["@userId"] = userId });
                return Convert.ToInt32(count) > 0;
            }

            return false;
        }

        public DataRow? GetOrderDetails(int orderId)
        {
            string query = @"
                SELECT order_id, request_id, buyer_id, quotation_id, total_value, currency, status
                FROM dbo.sales_orders
                WHERE order_id = @id";

            DataTable dt = ExecuteQuery(query, new Dictionary<string, object?> { ["@id"] = orderId });
            return dt.Rows.Count > 0 ? dt.Rows[0] : null;
        }

        public DataTable GetOrderPayments(int orderId)
        {
            string query = @"
                SELECT payment_id, amount, method, payment_date, status
                FROM dbo.payments
                WHERE order_id = @id
                ORDER BY payment_date, payment_id";

            return ExecuteQuery(query, new Dictionary<string, object?> { ["@id"] = orderId });
        }

        public string? RecordPayment(int orderId, decimal amount, string method, DateTime paidAt, string status)
        {
            if (amount <= 0) return "Payment amount must be greater than zero.";
            if (!PaymentStatuses.Contains(status)) return "Invalid payment status.";
            if (paidAt.Date > DateTime.Today) return "Payment date cannot be in the future.";

            DataRow? order = GetOrderDetails(orderId);
            if (order == null) return "Order not found.";
            if (order["status"].ToString() == "cancelled")
                return "Cannot record payments for a cancelled order.";

            decimal total = Convert.ToDecimal(order["total_value"]);
            object? paidObj = ExecuteScalar(
                "SELECT COALESCE(SUM(amount), 0) FROM dbo.payments WHERE order_id = @id AND status = 'completed'",
                new Dictionary<string, object?> { ["@id"] = orderId });
            decimal alreadyPaid = Convert.ToDecimal(paidObj);

            if (status == "completed" && amount > total - alreadyPaid)
                return "A completed payment cannot exceed the outstanding balance.";

            try
            {
                string sql = @"
                    INSERT INTO dbo.payments (order_id, amount, method, payment_date, status)
                    VALUES (@orderId, @amount, @method, @paidAt, @status)";

                ExecuteNonQuery(sql, new Dictionary<string, object?>
                {
                    ["@orderId"] = orderId,
                    ["@amount"] = amount,
                    ["@method"] = method.Trim(),
                    ["@paidAt"] = paidAt,
                    ["@status"] = status
                });
                return null;
            }
            catch (SqlException ex)
            {
                return FormatSqlError(ex);
            }
        }

        // =====================================================================
        // 6. PURCHASE ORDERS
        // =====================================================================

        public DataRow? GetPurchaseOrderByOrderId(int orderId)
        {
            string query = @"
                SELECT p.po_id, p.order_id, o.request_id, s.company_name, p.total_cost, p.currency, p.production_status
                FROM dbo.purchase_orders p
                JOIN dbo.sales_orders o ON o.order_id = p.order_id
                JOIN dbo.suppliers s ON s.supplier_id = p.supplier_id
                WHERE p.order_id = @orderId";

            DataTable dt = ExecuteQuery(query, new Dictionary<string, object?> { ["@orderId"] = orderId });
            return dt.Rows.Count > 0 ? dt.Rows[0] : null;
        }

        public string? CreatePurchaseOrder(int orderId)
        {
            DataRow? order = GetOrderDetails(orderId);
            if (order == null) return "Order not found.";
            if (order["status"].ToString() == "cancelled") return "Order is cancelled.";

            try
            {
                string sql = @"
                    INSERT INTO dbo.purchase_orders (order_id, supplier_id, currency, total_cost)
                    SELECT o.order_id, sq.supplier_id, sq.currency, sq.price
                    FROM dbo.sales_orders o
                    JOIN dbo.quotations q ON q.quotation_id = o.quotation_id AND q.approval_status = 'approved'
                    JOIN dbo.supplier_quotes sq ON sq.supplier_quote_id = q.supplier_quote_id AND sq.status = 'accepted'
                    WHERE o.order_id = @orderId
                      AND NOT EXISTS (SELECT 1 FROM dbo.purchase_orders WHERE order_id = @orderId)";

                int rows = ExecuteNonQuery(sql, new Dictionary<string, object?> { ["@orderId"] = orderId });
                return rows == 1 ? null : "A purchase order already exists for this order, or the contract is invalid.";
            }
            catch (SqlException ex)
            {
                return FormatSqlError(ex);
            }
        }

        public DataTable GetPurchaseOrders(int userId, bool isStaff, string? search, string? status)
        {
            string query = @"
                SELECT p.po_id, p.order_id, o.request_id, s.company_name, p.total_cost, p.currency, p.production_status
                FROM dbo.purchase_orders p
                JOIN dbo.sales_orders o ON o.order_id = p.order_id
                JOIN dbo.suppliers s ON s.supplier_id = p.supplier_id
                WHERE (@isStaff = 1 OR p.supplier_id = @userId)
                  AND (@status IS NULL OR p.production_status = @status)
                  AND (@search IS NULL OR CONVERT(varchar(12), p.po_id) = @search OR s.company_name LIKE '%' + @search + '%')
                ORDER BY p.po_id DESC";

            return ExecuteQuery(query, new Dictionary<string, object?>
            {
                ["@isStaff"] = isStaff ? 1 : 0,
                ["@userId"] = userId,
                ["@status"] = string.IsNullOrWhiteSpace(status) ? DBNull.Value : status.Trim(),
                ["@search"] = string.IsNullOrWhiteSpace(search) ? DBNull.Value : search.Trim()
            });
        }

        public DataRow? GetPurchaseOrderDetails(int poId, int userId, bool isStaff)
        {
            string query = @"
                SELECT p.po_id, p.order_id, o.request_id, s.company_name, p.total_cost, p.currency, p.production_status
                FROM dbo.purchase_orders p
                JOIN dbo.sales_orders o ON o.order_id = p.order_id
                JOIN dbo.suppliers s ON s.supplier_id = p.supplier_id
                WHERE p.po_id = @poId AND (@isStaff = 1 OR p.supplier_id = @userId)";

            DataTable dt = ExecuteQuery(query, new Dictionary<string, object?>
            {
                ["@poId"] = poId,
                ["@isStaff"] = isStaff ? 1 : 0,
                ["@userId"] = userId
            });

            return dt.Rows.Count > 0 ? dt.Rows[0] : null;
        }

        public string? UpdateProductionStatus(int poId, int userId, bool isStaff, string status)
        {
            if (!ProductionStatuses.Contains(status))
                return "Invalid production status.";

            string sql = @"
                UPDATE dbo.purchase_orders
                SET production_status = @status
                WHERE po_id = @poId AND (@isStaff = 1 OR supplier_id = @userId)";

            int rows = ExecuteNonQuery(sql, new Dictionary<string, object?>
            {
                ["@status"] = status,
                ["@poId"] = poId,
                ["@isStaff"] = isStaff ? 1 : 0,
                ["@userId"] = userId
            });

            return rows == 1 ? null : "Could not update purchase order.";
        }

        // =====================================================================
        // 7. SHIPMENTS, TRACKING EVENTS & CUSTOMS
        // =====================================================================

        public int? GetShipmentIdByOrderId(int orderId)
        {
            object? val = ExecuteScalar(
                "SELECT shipment_id FROM dbo.shipments WHERE order_id = @orderId",
                new Dictionary<string, object?> { ["@orderId"] = orderId });

            return val != null && val != DBNull.Value ? Convert.ToInt32(val) : null;
        }

        public string? CreateShipment(int orderId, int empId, string carrier, string trackingNo, string origin, string destination, DateTime eta)
        {
            if (eta.Date < DateTime.Today)
                return "Estimated delivery date cannot be in the past.";

            DataRow? order = GetOrderDetails(orderId);
            if (order == null) return "Order not found.";
            if (order["status"].ToString() == "cancelled") return "Cannot create shipment for a cancelled order.";

            SqlConnection con = new SqlConnection(conString);
            SqlTransaction? tx = null;
            try
            {
                con.Open();
                tx = con.BeginTransaction();

                string shipSql = @"
                    INSERT INTO dbo.shipments (order_id, emp_id, carrier, tracking_no, origin, destination, est_delivery)
                    VALUES (@orderId, @empId, @carrier, @tracking, @origin, @dest, @eta);
                    SELECT CAST(SCOPE_IDENTITY() AS INT);";

                SqlCommand cmd1 = new SqlCommand(shipSql, con, tx);
                cmd1.Parameters.AddWithValue("@orderId", orderId);
                cmd1.Parameters.AddWithValue("@empId", empId);
                cmd1.Parameters.AddWithValue("@carrier", carrier.Trim());
                cmd1.Parameters.AddWithValue("@tracking", trackingNo.Trim());
                cmd1.Parameters.AddWithValue("@origin", origin.Trim());
                cmd1.Parameters.AddWithValue("@dest", destination.Trim());
                cmd1.Parameters.AddWithValue("@eta", eta);
                int shipmentId = Convert.ToInt32(cmd1.ExecuteScalar());

                // Add the initial "pending" tracking event at origin
                string eventSql = @"
                    INSERT INTO dbo.shipment_updates (shipment_id, update_no, updated_by, location, status)
                    VALUES (@shipId, 1, @empId, @origin, 'pending')";
                SqlCommand cmd2 = new SqlCommand(eventSql, con, tx);
                cmd2.Parameters.AddWithValue("@shipId", shipmentId);
                cmd2.Parameters.AddWithValue("@empId", empId);
                cmd2.Parameters.AddWithValue("@origin", origin.Trim());
                cmd2.ExecuteNonQuery();

                tx.Commit();
                return null;
            }
            catch (SqlException ex)
            {
                tx?.Rollback();
                return FormatSqlError(ex);
            }
            finally
            {
                con.Close();
            }
        }

        public bool CanAccessShipment(int shipmentId, int userId, string role)
        {
            if (role == "employee" && HasPermission(userId, "shipping"))
                return true;

            if (role == "buyer")
            {
                object? count = ExecuteScalar(@"
                    SELECT COUNT(*)
                    FROM dbo.shipments s
                    JOIN dbo.sales_orders o ON o.order_id = s.order_id
                    WHERE s.shipment_id = @id AND o.buyer_id = @userId",
                    new Dictionary<string, object?> { ["@id"] = shipmentId, ["@userId"] = userId });
                return Convert.ToInt32(count) > 0;
            }

            return false;
        }

        public DataRow? GetShipmentDetails(int shipmentId)
        {
            string query = @"
                SELECT shipment_id, order_id, carrier, COALESCE(tracking_no, '') AS tracking_no,
                       origin, destination, est_delivery, status
                FROM dbo.shipments
                WHERE shipment_id = @id";

            DataTable dt = ExecuteQuery(query, new Dictionary<string, object?> { ["@id"] = shipmentId });
            return dt.Rows.Count > 0 ? dt.Rows[0] : null;
        }

        public DataTable GetShipmentUpdates(int shipmentId)
        {
            string query = @"
                SELECT su.update_time, COALESCE(su.location, '') AS location, su.status,
                       u.f_name + ' ' + u.l_name AS recorded_by, COALESCE(su.notes, '') AS notes
                FROM dbo.shipment_updates su
                JOIN dbo.users u ON u.id = su.updated_by
                WHERE su.shipment_id = @id
                ORDER BY su.update_time, su.update_no";

            return ExecuteQuery(query, new Dictionary<string, object?> { ["@id"] = shipmentId });
        }

        public DataTable GetCustomsRecords(int shipmentId)
        {
            string query = @"
                SELECT c.declaration_ref,
                       COALESCE(c.direction, 'unrecorded') AS direction,
                       c.clearance_status,
                       COALESCE(c.recorded_at, c.clearance_date) AS recorded_at,
                       COALESCE(u.f_name + ' ' + u.l_name, 'Legacy record') AS recorded_by
                FROM dbo.customs_records c
                LEFT JOIN dbo.users u ON u.id = c.recorded_by
                WHERE c.shipment_id = @id
                ORDER BY c.customs_id";

            return ExecuteQuery(query, new Dictionary<string, object?> { ["@id"] = shipmentId });
        }

        public DataTable GetShippingEmployees()
        {
            string query = @"
                SELECT e.emp_id, u.f_name + ' ' + u.l_name AS full_name
                FROM dbo.employees e
                JOIN dbo.users u ON u.id = e.emp_id
                WHERE EXISTS (
                    SELECT 1 FROM dbo.employee_permissions ep
                    WHERE ep.emp_id = e.emp_id AND ep.permission IN ('administrator', 'shipping')
                )
                ORDER BY u.f_name";

            return ExecuteQuery(query);
        }

        public string? AddShipmentUpdate(int shipmentId, int empId, string status, string location, DateTime updateTime, string? notes)
        {
            if (!ShipmentStatuses.Contains(status)) return "Invalid tracking status.";
            if (updateTime > DateTime.UtcNow.AddMinutes(5)) return "Tracking time cannot be in the future (UTC).";

            SqlConnection con = new SqlConnection(conString);
            SqlTransaction? tx = null;
            try
            {
                con.Open();
                tx = con.BeginTransaction();

                // Insert next sequential update_no for this shipment
                string insSql = @"
                    INSERT INTO dbo.shipment_updates (shipment_id, update_no, updated_by, update_time, location, status, notes)
                    SELECT @id, COALESCE(MAX(update_no), 0) + 1, @empId, @time, @loc, @status, @notes
                    FROM dbo.shipment_updates
                    WHERE shipment_id = @id";
                SqlCommand cmd1 = new SqlCommand(insSql, con, tx);
                cmd1.Parameters.AddWithValue("@id", shipmentId);
                cmd1.Parameters.AddWithValue("@empId", empId);
                cmd1.Parameters.AddWithValue("@time", updateTime);
                cmd1.Parameters.AddWithValue("@loc", location.Trim());
                cmd1.Parameters.AddWithValue("@status", status);
                cmd1.Parameters.AddWithValue("@notes", ToDbValue(notes));
                cmd1.ExecuteNonQuery();

                // Sync shipment main status with the latest tracking update
                string updSql = @"
                    UPDATE dbo.shipments
                    SET status = (
                        SELECT TOP 1 status FROM dbo.shipment_updates
                        WHERE shipment_id = @id
                        ORDER BY update_time DESC, update_no DESC
                    )
                    WHERE shipment_id = @id";
                SqlCommand cmd2 = new SqlCommand(updSql, con, tx);
                cmd2.Parameters.AddWithValue("@id", shipmentId);
                cmd2.ExecuteNonQuery();

                tx.Commit();
                return null;
            }
            catch (SqlException ex)
            {
                tx?.Rollback();
                return FormatSqlError(ex);
            }
            finally
            {
                con.Close();
            }
        }

        public string? AddCustomsRecord(int shipmentId, int empId, string declarationRef, string direction, string status)
        {
            if (!CustomsStatuses.Contains(status)) return "Invalid customs status.";
            if (direction != "export" && direction != "import") return "Direction must be export or import.";

            try
            {
                string sql = @"
                    INSERT INTO dbo.customs_records (shipment_id, declaration_ref, clearance_status, clearance_date, direction, recorded_by)
                    VALUES (@shipId, @ref, @status, CASE WHEN @status = 'cleared' THEN SYSUTCDATETIME() ELSE NULL END, @dir, @empId)";

                ExecuteNonQuery(sql, new Dictionary<string, object?>
                {
                    ["@shipId"] = shipmentId,
                    ["@ref"] = declarationRef.Trim(),
                    ["@status"] = status,
                    ["@dir"] = direction,
                    ["@empId"] = empId
                });
                return null;
            }
            catch (SqlException ex)
            {
                return FormatSqlError(ex);
            }
        }

        public string? AssignShipmentEmployee(int shipmentId, int employeeId)
        {
            string sql = @"
                UPDATE dbo.shipments
                SET emp_id = @empId
                WHERE shipment_id = @shipId
                  AND EXISTS (
                      SELECT 1 FROM dbo.employee_permissions
                      WHERE emp_id = @empId AND permission IN ('administrator', 'shipping')
                  )";

            int rows = ExecuteNonQuery(sql, new Dictionary<string, object?>
            {
                ["@empId"] = employeeId,
                ["@shipId"] = shipmentId
            });

            return rows == 1 ? null : "Please choose an employee with shipping permission.";
        }

        // =====================================================================
        // 8. SUPPLIER PRODUCTS & CATALOGUE OFFERS
        // =====================================================================

        public DataTable GetSupplierProducts(int supplierId)
        {
            string query = @"
                SELECT p.product_id, p.name,
                       COALESCE(p.category, '') AS category,
                       COALESCE(p.material, '') AS material,
                       COALESCE(p.specifications, '') AS specifications,
                       p.base_price, p.currency AS base_currency,
                       o.offered_price, o.currency AS offer_currency,
                       o.lead_time,
                       CASE
                           WHEN p.created_by = @supId
                            AND NOT EXISTS (SELECT 1 FROM dbo.offers x WHERE x.product_id = p.product_id AND x.supplier_id <> @supId)
                            AND NOT EXISTS (SELECT 1 FROM dbo.order_items oi WHERE oi.product_id = p.product_id)
                           THEN 1 ELSE 0
                       END AS can_edit
                FROM dbo.products p
                LEFT JOIN dbo.offers o ON o.product_id = p.product_id AND o.supplier_id = @supId
                ORDER BY p.name";

            return ExecuteQuery(query, new Dictionary<string, object?> { ["@supId"] = supplierId });
        }

        public string? SaveProduct(int productId, int supplierId, string name, string category, string material, string specifications, decimal basePrice, string baseCurrency)
        {
            if (basePrice < 0) return "Base price cannot be negative.";
            string currency = baseCurrency.Trim().ToUpperInvariant();
            if (currency.Length != 3) return "Currency must be 3 letters (e.g., EGP, USD).";

            try
            {
                if (productId == 0)
                {
                    string insSql = @"
                        INSERT INTO dbo.products (name, category, material, specifications, base_price, currency, created_by)
                        VALUES (@name, @cat, @mat, @spec, @price, @cur, @supId)";
                    ExecuteNonQuery(insSql, new Dictionary<string, object?>
                    {
                        ["@name"] = name.Trim(),
                        ["@cat"] = category.Trim(),
                        ["@mat"] = material.Trim(),
                        ["@spec"] = specifications.Trim(),
                        ["@price"] = basePrice,
                        ["@cur"] = currency,
                        ["@supId"] = supplierId
                    });
                    return null;
                }
                else
                {
                    string updSql = @"
                        UPDATE dbo.products
                        SET name = @name, category = @cat, material = @mat,
                            specifications = @spec, base_price = @price, currency = @cur
                        WHERE product_id = @id AND created_by = @supId
                          AND NOT EXISTS (SELECT 1 FROM dbo.offers WHERE product_id = @id AND supplier_id <> @supId)
                          AND NOT EXISTS (SELECT 1 FROM dbo.order_items WHERE product_id = @id)";
                    int rows = ExecuteNonQuery(updSql, new Dictionary<string, object?>
                    {
                        ["@id"] = productId,
                        ["@supId"] = supplierId,
                        ["@name"] = name.Trim(),
                        ["@cat"] = category.Trim(),
                        ["@mat"] = material.Trim(),
                        ["@spec"] = specifications.Trim(),
                        ["@price"] = basePrice,
                        ["@cur"] = currency
                    });
                    return rows == 1 ? null : "Shared or referenced products cannot be edited.";
                }
            }
            catch (SqlException ex)
            {
                return FormatSqlError(ex);
            }
        }

        public string? SaveCatalogueOffer(int productId, int supplierId, decimal price, string currency, int leadDays)
        {
            if (price < 0) return "Offered price cannot be negative.";
            string cur = currency.Trim().ToUpperInvariant();
            if (cur.Length != 3) return "Currency must be 3 letters (e.g., EGP, USD).";

            try
            {
                // Update if offer already exists, otherwise insert a new row
                string sql = @"
                    UPDATE dbo.offers
                    SET offered_price = @price, currency = @cur, lead_time = @lead
                    WHERE product_id = @prodId AND supplier_id = @supId;

                    IF @@ROWCOUNT = 0
                        INSERT INTO dbo.offers (supplier_id, product_id, offered_price, currency, lead_time)
                        VALUES (@supId, @prodId, @price, @cur, @lead);";

                ExecuteNonQuery(sql, new Dictionary<string, object?>
                {
                    ["@prodId"] = productId,
                    ["@supId"] = supplierId,
                    ["@price"] = price,
                    ["@cur"] = cur,
                    ["@lead"] = leadDays.ToString()
                });
                return null;
            }
            catch (SqlException ex)
            {
                return FormatSqlError(ex);
            }
        }

        public string? DeleteProduct(int productId, int supplierId)
        {
            string sql = @"
                DELETE FROM dbo.products
                WHERE product_id = @id AND created_by = @supId
                  AND NOT EXISTS (SELECT 1 FROM dbo.offers WHERE product_id = @id)
                  AND NOT EXISTS (SELECT 1 FROM dbo.order_items WHERE product_id = @id)";

            int rows = ExecuteNonQuery(sql, new Dictionary<string, object?>
            {
                ["@id"] = productId,
                ["@supId"] = supplierId
            });

            return rows == 1 ? null : "Only your own unreferenced products can be deleted.";
        }

        // =====================================================================
        // 9. COMMENTS (SHARED BY REQUESTS & ORDERS)
        // =====================================================================

        public DataTable GetComments(int? requestId, int? orderId, int userId, string role)
        {
            string query = @"
                SELECT c.comment_id, c.content, u.f_name + ' ' + u.l_name AS author, c.comment_date, c.audience
                FROM dbo.comments c
                JOIN dbo.users u ON u.id = c.user_id
                WHERE ((@reqId IS NOT NULL AND c.request_id = @reqId) OR (@ordId IS NOT NULL AND c.order_id = @ordId))
                  AND (@isStaff = 1
                       OR (@isBuyer = 1 AND c.audience = 'buyer')
                       OR (@supId IS NOT NULL AND c.audience = 'supplier' AND c.supplier_id = @supId))
                ORDER BY c.comment_date, c.comment_id";

            return ExecuteQuery(query, new Dictionary<string, object?>
            {
                ["@reqId"] = requestId.HasValue ? requestId.Value : DBNull.Value,
                ["@ordId"] = orderId.HasValue ? orderId.Value : DBNull.Value,
                ["@isStaff"] = role == "employee" ? 1 : 0,
                ["@isBuyer"] = role == "buyer" ? 1 : 0,
                ["@supId"] = role == "supplier" ? userId : DBNull.Value
            });
        }

        public string? AddComment(int userId, string role, int? requestId, int? orderId, string body, string audience, int? supplierId)
        {
            if (string.IsNullOrWhiteSpace(body))
                return "Comment message cannot be empty.";

            // Buyers always post to 'buyer' audience; suppliers always post to 'supplier' audience
            string finalAudience = role == "buyer" ? "buyer" : role == "supplier" ? "supplier" : audience;
            int? finalSupplierId = role == "supplier" ? userId : (finalAudience == "supplier" ? supplierId : null);

            if (finalAudience == "supplier")
            {
                if (!requestId.HasValue || !finalSupplierId.HasValue)
                    return "Please select an assigned supplier for this comment.";

                object? assigned = ExecuteScalar(
                    "SELECT COUNT(*) FROM dbo.assigned_to WHERE request_id = @reqId AND supplier_id = @supId",
                    new Dictionary<string, object?> { ["@reqId"] = requestId.Value, ["@supId"] = finalSupplierId.Value });
                if (Convert.ToInt32(assigned) == 0)
                    return "That supplier is not assigned to this request.";
            }

            try
            {
                string sql = @"
                    INSERT INTO dbo.comments (user_id, request_id, order_id, content, audience, supplier_id)
                    VALUES (@userId, @reqId, @ordId, @body, @audience, @supId)";

                ExecuteNonQuery(sql, new Dictionary<string, object?>
                {
                    ["@userId"] = userId,
                    ["@reqId"] = requestId.HasValue ? requestId.Value : DBNull.Value,
                    ["@ordId"] = orderId.HasValue ? orderId.Value : DBNull.Value,
                    ["@body"] = body.Trim(),
                    ["@audience"] = finalAudience,
                    ["@supId"] = finalSupplierId.HasValue ? finalSupplierId.Value : DBNull.Value
                });
                return null;
            }
            catch (SqlException ex)
            {
                return FormatSqlError(ex);
            }
        }

        // =====================================================================
        // 10. DASHBOARD REPORTS & QUOTATION VALIDITY SETTINGS
        // =====================================================================

        public int GetQuotationValidityDays()
        {
            object? val = ExecuteScalar(
                "SELECT COALESCE((SELECT validity_days FROM dbo.quotation_policy WHERE policy_id = 1), 7)");
            return Convert.ToInt32(val);
        }

        public string? SaveQuotationValidityDays(int days, int empId)
        {
            if (days < 1 || days > 3650)
                return "Validity must be between 1 and 3650 days.";

            try
            {
                string sql = @"
                    UPDATE dbo.quotation_policy
                    SET validity_days = @days, updated_by = @empId, updated_at = SYSUTCDATETIME()
                    WHERE policy_id = 1;

                    IF @@ROWCOUNT = 0
                        INSERT INTO dbo.quotation_policy (policy_id, validity_days, updated_by)
                        VALUES (1, @days, @empId);";

                ExecuteNonQuery(sql, new Dictionary<string, object?>
                {
                    ["@days"] = days,
                    ["@empId"] = empId
                });
                return null;
            }
            catch (SqlException ex)
            {
                return FormatSqlError(ex);
            }
        }

        public DataTable GetReportTotalsByCurrency(DateTime? from, DateTime? to, string? orderStatus)
        {
            string query = @"
                SELECT o.currency,
                       SUM(o.total_value) AS total_sales,
                       SUM(COALESCE(p.paid, 0)) AS total_paid,
                       SUM(o.total_value - COALESCE(p.paid, 0)) AS total_balance
                FROM dbo.sales_orders o
                LEFT JOIN (
                    SELECT order_id, SUM(amount) AS paid
                    FROM dbo.payments
                    WHERE status = 'completed'
                    GROUP BY order_id
                ) p ON p.order_id = o.order_id
                WHERE o.status <> 'cancelled'
                  AND (@from IS NULL OR o.order_date >= @from)
                  AND (@to IS NULL OR o.order_date < @to)
                  AND (@orderStatus IS NULL OR o.status = @orderStatus)
                GROUP BY o.currency";

            return ExecuteQuery(query, new Dictionary<string, object?>
            {
                ["@from"] = from.HasValue ? from.Value.Date : DBNull.Value,
                ["@to"] = to.HasValue ? to.Value.Date.AddDays(1) : DBNull.Value,
                ["@orderStatus"] = string.IsNullOrWhiteSpace(orderStatus) ? DBNull.Value : orderStatus.Trim()
            });
        }

        public DataTable GetReportRows(string mode, DateTime? from, DateTime? to, string? status)
        {
            string query;
            if (mode == "Payments")
            {
                query = @"
                    SELECT p.payment_id AS record_id, p.order_id, p.payment_date AS record_date,
                           p.status, p.amount, o.currency, p.method AS details
                    FROM dbo.payments p
                    JOIN dbo.sales_orders o ON o.order_id = p.order_id
                    WHERE (@from IS NULL OR p.payment_date >= @from)
                      AND (@to IS NULL OR p.payment_date < @to)
                      AND (@status IS NULL OR p.status = @status)
                    ORDER BY p.payment_date DESC";
            }
            else if (mode == "Shipments")
            {
                query = @"
                    SELECT s.shipment_id AS record_id, s.order_id, o.order_date AS record_date,
                           s.status, CAST(NULL AS decimal(10,2)) AS amount, CAST(NULL AS varchar(3)) AS currency,
                           CONCAT(s.carrier, ' / ', COALESCE(s.tracking_no, ''), ' / Customs: ',
                               COALESCE((SELECT STRING_AGG(CONCAT(c.declaration_ref, ': ', c.clearance_status), '; ')
                                         FROM dbo.customs_records c WHERE c.shipment_id = s.shipment_id), 'none')) AS details
                    FROM dbo.shipments s
                    JOIN dbo.sales_orders o ON o.order_id = s.order_id
                    WHERE (@from IS NULL OR o.order_date >= @from)
                      AND (@to IS NULL OR o.order_date < @to)
                      AND (@status IS NULL OR s.status = @status)
                    ORDER BY s.shipment_id DESC";
            }
            else
            {
                query = @"
                    SELECT order_id AS record_id, order_id, order_date AS record_date,
                           status, total_value AS amount, currency,
                           'Request #' + CONVERT(varchar(12), request_id) AS details
                    FROM dbo.sales_orders
                    WHERE (@from IS NULL OR order_date >= @from)
                      AND (@to IS NULL OR order_date < @to)
                      AND (@status IS NULL OR status = @status)
                    ORDER BY order_date DESC";
            }

            return ExecuteQuery(query, new Dictionary<string, object?>
            {
                ["@from"] = from.HasValue ? from.Value.Date : DBNull.Value,
                ["@to"] = to.HasValue ? to.Value.Date.AddDays(1) : DBNull.Value,
                ["@status"] = string.IsNullOrWhiteSpace(status) ? DBNull.Value : status.Trim()
            });
        }

        public DataTable GetShippingStatusCounts(DateTime? from, DateTime? to, string? status)
        {
            string query = @"
                SELECT s.status, COUNT(*) AS shipment_count
                FROM dbo.shipments s
                JOIN dbo.sales_orders o ON o.order_id = s.order_id
                WHERE (@from IS NULL OR o.order_date >= @from)
                  AND (@to IS NULL OR o.order_date < @to)
                  AND (@status IS NULL OR s.status = @status)
                GROUP BY s.status";

            return ExecuteQuery(query, new Dictionary<string, object?>
            {
                ["@from"] = from.HasValue ? from.Value.Date : DBNull.Value,
                ["@to"] = to.HasValue ? to.Value.Date.AddDays(1) : DBNull.Value,
                ["@status"] = string.IsNullOrWhiteSpace(status) ? DBNull.Value : status.Trim()
            });
        }
    }
}
