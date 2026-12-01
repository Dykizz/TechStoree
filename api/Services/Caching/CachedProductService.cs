using WebBanHang.Api.Common;
using WebBanHang.Api.DTOs.Products;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Services.Caching;

public class CachedProductService(
    ProductService inner,
    ICacheService cache) : IProductService
{
    public Task<PagedResult<ProductBaseDto>> GetProductsAsync(ProductQueryFilter filter, bool isAdmin = false)
    {
        // Khi người dùng có tìm kiếm từ khóa: Sử dụng Master Catalog trên RAM để lọc bằng LINQ to Objects
        // -> Tránh sinh hàng nghìn Cache Key rác và triệt tiêu câu lệnh SQL ILIKE nặng nề xuống PostgreSQL
        if (!string.IsNullOrWhiteSpace(filter.Search))
        {
            return SearchProductsInMemoryAsync(filter, isAdmin);
        }

        // Khi duyệt danh mục / phân trang thông thường (không search): Sử dụng Cache trang như cũ
        return cache.GetOrCreateAsync(
            CacheKeys.Products.List(filter, isAdmin),
            () => inner.GetProductsAsync(filter, isAdmin),
            absoluteExpiration: CacheDurations.Products.ListAbsolute,
            slidingExpiration: CacheDurations.Products.ListSliding,
            prefix: CacheKeys.Products.Prefix);
    }

    private async Task<PagedResult<ProductBaseDto>> SearchProductsInMemoryAsync(ProductQueryFilter filter, bool isAdmin)
    {
        // 1. Lấy toàn bộ danh mục sản phẩm từ RAM (nếu chưa có thì DB nạp 1 lần duy nhất)
        var products = await cache.GetOrCreateAsync(
            CacheKeys.Products.Catalog(isAdmin),
            () => inner.GetCatalogMasterAsync(isAdmin),
            absoluteExpiration: CacheDurations.Products.CatalogAbsolute,
            slidingExpiration: CacheDurations.Products.CatalogSliding,
            prefix: CacheKeys.Products.Prefix);

        var query = products.AsEnumerable();

        // 2. Lọc theo trạng thái kinh doanh IsActive (cho Admin)
        if (isAdmin && filter.IsActive.HasValue)
        {
            query = query.Where(p => p.IsActive == filter.IsActive.Value);
        }

        // 3. Lọc theo chương trình khuyến mãi OnSale
        if (filter.OnSale == true)
        {
            query = query.Where(p => p.HasPromotion);
        }

        // 4. Tìm kiếm từ khóa theo Tên sản phẩm, Danh mục hoặc mã SKU (TS-PROD-{id}) trực tiếp trên RAM
        var keyword = filter.Search?.Trim().ToLower() ?? string.Empty;
        if (!string.IsNullOrEmpty(keyword))
        {
            query = query.Where(p =>
                p.ProductName.ToLower().Contains(keyword) ||
                (!string.IsNullOrEmpty(p.CategoryName) && p.CategoryName.ToLower().Contains(keyword)) ||
                $"ts-prod-{p.ProductId}".Contains(keyword));
        }

        // 5. Lọc theo Danh mục (CategoryId / CategoryIds)
        var categoryIds = ProductService.ResolveCategoryIds(filter);
        if (categoryIds.Count == 1)
        {
            var singleCategoryId = categoryIds[0];
            query = query.Where(p => p.CategoryId == singleCategoryId);
        }
        else if (categoryIds.Count > 1)
        {
            var idSet = categoryIds.ToHashSet();
            query = query.Where(p => idSet.Contains(p.CategoryId));
        }

        // 5b. Lọc theo tình trạng tồn kho (InStock)
        if (filter.InStock == true)
        {
            query = query.Where(p => p.TotalStock > 0);
        }
        else if (filter.InStock == false)
        {
            query = query.Where(p => p.TotalStock <= 0);
        }

        // 6. Lọc theo khoảng giá biến thể (MinPrice / MaxPrice)
        if (filter.MinPrice.HasValue)
        {
            query = query.Where(p => p.MaxPrice >= filter.MinPrice.Value);
        }

        if (filter.MaxPrice.HasValue)
        {
            query = query.Where(p => p.MinPrice <= filter.MaxPrice.Value);
        }

        // 7. Sắp xếp kết quả trực tiếp trong RAM (Sort)
        query = filter.SortBy?.ToLower() switch
        {
            "name" => filter.IsAscending
                ? query.OrderBy(p => p.ProductName)
                : query.OrderByDescending(p => p.ProductName),
            "createdat" => filter.IsAscending
                ? query.OrderBy(p => p.CreatedAt)
                : query.OrderByDescending(p => p.CreatedAt),
            "price" => filter.IsAscending
                ? query.OrderBy(p => p.MinPrice)
                : query.OrderByDescending(p => p.MaxPrice),
            _ => filter.IsAscending
                ? query.OrderBy(p => p.ProductId)
                : query.OrderByDescending(p => p.ProductId)
        };

        // 8. Phân trang trên RAM (Paging)
        var totalItems = query.Count();
        var items = query
            .Skip((filter.Page - 1) * filter.PageSize)
            .Take(filter.PageSize)
            .ToList();

        return new PagedResult<ProductBaseDto>(items, totalItems, filter.Page, filter.PageSize);
    }

    public Task<ProductDetailDto> GetProductByIdAsync(int id, bool isAdmin = false, bool includeCostInfo = false)
        => cache.GetOrCreateAsync(
            CacheKeys.Products.Detail(id, isAdmin, includeCostInfo),
            () => inner.GetProductByIdAsync(id, isAdmin, includeCostInfo),
            absoluteExpiration: CacheDurations.Products.DetailAbsolute,
            slidingExpiration: CacheDurations.Products.DetailSliding,
            prefix: CacheKeys.Products.Prefix);

    public async Task<ProductDetailDto> CreateProductAsync(ProductCreateRequestDto dto)
    {
        var result = await inner.CreateProductAsync(dto);
        cache.RemoveByPrefix(CacheKeys.Products.Prefix);
        return result;
    }

    public async Task<ProductDetailDto> UpdateProductAsync(int id, ProductUpdateRequestDto dto)
    {
        var result = await inner.UpdateProductAsync(id, dto);
        cache.RemoveByPrefix(CacheKeys.Products.Prefix);
        return result;
    }

    public async Task<bool> ToggleProductStatusAsync(int id)
    {
        var result = await inner.ToggleProductStatusAsync(id);
        cache.RemoveByPrefix(CacheKeys.Products.Prefix);
        return result;
    }

    public async Task DeleteProductAsync(int id)
    {
        await inner.DeleteProductAsync(id);
        cache.RemoveByPrefix(CacheKeys.Products.Prefix);
    }
}
