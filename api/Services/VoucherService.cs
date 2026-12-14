using Microsoft.EntityFrameworkCore;
using WebBanHang.Api.Common;
using WebBanHang.Api.Data;
using WebBanHang.Api.DTOs.Vouchers;
using WebBanHang.Api.Exceptions;
using WebBanHang.Api.Extensions;
using WebBanHang.Api.Models;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Services;

public class VoucherService(AppDbContext dbContext) : IVoucherService
{
    public async Task<PagedResult<VoucherBaseDto>> GetAllVouchersAsync(VoucherQueryFilter? filter = null)
    {
        var now = DateTime.UtcNow;
        var query = dbContext.Vouchers
            .Include(v => v.Campaign)
            .AsNoTracking();

        var pagination = filter ?? new VoucherQueryFilter();

        if (filter != null)
        {
            if (filter.IsActive.HasValue)
            {
                query = filter.IsActive.Value
                    ? query.Where(v => v.IsActive && v.Campaign.IsActive)
                    : query.Where(v => !v.IsActive || !v.Campaign.IsActive);
            }

            if (filter.IsPublic.HasValue)
            {
                query = query.Where(v => v.IsPublic == filter.IsPublic.Value);
            }

            if (filter.Status.HasValue)
            {
                query = filter.Status.Value switch
                {
                    VoucherCampaignStatus.UPCOMING => query.Where(v => v.Campaign.StartDate > now),
                    VoucherCampaignStatus.ACTIVE => query.Where(v => v.Campaign.StartDate <= now && v.Campaign.EndDate >= now),
                    VoucherCampaignStatus.EXPIRED => query.Where(v => v.Campaign.EndDate < now),
                    _ => query
                };
            }

            if (filter.FromDate.HasValue)
            {
                var fromUtc = DateTimeHelper.NormalizeFilterFromUtc(filter.FromDate.Value);
                query = query.Where(v => v.Campaign.EndDate >= fromUtc);
            }

            if (filter.ToDate.HasValue)
            {
                var toUtc = DateTimeHelper.NormalizeFilterToUtc(filter.ToDate.Value);
                query = query.Where(v => v.Campaign.StartDate <= toUtc);
            }

            if (!string.IsNullOrWhiteSpace(filter.Search))
            {
                var search = filter.Search.Trim().ToLower();
                query = query.Where(v => v.Code.ToLower().Contains(search) || 
                                         v.Title.ToLower().Contains(search) ||
                                         (v.Description != null && v.Description.ToLower().Contains(search)));
            }
        }

        query = filter?.SortBy?.ToLower() switch
        {
            "code" => filter.IsAscending ? query.OrderBy(v => v.Code) : query.OrderByDescending(v => v.Code),
            "title" => filter.IsAscending ? query.OrderBy(v => v.Title) : query.OrderByDescending(v => v.Title),
            "startdate" => filter.IsAscending ? query.OrderBy(v => v.Campaign.StartDate) : query.OrderByDescending(v => v.Campaign.StartDate),
            "enddate" => filter.IsAscending ? query.OrderBy(v => v.Campaign.EndDate) : query.OrderByDescending(v => v.Campaign.EndDate),
            "discountvalue" => filter.IsAscending ? query.OrderBy(v => v.DiscountValue) : query.OrderByDescending(v => v.DiscountValue),
            "usedcount" => filter.IsAscending ? query.OrderBy(v => v.UsedCount) : query.OrderByDescending(v => v.UsedCount),
            _ => filter != null && filter.IsAscending ? query.OrderBy(v => v.CreatedAt) : query.OrderByDescending(v => v.CreatedAt)
        };

        return await query.ToPagedResultAsync(pagination, v => v.ToVoucherBaseDto(now));
    }

    public async Task<IEnumerable<VoucherBaseDto>> GetAvailableVouchersAsync(int? currentUserId = null)
    {
        var now = DateTime.UtcNow;

        var query = dbContext.Vouchers
            .Include(v => v.Campaign)
            .AsNoTracking()
            .Where(v => v.IsActive &&
                        v.Campaign.IsActive &&
                        v.IsPublic &&
                        v.Campaign.StartDate <= now &&
                        v.Campaign.EndDate >= now &&
                        (!v.UsageLimit.HasValue || v.UsedCount < v.UsageLimit.Value));

        if (currentUserId.HasValue)
        {
            var uid = currentUserId.Value;
            query = query.Where(v =>
                dbContext.UserVouchers.Count(uv => uv.UserId == uid && uv.VoucherId == v.VoucherId && uv.IsUsed) < v.LimitPerUser);
        }

        var list = await query
            .OrderBy(v => v.Campaign.EndDate)
            .ToListAsync();

        return list.Select(v => v.ToVoucherBaseDto(now));
    }

