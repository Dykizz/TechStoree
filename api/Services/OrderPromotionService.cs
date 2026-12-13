using Microsoft.EntityFrameworkCore;
using WebBanHang.Api.Common;
using WebBanHang.Api.Data;
using WebBanHang.Api.DTOs.Promotions;
using WebBanHang.Api.Enums;
using WebBanHang.Api.Exceptions;
using WebBanHang.Api.Extensions;
using WebBanHang.Api.Models;
using WebBanHang.Api.Services.Caching;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Services;

public class OrderPromotionService(AppDbContext dbContext, ICacheService cache) : IOrderPromotionService
{
    public async Task<IEnumerable<OrderPromotionDto>> GetAllAsync(PromotionQueryFilter? filter = null)
    {
        var now = DateTime.UtcNow;
        var query = dbContext.OrderPromotions
            .Include(p => p.Campaign)
            .AsNoTracking();

        if (filter != null)
        {
            if (filter.CampaignId.HasValue)
            {
                query = query.Where(p => p.CampaignId == filter.CampaignId.Value);
            }

            if (filter.IsActive.HasValue)
            {
                query = filter.IsActive.Value
                    ? query.Where(p => p.IsActive && p.Campaign.IsActive)
                    : query.Where(p => !p.IsActive || !p.Campaign.IsActive);
            }

            if (filter.Status.HasValue)
            {
                query = filter.Status.Value switch
                {
                    PromotionStatus.UPCOMING => query.Where(p => p.Campaign.StartDate > now),
                    PromotionStatus.ACTIVE => query.Where(p => p.Campaign.StartDate <= now && p.Campaign.EndDate >= now),
                    PromotionStatus.EXPIRED => query.Where(p => p.Campaign.EndDate < now),
                    _ => query
                };
            }

            if (!string.IsNullOrWhiteSpace(filter.Search))
            {
                var search = filter.Search.Trim().ToLower();
                if (search.StartsWith("hd") && int.TryParse(search[2..].TrimStart('-'), out var searchId) && searchId > 0)
                {
                    query = query.Where(p =>
                        p.OrderPromotionId == searchId ||
                        p.Name.ToLower().Contains(search) ||
                        (p.Description != null && p.Description.ToLower().Contains(search)));
                }
                else
                {
                    query = query.Where(p =>
                        p.Name.ToLower().Contains(search) ||
                        (p.Description != null && p.Description.ToLower().Contains(search)));
                }
            }
        }

        var list = await query.OrderByDescending(p => p.CreatedAt).ToListAsync();
        var ids = list.Select(p => p.OrderPromotionId).ToList();
        var usageCounts = await LoadUsageCountsAsync(ids);

        return list.Select(p => p.ToOrderPromotionDto(now, usageCounts.GetValueOrDefault(p.OrderPromotionId, 0)));
    }

    public async Task<OrderPromotionDto?> GetByIdAsync(int id)
    {
        var promotion = await dbContext.OrderPromotions
            .Include(p => p.Campaign)
            .AsNoTracking()
            .FirstOrDefaultAsync(p => p.OrderPromotionId == id);

        if (promotion == null) return null;

        var counts = await LoadUsageCountsAsync([id]);
        return promotion.ToOrderPromotionDto(usedCount: counts.GetValueOrDefault(id, 0));
    }

    public async Task<OrderPromotionDto> CreateAsync(OrderPromotionUpsertRequestDto request)
    {
        var campaign = await dbContext.PromotionCampaigns.FindAsync(request.CampaignId)
            ?? throw new BadRequestException($"Đợt khuyến mãi (ID = {request.CampaignId}) không tồn tại.");

        if (campaign.EndDate < DateTime.UtcNow)
        {
            throw new BadRequestException("Không thể thêm khuyến mãi vào đợt đã kết thúc.");
        }

        var promotion = new OrderPromotion
        {
            CampaignId = campaign.CampaignId,
            Name = request.Name.Trim(),
            Description = request.Description?.Trim(),
            MinOrderValue = request.MinOrderValue,
            MaxDiscountAmount = request.MaxDiscountAmount,
            DiscountType = request.DiscountType.ToUpperInvariant(),
            DiscountValue = request.DiscountValue,
            IsActive = request.IsActive,
            CreatedAt = DateTime.UtcNow
        };

        dbContext.OrderPromotions.Add(promotion);
        await dbContext.SaveChangesAsync();
        cache.RemoveByPrefix(CacheKeys.Promotions.Prefix);

        return (await GetByIdAsync(promotion.OrderPromotionId))!;
    }

