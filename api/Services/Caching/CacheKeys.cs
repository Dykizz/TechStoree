using WebBanHang.Api.Common;
using WebBanHang.Api.DTOs.Products;
using WebBanHang.Api.DTOs.Promotions;
using WebBanHang.Api.DTOs.Suppliers;
using WebBanHang.Api.DTOs.Vouchers;

namespace WebBanHang.Api.Services.Caching;

public static class CacheKeys
{
    public static string Normalize(string? text) 
        => string.IsNullOrWhiteSpace(text) ? "all" : Uri.EscapeDataString(text.Trim().ToLower());

    public static class Products
    {
        public const string Prefix = "products";

        public static string Catalog(bool isAdmin) 
            => $"{Prefix}:catalog:{(isAdmin ? "admin" : "public")}";

        public static string Detail(int id, bool isAdmin, bool includeCostInfo = false)
            => $"{Prefix}:detail:{id}:{(isAdmin ? "admin" : "public")}:{(includeCostInfo || isAdmin ? "cost" : "nocost")}";

        public static string List(ProductQueryFilter filter, bool isAdmin)
        {
            var role = isAdmin ? "admin" : "public";
            var sortBy = string.IsNullOrWhiteSpace(filter.SortBy) ? "default" : filter.SortBy.Trim().ToLower();
            var cats = filter.CategoryIds is { Count: > 0 }
                ? string.Join(",", filter.CategoryIds.Where(id => id > 0).Distinct().OrderBy(id => id))
                : string.Empty;
            return $"{Prefix}:list:{role}:p{filter.Page}:s{filter.PageSize}:c{filter.CategoryId}:cats_{cats}:stock{filter.InStock}:min{filter.MinPrice}:max{filter.MaxPrice}:sort_{sortBy}:{filter.IsAscending}:sale{filter.OnSale}:act{filter.IsActive}:q_{Normalize(filter.Search)}";
        }
    }

    public static class Categories
    {
        public const string Prefix = "categories";

        public static string Detail(int id) => $"{Prefix}:detail:{id}";

        public static string All(string? search) => $"{Prefix}:list:{Normalize(search)}";
    }

    public static class Promotions
    {
        public const string Prefix = "promotions";

        public static string Detail(int id) => $"{Prefix}:detail:{id}";

        public static string CampaignsList(string? search, string? status, bool? isActive)
            => $"{Prefix}:campaigns:act_{isActive}:st_{status}:q_{Normalize(search)}";

        public static string CampaignDetail(int id) => $"{Prefix}:campaigns:detail:{id}";

        public static string OrderList(PromotionQueryFilter? filter)
        {
            if (filter is null) return $"{Prefix}:order:all";
            return $"{Prefix}:order:c_{filter.CampaignId}:act_{filter.IsActive}:st_{filter.Status}:q_{Normalize(filter.Search)}";
        }

        public static string OrderDetail(int id) => $"{Prefix}:order:detail:{id}";

        public static string List(PromotionQueryFilter? filter)
        {
            if (filter is null) return $"{Prefix}:list:all";
            var fromKey = filter.FromDate.HasValue
                ? DateTimeHelper.NormalizeFilterFromUtc(filter.FromDate.Value).ToString("yyyyMMddHHmmss")
                : string.Empty;
            var toKey = filter.ToDate.HasValue
                ? DateTimeHelper.NormalizeFilterToUtc(filter.ToDate.Value).ToString("yyyyMMddHHmmss")
                : string.Empty;
            return $"{Prefix}:list:c_{filter.CampaignId}:act_{filter.IsActive}:st_{filter.Status}:from_{fromKey}:to_{toKey}:q_{Normalize(filter.Search)}";
        }
    }

    public static class Vouchers
    {
        public const string Prefix = "vouchers";

        public static string Available() => $"{Prefix}:available";

        public static string Detail(int id) => $"{Prefix}:detail:{id}";

        public static string List(VoucherQueryFilter? filter)
        {
            if (filter is null) return $"{Prefix}:list:all";
            return $"{Prefix}:list:p{filter.Page}:s{filter.PageSize}:st_{filter.Status}:act_{filter.IsActive}:pub_{filter.IsPublic}:q_{Normalize(filter.Search)}";
        }
    }

    public static class Roles
    {
        public const string Prefix = "roles";

        public static string Permissions() => $"{Prefix}:permissions";

        public static string All() => $"{Prefix}:all";

        public static string Detail(string roleId) => $"{Prefix}:detail:{roleId.Trim().ToLower()}";
    }

    public static class Suppliers
    {
        public const string Prefix = "suppliers";

        public static string Detail(int id) => $"{Prefix}:detail:{id}";

        public static string List(SupplierQueryFilter filter)
        {
            var status = string.IsNullOrWhiteSpace(filter.Status) ? "active" : filter.Status.Trim().ToLower();
            var sortBy = string.IsNullOrWhiteSpace(filter.SortBy) ? "default" : filter.SortBy.Trim().ToLower();
            return $"{Prefix}:list:p{filter.Page}:s{filter.PageSize}:st_{status}:sort_{sortBy}:{filter.IsAscending}:q_{Normalize(filter.Search)}";
        }
    }
}
