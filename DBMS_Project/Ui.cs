using System.Data;
using System.Globalization;
using System.Net;
using Microsoft.AspNetCore.Html;

namespace DBMS_Project
{
    // Display helpers for the Razor pages. Formatting only: no database access here.
    public static class Ui
    {
        public static readonly string[] RequestSteps = { "pending", "assigned", "quoted", "closed" };
        public static readonly string[] OrderSteps = { "pending", "confirmed", "processing", "shipped", "completed" };
        public static readonly string[] ProductionSteps = { "pending", "in_production", "ready", "completed" };
        public static readonly string[] ShipmentSteps = { "pending", "in_transit", "delivered" };

        // "in_transit" -> "In transit"
        public static string Label(object? value)
        {
            string text = (value?.ToString() ?? "").Replace('_', ' ').Trim();
            return text.Length == 0 ? "" : char.ToUpper(text[0]) + text.Substring(1);
        }

        private static string Tone(string status)
        {
            switch (status)
            {
                case "approved": case "accepted": case "completed": case "delivered": case "cleared": case "closed":
                    return "good";
                case "cancelled": case "rejected": case "failed": case "expired":
                    return "bad";
                case "held":
                    return "warn";
                case "pending": case "submitted":
                    return "wait";
                default:
                    return "active";
            }
        }

        public static IHtmlContent Badge(object? status)
        {
            string value = status?.ToString() ?? "";
            return new HtmlString($"<span class=\"status-badge is-{Tone(value)}\">{WebUtility.HtmlEncode(Label(value))}</span>");
        }

        public static string Money(object? currency, object? amount)
        {
            return $"{currency} {Convert.ToDecimal(amount).ToString("N2", CultureInfo.InvariantCulture)}";
        }

        // Large figure with quieter decimals
        public static IHtmlContent Figure(object? currency, object? amount)
        {
            string[] parts = Convert.ToDecimal(amount).ToString("N2", CultureInfo.InvariantCulture).Split('.');
            return new HtmlString($"<span class=\"figure\">{parts[0]}<span class=\"figure-decimals\">.{parts[1]}</span> <span class=\"figure-unit\">{WebUtility.HtmlEncode(currency?.ToString())}</span></span>");
        }

        // Tick-bar meter, e.g. how much of an order is paid
        public static IHtmlContent Meter(decimal part, decimal whole, string label)
        {
            decimal percent = whole <= 0 ? 0 : Math.Clamp(100m * part / whole, 0, 100);
            string css = percent.ToString("0.##", CultureInfo.InvariantCulture);
            return new HtmlString($"<div class=\"meter\" role=\"img\" aria-label=\"{WebUtility.HtmlEncode(label)}: {percent:0}%\" style=\"--value:{css}%\"></div>");
        }

        public static string Date(object? value)
        {
            return value == null || value == DBNull.Value ? "Not recorded" : Convert.ToDateTime(value).ToString("d MMM yyyy", CultureInfo.InvariantCulture);
        }

        public static string DateAndTime(object? value)
        {
            return value == null || value == DBNull.Value ? "Not recorded" : Convert.ToDateTime(value).ToString("d MMM yyyy, HH:mm", CultureInfo.InvariantCulture);
        }

        // 1600.00 -> "1600", 12.50 -> "12.5"
        public static string Number(object? value)
        {
            return Convert.ToDecimal(value).ToString("0.##", CultureInfo.InvariantCulture);
        }

        public static string Initials(object? name)
        {
            string[] words = (name?.ToString() ?? "").Split(' ', StringSplitOptions.RemoveEmptyEntries);
            return string.Concat(words.Take(2).Select(word => char.ToUpper(word[0])));
        }

        public static string ProductImage(DataRow product)
        {
            string text = $"{product["name"]} {product["category"]}".ToLowerInvariant();
            if (text.Contains("chair") || text.Contains("stool") || text.Contains("seat")) return "/img/product.webp";
            if (text.Contains("table") || text.Contains("desk")) return "/img/table.webp";
            if (text.Contains("shelf") || text.Contains("shelves") || text.Contains("cabinet") || text.Contains("wardrobe")) return "/img/shelf.webp";
            return "/img/crate.webp";
        }
    }

    public class StatusTrack
    {
        public string[] Steps { get; }
        public string Current { get; }

        public StatusTrack(string[] steps, string current)
        {
            Steps = steps;
            Current = current;
        }
    }
}
