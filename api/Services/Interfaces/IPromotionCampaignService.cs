using WebBanHang.Api.DTOs.Promotions;
using WebBanHang.Api.Enums;

namespace WebBanHang.Api.Services.Interfaces;

public interface IPromotionCampaignService
{
    Task<IEnumerable<PromotionCampaignBaseDto>> GetAllAsync(bool? isActive = null, PromotionStatus? status = null, string? search = null);
    Task<PromotionCampaignDetailDto?> GetByIdAsync(int id);
    Task<PromotionCampaignDetailDto> CreateAsync(PromotionCampaignUpsertRequestDto request);
    Task<PromotionCampaignDetailDto?> UpdateAsync(int id, PromotionCampaignUpsertRequestDto request);
    Task<bool?> ToggleActiveAsync(int id);
    Task<bool> DeleteAsync(int id);
}