    public async Task<VoucherDetailDto?> GetVoucherByIdAsync(int id)
    {
        var voucher = await dbContext.Vouchers
            .Include(v => v.Campaign)
            .Include(v => v.UserVouchers)
            .AsNoTracking()
            .FirstOrDefaultAsync(v => v.VoucherId == id);

        return voucher?.ToVoucherDetailDto();
    }

    public async Task<VoucherDetailDto> CreateVoucherAsync(VoucherUpsertRequestDto request)
    {
        var campaign = await dbContext.PromotionCampaigns.FindAsync(request.CampaignId)
            ?? throw new BadRequestException($"Đợt khuyến mãi (ID = {request.CampaignId}) không tồn tại.");

        if (campaign.EndDate < DateTime.UtcNow)
        {
            throw new BadRequestException("Không thể thêm voucher vào đợt khuyến mãi đã kết thúc.");
        }

        var code = request.Code.Trim().ToUpperInvariant();

        var codeExists = await dbContext.Vouchers.AnyAsync(v => v.Code == code);
        if (codeExists)
        {
            throw new BadRequestException($"Mã voucher '{code}' đã tồn tại trên hệ thống. Vui lòng chọn mã khác.");
        }

        var voucher = new Voucher
        {
            CampaignId = campaign.CampaignId,
            Code = code,
            Title = request.Title.Trim(),
            Description = request.Description?.Trim(),
            DiscountType = request.DiscountType,
            DiscountValue = request.DiscountValue,
            MinOrderValue = request.MinOrderValue,
            MaxDiscountAmount = request.MaxDiscountAmount,
            UsageLimit = request.UsageLimit,
            LimitPerUser = request.LimitPerUser,
            IsActive = request.IsActive,
            IsPublic = request.IsPublic,
            UsedCount = 0,
            CreatedAt = DateTime.UtcNow
        };

        dbContext.Vouchers.Add(voucher);
        await dbContext.SaveChangesAsync();

        return (await GetVoucherByIdAsync(voucher.VoucherId))!;
    }

    public async Task<VoucherDetailDto?> UpdateVoucherAsync(int id, VoucherUpsertRequestDto request)
    {
        var voucher = await dbContext.Vouchers
            .Include(v => v.Campaign)
            .Include(v => v.UserVouchers)
            .FirstOrDefaultAsync(v => v.VoucherId == id);

        if (voucher == null) return null;

        var now = DateTime.UtcNow;

        if (voucher.Campaign.EndDate < now)
        {
            throw new BadRequestException("Đợt khuyến mãi đã kết thúc trong quá khứ, không thể chỉnh sửa voucher.");
        }

        if (voucher.CampaignId != request.CampaignId)
        {
            var targetCampaign = await dbContext.PromotionCampaigns.FindAsync(request.CampaignId)
                ?? throw new BadRequestException($"Đợt khuyến mãi (ID = {request.CampaignId}) không tồn tại.");
            if (targetCampaign.EndDate < now)
            {
                throw new BadRequestException("Không thể chuyển voucher sang đợt khuyến mãi đã kết thúc.");
            }
            voucher.CampaignId = targetCampaign.CampaignId;
            voucher.Campaign = targetCampaign;
        }

        var newCode = request.Code.Trim().ToUpperInvariant();
        var hasClaimsOrUsage = voucher.UsedCount > 0 || voucher.UserVouchers.Count > 0;

        if (hasClaimsOrUsage)
        {
            if (newCode != voucher.Code)
            {
                throw new BadRequestException(
                    "Không thể đổi mã code vì đã có khách lưu vào ví hoặc sử dụng voucher này.");
            }

            if (voucher.DiscountType != request.DiscountType ||
                voucher.DiscountValue != request.DiscountValue)
            {
                throw new BadRequestException(
                    "Không thể đổi loại hoặc mức giảm giá vì đã có khách lưu vào ví hoặc sử dụng voucher này.");
            }
        }

        if (request.UsageLimit.HasValue && request.UsageLimit.Value < voucher.UsedCount)
        {
            throw new BadRequestException(
                $"Tổng lượt sử dụng ({request.UsageLimit.Value}) không được nhỏ hơn số lượt đã dùng ({voucher.UsedCount}).");
        }

        if (newCode != voucher.Code)
        {
            var codeExists = await dbContext.Vouchers.AnyAsync(v => v.Code == newCode && v.VoucherId != id);
            if (codeExists)
            {
                throw new BadRequestException($"Mã voucher '{newCode}' đã được sử dụng bởi voucher khác.");
            }
        }

        voucher.Title = request.Title.Trim();
        voucher.Description = request.Description?.Trim();
        voucher.MinOrderValue = request.MinOrderValue;
        voucher.MaxDiscountAmount = request.MaxDiscountAmount;
        voucher.UsageLimit = request.UsageLimit;
        voucher.LimitPerUser = request.LimitPerUser;
        voucher.IsActive = request.IsActive;
        voucher.IsPublic = request.IsPublic;

        if (!hasClaimsOrUsage)
        {
            voucher.Code = newCode;
            voucher.DiscountType = request.DiscountType;
            voucher.DiscountValue = request.DiscountValue;
        }

        await dbContext.SaveChangesAsync();
        return await GetVoucherByIdAsync(id);
    }

