using WebBanHang.Api.DTOs.Promotions;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Services.Caching;

public class CachedProductPromotionService(
    ProductPromotionService inner,
    ICacheService cache) : IProductPromotionService
{
    public Task<IEnumerable<ProductPromotionBaseDto>> GetAllAsync(PromotionQueryFilter? filter = null)
        => cache.GetOrCreateAsync(
            CacheKeys.Promotions.List(filter),
            () => inner.GetAllAsync(filter),
            absoluteExpiration: CacheDurations.Promotions.Absolute,
            slidingExpiration: CacheDurations.Promotions.Sliding,
            prefix: CacheKeys.Promotions.Prefix);

    public Task<ProductPromotionDetailDto?> GetByIdAsync(int id)
        => cache.GetOrCreateAsync(
            CacheKeys.Promotions.Detail(id),
            () => inner.GetByIdAsync(id),
            absoluteExpiration: CacheDurations.Promotions.Absolute,
            slidingExpiration: CacheDurations.Promotions.Sliding,
            prefix: CacheKeys.Promotions.Prefix);

    public async Task<ProductPromotionDetailDto> CreateAsync(ProductPromotionUpsertRequestDto request)
    {
        var result = await inner.CreateAsync(request);
        EvictCache();
        return result;
    }

    public async Task<ProductPromotionDetailDto?> UpdateAsync(int id, ProductPromotionUpsertRequestDto request)
    {
        var result = await inner.UpdateAsync(id, request);
        EvictCache();
        return result;
    }

    public async Task<bool?> ToggleActiveAsync(int id)
    {
        var result = await inner.ToggleActiveAsync(id);
        EvictCache();
        return result;
    }

    public async Task<bool> DeleteAsync(int id)
    {
        var result = await inner.DeleteAsync(id);
        EvictCache();
        return result;
    }

    private void EvictCache()
    {
        cache.RemoveByPrefix(CacheKeys.Promotions.Prefix);
        cache.RemoveByPrefix(CacheKeys.Products.Prefix);
    }
}
