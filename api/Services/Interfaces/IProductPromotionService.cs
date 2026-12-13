using WebBanHang.Api.DTOs.Promotions;

namespace WebBanHang.Api.Services.Interfaces;

public interface IProductPromotionService
{
    Task<IEnumerable<ProductPromotionBaseDto>> GetAllAsync(PromotionQueryFilter? filter = null);
    Task<ProductPromotionDetailDto?> GetByIdAsync(int id);
    Task<ProductPromotionDetailDto> CreateAsync(ProductPromotionUpsertRequestDto request);
    Task<ProductPromotionDetailDto?> UpdateAsync(int id, ProductPromotionUpsertRequestDto request);
    Task<bool> DeleteAsync(int id);
    Task<bool?> ToggleActiveAsync(int id);
}
