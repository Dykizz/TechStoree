using WebBanHang.Api.DTOs.Promotions;

namespace WebBanHang.Api.Services.Interfaces;

public interface IOrderPromotionService
{
    Task<IEnumerable<OrderPromotionDto>> GetAllAsync(PromotionQueryFilter? filter = null);
    Task<OrderPromotionDto?> GetByIdAsync(int id);
    Task<OrderPromotionDto> CreateAsync(OrderPromotionUpsertRequestDto request);
    Task<OrderPromotionDto?> UpdateAsync(int id, OrderPromotionUpsertRequestDto request);
    Task<bool> DeleteAsync(int id);
    Task<bool?> ToggleActiveAsync(int id);
}
