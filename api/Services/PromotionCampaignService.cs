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

public class PromotionCampaignService(AppDbContext dbContext, ICacheService cache) : IPromotionCampaignService
{
    public async Task<IEnumerable<PromotionCampaignBaseDto>> GetAllAsync(
        bool? isActive = null,
        PromotionStatus? status = null,
        string? search = null)
    {
        var now = DateTime.UtcNow;
        var query = dbContext.PromotionCampaigns.AsNoTracking();

        if (isActive.HasValue)
        {
            query = query.Where(c => c.IsActive == isActive.Value);
        }

        if (status.HasValue)
        {
            query = status.Value switch
            {
                PromotionStatus.UPCOMING => query.Where(c => c.StartDate > now),
                PromotionStatus.ACTIVE => query.Where(c => c.StartDate <= now && c.EndDate >= now),
                PromotionStatus.EXPIRED => query.Where(c => c.EndDate < now),
                _ => query
            };
        }

        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim().ToLower();
            if (TryParseCampaignCodeSearchId(term, out var searchId))
            {
                query = query.Where(c =>
                    c.CampaignId == searchId ||
                    c.Name.ToLower().Contains(term) ||
                    (c.Description != null && c.Description.ToLower().Contains(term)));
            }
            else
            {
                query = query.Where(c =>
                    c.Name.ToLower().Contains(term) ||
                    (c.Description != null && c.Description.ToLower().Contains(term)));
            }
        }

        var rows = await query
            .OrderByDescending(c => c.CreatedAt)
            .Select(c => new
            {
                Campaign = c,
                ProductCount = c.ProductPromotions.Count(),
                OrderCount = c.OrderPromotions.Count(),
                VoucherCount = c.Vouchers.Count()
            })
            .ToListAsync();