    public async Task<OrderPromotionDto?> UpdateAsync(int id, OrderPromotionUpsertRequestDto request)
    {
        var promotion = await dbContext.OrderPromotions
            .Include(p => p.Campaign)
            .FirstOrDefaultAsync(p => p.OrderPromotionId == id);

        if (promotion == null) return null;

        var now = DateTime.UtcNow;
        if (promotion.Campaign.EndDate < now)
        {
            throw new BadRequestException("Đợt khuyến mãi đã kết thúc, không thể chỉnh sửa ưu đãi con.");
        }

        if (promotion.CampaignId != request.CampaignId)
        {
            var targetCampaign = await dbContext.PromotionCampaigns.FindAsync(request.CampaignId)
                ?? throw new BadRequestException($"Đợt khuyến mãi (ID = {request.CampaignId}) không tồn tại.");
            if (targetCampaign.EndDate < now)
            {
                throw new BadRequestException("Không thể chuyển sang đợt khuyến mãi đã kết thúc.");
            }
            promotion.CampaignId = targetCampaign.CampaignId;
        }

        var newDiscountType = request.DiscountType.ToUpperInvariant();
        var rulesChanged = promotion.DiscountType != newDiscountType ||
                           promotion.DiscountValue != request.DiscountValue ||
                           promotion.MinOrderValue != request.MinOrderValue ||
                           promotion.MaxDiscountAmount != request.MaxDiscountAmount;

        if (rulesChanged && now >= promotion.Campaign.StartDate)
        {
            var effectivelyActive = promotion.IsActive && promotion.Campaign.IsActive;
            var usedCount = (await LoadUsageCountsAsync([id])).GetValueOrDefault(id, 0);
            if (effectivelyActive && usedCount > 0)
            {
                throw new BadRequestException(
                    $"Ưu đãi hóa đơn đang hoạt động và đã có {usedCount} đơn hàng áp dụng. Hãy tạm dừng ưu đãi (hoặc đợt khuyến mãi) trước khi đổi mức giảm hoặc điều kiện đơn.");
            }
        }

        promotion.Name = request.Name.Trim();
        promotion.Description = request.Description?.Trim();
        promotion.IsActive = request.IsActive;
        promotion.DiscountType = newDiscountType;
        promotion.DiscountValue = request.DiscountValue;
        promotion.MinOrderValue = request.MinOrderValue;
        promotion.MaxDiscountAmount = request.MaxDiscountAmount;

        await dbContext.SaveChangesAsync();
        cache.RemoveByPrefix(CacheKeys.Promotions.Prefix);

        return await GetByIdAsync(id);
    }

    public async Task<bool> DeleteAsync(int id)
    {
        var promotion = await dbContext.OrderPromotions
            .Include(p => p.Campaign)
            .FirstOrDefaultAsync(p => p.OrderPromotionId == id);

        if (promotion == null) return false;

        if (promotion.Campaign.StartDate <= DateTime.UtcNow)
        {
            throw new BadRequestException("Không thể xóa khuyến mãi thuộc đợt đã hoặc đang diễn ra. Bạn chỉ có thể tắt hoạt động.");
        }

        dbContext.OrderPromotions.Remove(promotion);
        await dbContext.SaveChangesAsync();
        cache.RemoveByPrefix(CacheKeys.Promotions.Prefix);
        return true;
    }

    public async Task<bool?> ToggleActiveAsync(int id)
    {
        var promotion = await dbContext.OrderPromotions
            .Include(p => p.Campaign)
            .FirstOrDefaultAsync(p => p.OrderPromotionId == id);
        if (promotion == null) return null;

        if (!promotion.IsActive && !promotion.Campaign.IsActive)
        {
            throw new BadRequestException("Đợt khuyến mãi cha đang tạm dừng. Vui lòng kích hoạt đợt cha trước.");
        }

        promotion.IsActive = !promotion.IsActive;
        await dbContext.SaveChangesAsync();
        cache.RemoveByPrefix(CacheKeys.Promotions.Prefix);
        return promotion.IsActive;
    }

    private async Task<Dictionary<int, int>> LoadUsageCountsAsync(IReadOnlyCollection<int> promotionIds)
    {
        if (promotionIds.Count == 0) return new Dictionary<int, int>();

        return await dbContext.Orders
            .AsNoTracking()
            .Where(o => o.OrderPromotionId != null
                     && promotionIds.Contains(o.OrderPromotionId.Value)
                     && o.OrderStatus != OrderStatus.CANCELLED
                     && o.OrderStatus != OrderStatus.RETURNED)
            .GroupBy(o => o.OrderPromotionId!.Value)
            .Select(g => new { PromoId = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.PromoId, x => x.Count);
    }
}
