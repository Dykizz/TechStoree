using Microsoft.EntityFrameworkCore;
using WebBanHang.Api.Common;
using WebBanHang.Api.Data;
using WebBanHang.Api.DTOs.Promotions;
using WebBanHang.Api.Enums;
using WebBanHang.Api.Exceptions;
using WebBanHang.Api.Extensions;
using WebBanHang.Api.Models;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Services;

public class ProductPromotionService(AppDbContext dbContext) : IProductPromotionService
{
    public async Task<IEnumerable<ProductPromotionBaseDto>> GetAllAsync(PromotionQueryFilter? filter = null)
    {
        var now = DateTime.UtcNow;
        var query = dbContext.ProductPromotions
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

            if (filter.FromDate.HasValue)
            {
                var fromUtc = DateTimeHelper.NormalizeFilterFromUtc(filter.FromDate.Value);
                query = query.Where(p => p.Campaign.EndDate >= fromUtc);
            }

            if (filter.ToDate.HasValue)
            {
                var toUtc = DateTimeHelper.NormalizeFilterToUtc(filter.ToDate.Value);
                query = query.Where(p => p.Campaign.StartDate <= toUtc);
            }

            if (!string.IsNullOrWhiteSpace(filter.Search))
            {
                var search = filter.Search.Trim().ToLower();
                if (TryParseCodeSearchId(search, "sp", out var searchId))
                {
                    query = query.Where(p =>
                        p.ProductPromotionId == searchId ||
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

        var list = await query
            .OrderByDescending(p => p.CreatedAt)
            .Select(p => new
            {
                Promotion = p,
                VariantCount = p.Variants.Count()
            })
            .ToListAsync();

        var promoIds = list.Select(x => x.Promotion.ProductPromotionId).ToList();
        var usageCounts = await LoadUsageCountsAsync(promoIds);

        return list.Select(x =>
            x.Promotion.ToProductPromotionBaseDto(
                now,
                x.VariantCount,
                usageCounts.GetValueOrDefault(x.Promotion.ProductPromotionId, 0)));
    }

    public async Task<ProductPromotionDetailDto?> GetByIdAsync(int id)
    {
        var promotion = await dbContext.ProductPromotions
            .Include(p => p.Campaign)
            .Include(p => p.Variants)
                .ThenInclude(v => v.Product)
            .AsNoTracking()
            .FirstOrDefaultAsync(p => p.ProductPromotionId == id);

        if (promotion == null) return null;

        var counts = await LoadUsageCountsAsync([id]);
        return promotion.ToProductPromotionDetailDto(usedCount: counts.GetValueOrDefault(id, 0));
    }

    public async Task<ProductPromotionDetailDto> CreateAsync(ProductPromotionUpsertRequestDto request)
    {
        var campaign = await dbContext.PromotionCampaigns.FindAsync(request.CampaignId)
            ?? throw new BadRequestException($"Đợt khuyến mãi (ID = {request.CampaignId}) không tồn tại.");

        if (campaign.EndDate < DateTime.UtcNow)
        {
            throw new BadRequestException("Không thể thêm khuyến mãi vào đợt đã kết thúc.");
        }

        var promotion = new ProductPromotion
        {
            CampaignId = campaign.CampaignId,
            Name = request.Name.Trim(),
            Description = request.Description?.Trim(),
            DiscountType = request.DiscountType.ToUpperInvariant(),
            DiscountValue = request.DiscountValue,
            IsActive = request.IsActive,
            CreatedAt = DateTime.UtcNow
        };

        if (request.VariantIds is { Count: > 0 })
        {
            var variants = await dbContext.ProductVariants
                .Where(v => request.VariantIds.Contains(v.VariantId))
                .ToListAsync();
            foreach (var variant in variants)
            {
                promotion.Variants.Add(variant);
            }
        }

        dbContext.ProductPromotions.Add(promotion);
        await dbContext.SaveChangesAsync();

        return (await GetByIdAsync(promotion.ProductPromotionId))!;
    }

    public async Task<ProductPromotionDetailDto?> UpdateAsync(int id, ProductPromotionUpsertRequestDto request)
    {
        var promotion = await dbContext.ProductPromotions
            .Include(p => p.Campaign)
            .Include(p => p.Variants)
            .FirstOrDefaultAsync(p => p.ProductPromotionId == id);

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
        var discountChanged = promotion.DiscountType != newDiscountType ||
                              promotion.DiscountValue != request.DiscountValue;

        if (discountChanged && now >= promotion.Campaign.StartDate)
        {
            var effectivelyActive = promotion.IsActive && promotion.Campaign.IsActive;
            var usedCount = (await LoadUsageCountsAsync([id])).GetValueOrDefault(id, 0);
            if (effectivelyActive && usedCount > 0)
            {
                throw new BadRequestException(
                    $"Ưu đãi đang hoạt động và đã có {usedCount} đơn hàng áp dụng. Hãy tạm dừng ưu đãi (hoặc đợt khuyến mãi) trước khi đổi mức giảm.");
            }
        }

        promotion.Name = request.Name.Trim();
        promotion.Description = request.Description?.Trim();
        promotion.IsActive = request.IsActive;
        promotion.DiscountType = newDiscountType;
        promotion.DiscountValue = request.DiscountValue;

        if (request.VariantIds != null)
        {
            promotion.Variants.Clear();
            if (request.VariantIds.Count > 0)
            {
                var variants = await dbContext.ProductVariants
                    .Where(v => request.VariantIds.Contains(v.VariantId))
                    .ToListAsync();
                foreach (var v in variants)
                {
                    promotion.Variants.Add(v);
                }
            }
        }

        await dbContext.SaveChangesAsync();
        return await GetByIdAsync(id);
    }

    public async Task<bool> DeleteAsync(int id)
    {
        var promotion = await dbContext.ProductPromotions
            .Include(p => p.Campaign)
            .FirstOrDefaultAsync(p => p.ProductPromotionId == id);

        if (promotion == null) return false;

        if (promotion.Campaign.StartDate <= DateTime.UtcNow)
        {
            throw new BadRequestException("Không thể xóa khuyến mãi thuộc đợt đã hoặc đang diễn ra. Bạn chỉ có thể tắt hoạt động.");
        }

        dbContext.ProductPromotions.Remove(promotion);
        await dbContext.SaveChangesAsync();
        return true;
    }

    public async Task<bool?> ToggleActiveAsync(int id)
    {
        var promotion = await dbContext.ProductPromotions
            .Include(p => p.Campaign)
            .FirstOrDefaultAsync(p => p.ProductPromotionId == id);
        if (promotion == null) return null;

        if (!promotion.IsActive && !promotion.Campaign.IsActive)
        {
            throw new BadRequestException("Đợt khuyến mãi cha đang tạm dừng. Vui lòng kích hoạt đợt cha trước.");
        }

        promotion.IsActive = !promotion.IsActive;
        await dbContext.SaveChangesAsync();
        return promotion.IsActive;
    }

    private async Task<Dictionary<int, int>> LoadUsageCountsAsync(IReadOnlyCollection<int> promotionIds)
    {
        if (promotionIds.Count == 0) return new Dictionary<int, int>();

        return await dbContext.OrderItems
            .AsNoTracking()
            .Where(oi => oi.PromotionId != null
                      && promotionIds.Contains(oi.PromotionId.Value)
                      && oi.Order.OrderStatus != OrderStatus.CANCELLED
                      && oi.Order.OrderStatus != OrderStatus.RETURNED)
            .Select(oi => new { PromoId = oi.PromotionId!.Value, oi.OrderId })
            .Distinct()
            .GroupBy(x => x.PromoId)
            .Select(g => new { PromoId = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.PromoId, x => x.Count);
    }

    private static bool TryParseCodeSearchId(string normalizedSearch, string prefix, out int id)
    {
        id = 0;
        if (!normalizedSearch.StartsWith(prefix, StringComparison.OrdinalIgnoreCase)) return false;
        return int.TryParse(normalizedSearch[prefix.Length..].TrimStart('-'), out id) && id > 0;
    }
}