    public async Task<bool?> ToggleActiveAsync(int id)
    {
        var voucher = await dbContext.Vouchers
            .Include(v => v.Campaign)
            .FirstOrDefaultAsync(v => v.VoucherId == id);
        if (voucher == null) return null;

        if (!voucher.IsActive && !voucher.Campaign.IsActive)
        {
            throw new BadRequestException("Đợt khuyến mãi cha đang tạm dừng. Vui lòng kích hoạt đợt cha trước.");
        }

        voucher.IsActive = !voucher.IsActive;
        await dbContext.SaveChangesAsync();
        return voucher.IsActive;
    }

    public async Task<bool> DeleteVoucherAsync(int id)
    {
        var voucher = await dbContext.Vouchers
            .Include(v => v.Campaign)
            .FirstOrDefaultAsync(v => v.VoucherId == id);
        if (voucher == null) return false;

        var now = DateTime.UtcNow;

        if (voucher.UsedCount > 0)
        {
            throw new BadRequestException("Voucher đã có lượt sử dụng thực tế. Không thể xóa để bảo toàn lịch sử giao dịch. Hãy chuyển trạng thái sang Tắt (IsActive = false).");
        }

        if (voucher.Campaign.StartDate <= now)
        {
            throw new BadRequestException("Không thể xóa voucher thuộc đợt đã hoặc đang diễn ra. Bạn chỉ có thể tắt hoạt động.");
        }

        dbContext.Vouchers.Remove(voucher);
        await dbContext.SaveChangesAsync();
        return true;
    }

