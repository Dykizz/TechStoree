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

public class PromotionService(AppDbContext dbContext) : IPromotionService
{
    public async Task<IEnumerable<PromotionBaseDto>> GetAllPromotionsAsync(PromotionQueryFilter? filter = null)
    {
        var now = DateTime.UtcNow;
        var query = dbContext.Promotions.AsNoTracking();

        if (filter != null)
        {
            // 1. Lọc theo trạng thái kích hoạt do Quản trị viên cấu hình (bật/tắt)
            if (filter.IsActive.HasValue)
            {
                query = query.Where(p => p.IsActive == filter.IsActive.Value);
            }

            // 2. Lọc theo trạng thái thời gian (Enum Status: UPCOMING, ACTIVE, EXPIRED)
            if (filter.Status.HasValue)
            {
                query = filter.Status.Value switch
                {
                    PromotionStatus.UPCOMING => query.Where(p => p.StartDate > now),
                    PromotionStatus.ACTIVE => query.Where(p => p.StartDate <= now && p.EndDate >= now),
                    PromotionStatus.EXPIRED => query.Where(p => p.EndDate < now),
                    _ => query
                };
            }

            // 3. Lọc theo khoảng thời gian có hiệu lực
            if (filter.FromDate.HasValue)
            {
                var fromUtc = DateTimeHelper.NormalizeFilterFromUtc(filter.FromDate.Value);
                query = query.Where(p => p.EndDate >= fromUtc);
            }

            if (filter.ToDate.HasValue)
            {
                var toUtc = DateTimeHelper.NormalizeFilterToUtc(filter.ToDate.Value);
                query = query.Where(p => p.StartDate <= toUtc);
            }

            // 4. Tìm kiếm theo mã khuyến mãi (KM0001), tên hoặc mô tả
            if (!string.IsNullOrWhiteSpace(filter.Search))
            {
                var search = filter.Search.Trim().ToLower();
                if (TryParsePromotionCodeSearchId(search, out var searchPromotionId))
                {
                    query = query.Where(p =>
                        p.PromotionId == searchPromotionId ||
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

            // 5. Lọc theo phạm vi áp dụng (PRODUCT | ORDER)
            if (!string.IsNullOrWhiteSpace(filter.Scope))
            {
                var scope = filter.Scope.Trim().ToUpperInvariant();
                query = query.Where(p => p.Scope == scope);
            }
        }

        // Tối ưu hiệu năng: Không include Product/Variant vào danh sách, chỉ đếm số lượng biến thể
        var list = await query
            .OrderByDescending(p => p.CreatedAt)
            .Select(p => new
            {
                Promotion = p,
                VariantCount = p.Variants.Count()
            })
            .ToListAsync();

        var orderPromoIds = list
            .Where(x => string.Equals(x.Promotion.Scope, "ORDER", StringComparison.OrdinalIgnoreCase))
            .Select(x => x.Promotion.PromotionId)
            .ToList();
        var productPromoIds = list
            .Where(x => !string.Equals(x.Promotion.Scope, "ORDER", StringComparison.OrdinalIgnoreCase))
            .Select(x => x.Promotion.PromotionId)
            .ToList();

        var orderPromoCounts = await LoadOrderPromotionUsageCountsAsync(orderPromoIds);
        var productPromoCounts = await LoadProductPromotionUsageCountsAsync(productPromoIds);

        return list.Select(x =>
        {
            var isOrderScope = string.Equals(x.Promotion.Scope, "ORDER", StringComparison.OrdinalIgnoreCase);
            var countsMap = isOrderScope ? orderPromoCounts : productPromoCounts;
            var usedCount = countsMap.GetValueOrDefault(x.Promotion.PromotionId, 0);
            return x.Promotion.ToPromotionBaseDto(now, x.VariantCount, usedCount);
        });
    }

    public async Task<PromotionDetailDto?> GetPromotionByIdAsync(int id)
    {
        // Khi xem chi tiết một khuyến mãi cụ thể mới include đầy đủ biến thể và sản phẩm
        var promotion = await dbContext.Promotions
            .Include(p => p.Variants)
                .ThenInclude(v => v.Product)
            .AsNoTracking()
            .FirstOrDefaultAsync(p => p.PromotionId == id);

        if (promotion == null) return null;

        var isOrderScope = string.Equals(promotion.Scope, "ORDER", StringComparison.OrdinalIgnoreCase);
        var counts = isOrderScope
            ? await LoadOrderPromotionUsageCountsAsync([id])
            : await LoadProductPromotionUsageCountsAsync([id]);
        var usedCount = counts.GetValueOrDefault(id, 0);

        return promotion.ToPromotionDetailDto(usedCount: usedCount);
    }

    private async Task<Dictionary<int, int>> LoadOrderPromotionUsageCountsAsync(
        IReadOnlyCollection<int> orderPromotionIds)
    {
        if (orderPromotionIds.Count == 0)
        {
            return new Dictionary<int, int>();
        }

        return await dbContext.Orders
            .AsNoTracking()
            .Where(o => o.OrderPromotionId != null
                     && orderPromotionIds.Contains(o.OrderPromotionId.Value)
                     && o.OrderStatus != OrderStatus.CANCELLED
                     && o.OrderStatus != OrderStatus.RETURNED)
            .GroupBy(o => o.OrderPromotionId!.Value)
            .Select(g => new { PromoId = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.PromoId, x => x.Count);
    }

    private async Task<Dictionary<int, int>> LoadProductPromotionUsageCountsAsync(
        IReadOnlyCollection<int> productPromotionIds)
    {
        if (productPromotionIds.Count == 0)
        {
            return new Dictionary<int, int>();
        }

        return await dbContext.OrderItems
            .AsNoTracking()
            .Where(oi => oi.PromotionId != null
                      && productPromotionIds.Contains(oi.PromotionId.Value)
                      && oi.Order.OrderStatus != OrderStatus.CANCELLED
                      && oi.Order.OrderStatus != OrderStatus.RETURNED)
            .Select(oi => new { PromoId = oi.PromotionId!.Value, oi.OrderId })
            .Distinct()
            .GroupBy(x => x.PromoId)
            .Select(g => new { PromoId = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.PromoId, x => x.Count);
    }

    private static bool TryParsePromotionCodeSearchId(string normalizedSearch, out int promotionId)
    {
        promotionId = 0;
        if (!normalizedSearch.StartsWith("km", StringComparison.OrdinalIgnoreCase))
        {
            return false;
        }

        var numericPart = normalizedSearch[2..].TrimStart('-');
        return int.TryParse(numericPart, out promotionId) && promotionId > 0;
    }

    public async Task<PromotionDetailDto> CreatePromotionAsync(PromotionUpsertRequestDto request)
    {
        var normalizedScope = string.IsNullOrWhiteSpace(request.Scope)
            ? "PRODUCT"
            : request.Scope.Trim().ToUpperInvariant();

        var promotion = new Promotion
        {
            Name = request.Name.Trim(),
            Description = request.Description?.Trim(),
            Scope = normalizedScope,
            MinOrderValue = normalizedScope == "ORDER" ? request.MinOrderValue : 0m,
            MaxDiscountAmount = normalizedScope == "ORDER" ? request.MaxDiscountAmount : null,
            DiscountType = request.DiscountType.ToUpperInvariant(),
            DiscountValue = request.DiscountValue,
            StartDate = DateTimeHelper.NormalizeToUtc(request.StartDate),
            EndDate = DateTimeHelper.NormalizeToUtc(request.EndDate),
            IsActive = request.IsActive,
            CreatedAt = DateTime.UtcNow
        };

        if (normalizedScope == "PRODUCT" && request.VariantIds != null && request.VariantIds.Count > 0)
        {
            var variants = await dbContext.ProductVariants
                .Where(v => request.VariantIds.Contains(v.VariantId))
                .ToListAsync();

            foreach (var variant in variants)
            {
                promotion.Variants.Add(variant);
            }
        }

        dbContext.Promotions.Add(promotion);
        await dbContext.SaveChangesAsync();

        return (await GetPromotionByIdAsync(promotion.PromotionId))!;
    }

    public async Task<PromotionDetailDto?> UpdatePromotionAsync(int id, PromotionUpsertRequestDto request)
    {
        var promotion = await dbContext.Promotions
            .Include(p => p.Variants)
            .FirstOrDefaultAsync(p => p.PromotionId == id);

        if (promotion == null) return null;

        var now = DateTime.UtcNow;

        // 1. Nếu chiến dịch đã kết thúc (EXPIRED) -> Khóa dữ liệu lịch sử, không cho phép chỉnh sửa
        if (promotion.EndDate < now)
        {
            throw new BadRequestException("Chiến dịch đã kết thúc trong quá khứ, không thể chỉnh sửa. Hãy tạo chiến dịch mới.");
        }

        var newStartDate = DateTimeHelper.NormalizeToUtc(request.StartDate);
        var newEndDate = DateTimeHelper.NormalizeToUtc(request.EndDate);

        var newScope = string.IsNullOrWhiteSpace(request.Scope)
            ? promotion.Scope
            : request.Scope.Trim().ToUpperInvariant();

        // 2. Nếu chiến dịch đang diễn ra (ACTIVE)
        if (promotion.StartDate <= now && promotion.EndDate >= now)
        {
            // Không được thay đổi hoặc dời ngày bắt đầu khi chiến dịch đã/đang chạy
            if (newStartDate != promotion.StartDate)
            {
                throw new BadRequestException("Chiến dịch đang diễn ra không thể thay đổi hoặc dời ngày bắt đầu về tương lai.");
            }

            // Không cho phép đổi loại giảm giá hoặc mức giảm giá khi chiến dịch đang chạy (tránh xung đột giá bán)
            var newDiscountType = request.DiscountType.ToUpperInvariant();
            if (promotion.Scope != newScope ||
                promotion.DiscountType != newDiscountType ||
                promotion.DiscountValue != request.DiscountValue ||
                (promotion.Scope == "ORDER" && (promotion.MinOrderValue != request.MinOrderValue || promotion.MaxDiscountAmount != request.MaxDiscountAmount)))
            {
                throw new BadRequestException("Không thể thay đổi mức giảm giá hoặc điều kiện đơn hàng khi chiến dịch đang diễn ra. Hãy tắt chiến dịch hiện tại và tạo chiến dịch mới.");
            }
        }

        // Cập nhật thông tin cơ bản
        promotion.Name = request.Name.Trim();
        promotion.Description = request.Description?.Trim();
        promotion.EndDate = newEndDate;
        promotion.IsActive = request.IsActive;

        // Đối với chiến dịch chưa diễn ra (UPCOMING), cho phép cập nhật ngày bắt đầu, phạm vi và mức giảm
        if (now < promotion.StartDate)
        {
            promotion.StartDate = newStartDate;
            promotion.Scope = newScope;
            promotion.MinOrderValue = newScope == "ORDER" ? request.MinOrderValue : 0m;
            promotion.MaxDiscountAmount = newScope == "ORDER" ? request.MaxDiscountAmount : null;
            promotion.DiscountType = request.DiscountType.ToUpperInvariant();
            promotion.DiscountValue = request.DiscountValue;
        }

        // Cập nhật danh sách biến thể tham gia (chỉ áp dụng cho Scope = PRODUCT)
        if (promotion.Scope == "ORDER")
        {
            promotion.Variants.Clear();
        }
        else if (request.VariantIds != null)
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
        return await GetPromotionByIdAsync(id);
    }

    public async Task<bool> DeletePromotionAsync(int id)
    {
        var promotion = await dbContext.Promotions.FindAsync(id);
        if (promotion == null) return false;

        var now = DateTime.UtcNow;

        // Nếu chiến dịch đã hoặc đang diễn ra (StartDate <= now), không được xóa cứng để bảo vệ dữ liệu lịch sử và đối soát
        if (promotion.StartDate <= now)
        {
            throw new BadRequestException("Không thể xóa chiến dịch đã hoặc đang diễn ra. Bạn chỉ có thể tắt hoạt động (IsActive = false).");
        }

        dbContext.Promotions.Remove(promotion);
        await dbContext.SaveChangesAsync();
        return true;
    }

    public async Task<bool?> ToggleActiveAsync(int id)
    {
        var promotion = await dbContext.Promotions.FindAsync(id);
        if (promotion == null) return null;

        promotion.IsActive = !promotion.IsActive;
        await dbContext.SaveChangesAsync();
        return promotion.IsActive;
    }
}