        return rows.Select(r => r.Campaign.ToCampaignBaseDto(
            now,
            r.ProductCount,
            r.OrderCount,
            r.VoucherCount));
    }

    public async Task<PromotionCampaignDetailDto?> GetByIdAsync(int id)
    {
        var campaign = await dbContext.PromotionCampaigns
            .Include(c => c.ProductPromotions)
                .ThenInclude(p => p.Variants)
            .Include(c => c.OrderPromotions)
            .Include(c => c.Vouchers)
                .ThenInclude(v => v.UserVouchers)
            .AsNoTracking()
            .FirstOrDefaultAsync(c => c.CampaignId == id);

        if (campaign == null) return null;

        var now = DateTime.UtcNow;
        var productIds = campaign.ProductPromotions.Select(p => p.ProductPromotionId).ToList();
        var orderIds = campaign.OrderPromotions.Select(o => o.OrderPromotionId).ToList();

        var productCounts = productIds.Count == 0
            ? new Dictionary<int, int>()
            : await dbContext.OrderItems
                .AsNoTracking()
                .Where(oi => oi.PromotionId != null
                          && productIds.Contains(oi.PromotionId.Value)
                          && oi.Order.OrderStatus != OrderStatus.CANCELLED
                          && oi.Order.OrderStatus != OrderStatus.RETURNED)
                .Select(oi => new { PromoId = oi.PromotionId!.Value, oi.OrderId })
                .Distinct()
                .GroupBy(x => x.PromoId)
                .Select(g => new { PromoId = g.Key, Count = g.Count() })
                .ToDictionaryAsync(x => x.PromoId, x => x.Count);

        var orderCounts = orderIds.Count == 0
            ? new Dictionary<int, int>()
            : await dbContext.Orders
                .AsNoTracking()
                .Where(o => o.OrderPromotionId != null
                         && orderIds.Contains(o.OrderPromotionId.Value)
                         && o.OrderStatus != OrderStatus.CANCELLED
                         && o.OrderStatus != OrderStatus.RETURNED)
                .GroupBy(o => o.OrderPromotionId!.Value)
                .Select(g => new { PromoId = g.Key, Count = g.Count() })
                .ToDictionaryAsync(x => x.PromoId, x => x.Count);

        var productDtos = campaign.ProductPromotions
            .OrderByDescending(p => p.CreatedAt)
            .Select(p =>
            {
                p.Campaign = campaign;
                return p.ToProductPromotionBaseDto(now, p.Variants.Count, productCounts.GetValueOrDefault(p.ProductPromotionId, 0));
            })
            .ToList();

        var orderDtos = campaign.OrderPromotions
            .OrderByDescending(o => o.CreatedAt)
            .Select(o =>
            {
                o.Campaign = campaign;
                return o.ToOrderPromotionDto(now, orderCounts.GetValueOrDefault(o.OrderPromotionId, 0));
            })
            .ToList();

        var voucherDtos = campaign.Vouchers
            .OrderByDescending(v => v.CreatedAt)
            .Select(v =>
            {
                v.Campaign = campaign;
                return v.ToVoucherDetailDto(now);
            })
            .ToList();

        return new PromotionCampaignDetailDto
        {
            CampaignId = campaign.CampaignId,
            Name = campaign.Name,
            Description = campaign.Description,
            StartDate = campaign.StartDate,
            EndDate = campaign.EndDate,
            IsActive = campaign.IsActive,
            CreatedAt = campaign.CreatedAt,
            Status = campaign.GetCampaignStatus(now),
            ProductPromotionCount = productDtos.Count,
            OrderPromotionCount = orderDtos.Count,
            VoucherCount = voucherDtos.Count,
            ProductPromotions = productDtos,
            OrderPromotions = orderDtos,
            Vouchers = voucherDtos
        };
    }

    public async Task<PromotionCampaignDetailDto> CreateAsync(PromotionCampaignUpsertRequestDto request)
    {
        var campaign = new PromotionCampaign
        {
            Name = request.Name.Trim(),
            Description = request.Description?.Trim(),
            StartDate = DateTimeHelper.NormalizeToUtc(request.StartDate),
            EndDate = DateTimeHelper.NormalizeToUtc(request.EndDate),
            IsActive = request.IsActive,
            CreatedAt = DateTime.UtcNow
        };

        dbContext.PromotionCampaigns.Add(campaign);
        await dbContext.SaveChangesAsync();
        InvalidateCaches();

        return (await GetByIdAsync(campaign.CampaignId))!;
    }

    public async Task<PromotionCampaignDetailDto?> UpdateAsync(int id, PromotionCampaignUpsertRequestDto request)
    {
        var campaign = await dbContext.PromotionCampaigns.FindAsync(id);
        if (campaign == null) return null;

        var now = DateTime.UtcNow;
        if (campaign.EndDate < now)
        {
            throw new BadRequestException("Đợt khuyến mãi đã kết thúc, không thể chỉnh sửa.");
        }

        var newStartDate = DateTimeHelper.NormalizeToUtc(request.StartDate);
        var newEndDate = DateTimeHelper.NormalizeToUtc(request.EndDate);

        if (campaign.StartDate <= now && campaign.EndDate >= now &&
            (newStartDate - campaign.StartDate).Duration() > TimeSpan.FromSeconds(1))
        {
            throw new BadRequestException("Đợt khuyến mãi đang diễn ra không thể dời ngày bắt đầu.");
        }

        var wasActive = campaign.IsActive;
        campaign.Name = request.Name.Trim();
        campaign.Description = request.Description?.Trim();
        campaign.EndDate = newEndDate;
        campaign.IsActive = request.IsActive;

        if (now < campaign.StartDate)
        {
            campaign.StartDate = newStartDate;
        }

        await dbContext.SaveChangesAsync();
        if (wasActive != request.IsActive)
        {
            await SetChildrenActiveAsync(id, request.IsActive);
        }

        InvalidateCaches();

        return await GetByIdAsync(id);
    }

    public async Task<bool?> ToggleActiveAsync(int id)
    {
        var campaign = await dbContext.PromotionCampaigns.FindAsync(id);
        if (campaign == null) return null;

        campaign.IsActive = !campaign.IsActive;
        await dbContext.SaveChangesAsync();
        await SetChildrenActiveAsync(id, campaign.IsActive);
        InvalidateCaches();

        return campaign.IsActive;
    }

    private async Task SetChildrenActiveAsync(int campaignId, bool isActive)
    {
        await dbContext.ProductPromotions
            .Where(p => p.CampaignId == campaignId)
            .ExecuteUpdateAsync(s => s.SetProperty(p => p.IsActive, isActive));

        await dbContext.OrderPromotions
            .Where(o => o.CampaignId == campaignId)
            .ExecuteUpdateAsync(s => s.SetProperty(o => o.IsActive, isActive));

        await dbContext.Vouchers
            .Where(v => v.CampaignId == campaignId)
            .ExecuteUpdateAsync(s => s.SetProperty(v => v.IsActive, isActive));
    }

    public async Task<bool> DeleteAsync(int id)
    {
        var campaign = await dbContext.PromotionCampaigns
            .Include(c => c.ProductPromotions)
            .Include(c => c.OrderPromotions)
            .Include(c => c.Vouchers)
            .FirstOrDefaultAsync(c => c.CampaignId == id);

        if (campaign == null) return false;

        if (campaign.ProductPromotions.Count > 0 || campaign.OrderPromotions.Count > 0 || campaign.Vouchers.Count > 0)
        {
            throw new BadRequestException("Đợt khuyến mãi vẫn còn ưu đãi con bên trong. Hãy xóa hoặc chuyển các ưu đãi con trước khi xóa đợt.");
        }

        if (campaign.StartDate <= DateTime.UtcNow)
        {
            throw new BadRequestException("Không thể xóa đợt khuyến mãi đã hoặc đang diễn ra. Bạn chỉ có thể tạm dừng hoạt động.");
        }

        dbContext.PromotionCampaigns.Remove(campaign);
        await dbContext.SaveChangesAsync();
        InvalidateCaches();
        return true;
    }

    private static bool TryParseCampaignCodeSearchId(string normalizedSearch, out int campaignId)
    {
        campaignId = 0;
        if (!normalizedSearch.StartsWith("ct", StringComparison.OrdinalIgnoreCase)) return false;
        return int.TryParse(normalizedSearch[2..].TrimStart('-'), out campaignId) && campaignId > 0;
    }

    private void InvalidateCaches()
    {
        cache.RemoveByPrefix(CacheKeys.Promotions.Prefix);
        cache.RemoveByPrefix(CacheKeys.Vouchers.Prefix);
        cache.RemoveByPrefix(CacheKeys.Products.Prefix);
    }
}