    public async Task<ApplyVoucherResponseDto> ApplyVoucherAsync(ApplyVoucherRequestDto request, int? userId = null)
    {
        var code = request.Code.Trim().ToUpperInvariant();
        var voucher = await dbContext.Vouchers
            .Include(v => v.Campaign)
            .AsNoTracking()
            .FirstOrDefaultAsync(v => v.Code == code);

        if (voucher == null)
        {
            return new ApplyVoucherResponseDto
            {
                IsValid = false,
                Message = $"Mã giảm giá '{code}' không tồn tại trên hệ thống."
            };
        }

        if (!voucher.IsActive || !voucher.Campaign.IsActive)
        {
            return new ApplyVoucherResponseDto
            {
                IsValid = false,
                Message = "Mã giảm giá này hiện đang tạm khóa hoặc đã ngưng áp dụng."
            };
        }

        var now = DateTime.UtcNow;

        if (now < voucher.Campaign.StartDate)
        {
            return new ApplyVoucherResponseDto
            {
                IsValid = false,
                Message = $"Mã giảm giá chỉ có hiệu lực từ ngày {DateTimeHelper.ToVietnamTime(voucher.Campaign.StartDate):dd/MM/yyyy HH:mm}."
            };
        }

        if (now > voucher.Campaign.EndDate)
        {
            return new ApplyVoucherResponseDto
            {
                IsValid = false,
                Message = "Mã giảm giá đã hết hạn sử dụng."
            };
        }

        if (voucher.UsageLimit.HasValue && voucher.UsedCount >= voucher.UsageLimit.Value)
        {
            return new ApplyVoucherResponseDto
            {
                IsValid = false,
                Message = "Mã giảm giá đã hết lượt sử dụng trên hệ thống."
            };
        }

        if (request.SubtotalAmount < voucher.MinOrderValue)
        {
            var message = request.SubtotalBeforeOrderPromo.HasValue &&
                          request.SubtotalBeforeOrderPromo.Value >= voucher.MinOrderValue
                ? $"Giá trị đơn sau khuyến mãi hóa đơn còn {request.SubtotalAmount:N0} VNĐ, chưa đạt mức tối thiểu {voucher.MinOrderValue:N0} VNĐ để áp dụng mã này."
                : $"Đơn hàng tối thiểu phải từ {voucher.MinOrderValue:N0} VNĐ để áp dụng mã này.";

            return new ApplyVoucherResponseDto
            {
                IsValid = false,
                Message = message
            };
        }

        // Kiểm tra quyền sở hữu đối với voucher ẩn / riêng tư (thưởng khảo sát, quà tặng hệ thống)
        if (!voucher.IsPublic)
        {
            if (!userId.HasValue)
            {
                return new ApplyVoucherResponseDto
                {
                    IsValid = false,
                    Message = "Vui lòng đăng nhập để sử dụng mã giảm giá độc quyền này."
                };
            }

            var hasUnusedGift = await dbContext.UserVouchers
                .AsNoTracking()
                .AnyAsync(uv => uv.UserId == userId.Value && uv.VoucherId == voucher.VoucherId && !uv.IsUsed);

            if (!hasUnusedGift)
            {
                return new ApplyVoucherResponseDto
                {
                    IsValid = false,
                    Message = "Mã giảm giá này chỉ dành riêng cho khách hàng được tặng thưởng."
                };
            }
        }

        // Kiểm tra giới hạn số lần dùng của từng tài khoản nếu khách đã đăng nhập
        if (userId.HasValue)
        {
            var userUsageCount = await dbContext.UserVouchers
                .CountAsync(uv => uv.UserId == userId.Value && uv.VoucherId == voucher.VoucherId && uv.IsUsed);

            if (userUsageCount >= voucher.LimitPerUser)
            {
                return new ApplyVoucherResponseDto
                {
                    IsValid = false,
                    Message = $"Bạn đã sử dụng hết giới hạn {voucher.LimitPerUser} lần cho mã giảm giá này."
                };
            }
        }

        // Tính toán số tiền giảm giá qua helper dùng chung
        var discountAmount = voucher.CalculateDiscount(request.SubtotalAmount);
        var finalTotal = Math.Max(0, request.SubtotalAmount - discountAmount);

        return new ApplyVoucherResponseDto
        {
            IsValid = true,
            Message = "Áp dụng mã giảm giá thành công.",
            VoucherId = voucher.VoucherId,
            Code = voucher.Code,
            Title = voucher.Title,
            DiscountType = voucher.DiscountType,
            DiscountValue = voucher.DiscountValue,
            DiscountAmount = discountAmount,
            FinalTotal = finalTotal
        };
    }

    public async Task<IEnumerable<UserVoucherItemDto>> GetMyVouchersAsync(int userId, UserVoucherWalletStatus? status = null)
    {
        var now = DateTime.UtcNow;

        var usedCountsByVoucherId = await dbContext.UserVouchers
            .AsNoTracking()
            .Where(uv => uv.UserId == userId && uv.IsUsed)
            .GroupBy(uv => uv.VoucherId)
            .Select(g => new { VoucherId = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.VoucherId, x => x.Count);

        var query = dbContext.UserVouchers
            .Include(uv => uv.Voucher)
                .ThenInclude(v => v.Campaign)
            .Where(uv => uv.UserId == userId)
            .AsNoTracking();

        if (status.HasValue)
        {
            query = status.Value switch
            {
                UserVoucherWalletStatus.USABLE => query.Where(uv =>
                    !uv.IsUsed &&
                    uv.Voucher.IsActive &&
                    uv.Voucher.Campaign.IsActive &&
                    uv.Voucher.Campaign.StartDate <= now &&
                    uv.Voucher.Campaign.EndDate >= now &&
                    (!uv.Voucher.UsageLimit.HasValue || uv.Voucher.UsedCount < uv.Voucher.UsageLimit.Value)),
                UserVoucherWalletStatus.USED => query.Where(uv => uv.IsUsed),
                UserVoucherWalletStatus.EXPIRED => query.Where(uv =>
                    !uv.IsUsed &&
                    (uv.Voucher.Campaign.EndDate < now ||
                     !uv.Voucher.IsActive ||
                     !uv.Voucher.Campaign.IsActive ||
                     (uv.Voucher.UsageLimit.HasValue && uv.Voucher.UsedCount >= uv.Voucher.UsageLimit.Value))),
                _ => query
            };
        }

        var list = await query
            .OrderByDescending(uv => uv.AssignedAt)
            .ToListAsync();

        var mapped = list.Select(uv =>
        {
            usedCountsByVoucherId.TryGetValue(uv.VoucherId, out var userUsedCount);
            return uv.ToUserVoucherItemDto(now, userUsedCount);
        });

        if (status == UserVoucherWalletStatus.USABLE)
        {
            return mapped.Where(dto => dto.IsUsable).ToList();
        }

        return mapped.ToList();
    }

    public async Task<UserVoucherItemDto> ClaimVoucherAsync(int voucherId, int userId)
    {
        var voucher = await dbContext.Vouchers
            .Include(v => v.Campaign)
            .FirstOrDefaultAsync(v => v.VoucherId == voucherId);
        if (voucher == null)
        {
            throw new KeyNotFoundException($"Không tìm thấy voucher với mã ID: {voucherId}.");
        }

        var now = DateTime.UtcNow;

        if (!voucher.IsCurrentlyValid(now))
        {
            throw new BadRequestException("Voucher này hiện không trong thời gian thu thập hoặc đã hết hạn.");
        }

        if (!voucher.IsPublic)
        {
            throw new BadRequestException("Voucher này không hỗ trợ thu thập trực tiếp. Bạn chỉ có thể nhận qua khảo sát hoặc sự kiện đặc quyền.");
        }

        if (voucher.HasReachedUsageLimit())
        {
            throw new BadRequestException("Voucher đã hết lượt phát hành trên hệ thống.");
        }

        // Kiểm tra tổng số lượt khách đã dùng hoặc đang giữ trong ví so với LimitPerUser
        var usedCount = await dbContext.UserVouchers
            .CountAsync(uv => uv.UserId == userId && uv.VoucherId == voucherId && uv.IsUsed);
        var unusedCount = await dbContext.UserVouchers
            .CountAsync(uv => uv.UserId == userId && uv.VoucherId == voucherId && !uv.IsUsed);

        if (usedCount + unusedCount >= voucher.LimitPerUser)
        {
            throw new BadRequestException($"Bạn đã sử dụng hoặc lưu tối đa {voucher.LimitPerUser} lượt cho voucher này.");
        }

        var userVoucher = new UserVoucher
        {
            UserId = userId,
            VoucherId = voucherId,
            AssignedType = VoucherAssignedType.CLAIMED,
            AssignedAt = DateTime.UtcNow,
            IsUsed = false
        };

        dbContext.UserVouchers.Add(userVoucher);
        await dbContext.SaveChangesAsync();

        userVoucher.Voucher = voucher;
        return userVoucher.ToUserVoucherItemDto(now, usedCount);
    }

    public async Task<UserVoucherItemDto?> AwardVoucherAsync(int voucherId, int userId, VoucherAssignedType assignedType = VoucherAssignedType.SURVEY_REWARD)
    {
        var voucher = await dbContext.Vouchers
            .Include(v => v.Campaign)
            .FirstOrDefaultAsync(v => v.VoucherId == voucherId);
        if (voucher == null) return null;

        var now = DateTime.UtcNow;

        // Kiểm tra hiệu lực của Voucher và giới hạn số lượt phát hành của toàn sàn
        if (!voucher.IsCurrentlyValid(now) || voucher.HasReachedUsageLimit())
        {
            return null;
        }

        // Kiểm tra số lượt khách hàng này đã nhận voucher này (để không vượt quá limitPerUser)
        var currentClaims = await dbContext.UserVouchers
            .CountAsync(uv => uv.UserId == userId && uv.VoucherId == voucherId);

        if (currentClaims >= voucher.LimitPerUser)
        {
            return null;
        }

        var userVoucher = new UserVoucher
        {
            UserId = userId,
            VoucherId = voucherId,
            AssignedType = assignedType,
            AssignedAt = now,
            IsUsed = false
        };

        dbContext.UserVouchers.Add(userVoucher);
        await dbContext.SaveChangesAsync();

        userVoucher.Voucher = voucher;
        return userVoucher.ToUserVoucherItemDto(now);
    }
}

