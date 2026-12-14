using System.Linq.Expressions;
using WebBanHang.Api.Common;
using WebBanHang.Api.DTOs.Auth;
using WebBanHang.Api.DTOs.Carts;
using WebBanHang.Api.DTOs.Categories;
using WebBanHang.Api.DTOs.Invoices;
using WebBanHang.Api.DTOs.Orders;
using WebBanHang.Api.DTOs.Products;
using WebBanHang.Api.DTOs.Promotions;
using WebBanHang.Api.DTOs.PurchaseOrders;
using WebBanHang.Api.DTOs.Reviews;
using WebBanHang.Api.DTOs.Suppliers;
using WebBanHang.Api.DTOs.Surveys;
using WebBanHang.Api.DTOs.Users;
using WebBanHang.Api.DTOs.Variants;
using WebBanHang.Api.DTOs.Vouchers;
using WebBanHang.Api.Enums;
using WebBanHang.Api.Models;

namespace WebBanHang.Api.Extensions;

public static class MappingExtensions
{
    // ==========================================
    // USER MAPPINGS
    // ==========================================

    public static List<string> ExtractRoles(this User user) =>
        user.UserRoles?.Select(ur => ur.RoleId.ToString()).Distinct().ToList() ?? new List<string>();

    public static List<string> ExtractPermissions(this User user)
    {
        return user.UserRoles?
            .Where(ur => ur.Role != null)
            .SelectMany(ur => ur.Role!.RolePermissions)
            .Select(rp => rp.PermissionId)
            .Where(pid => AppPermissions.ById.ContainsKey(pid))
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .ToList() ?? new List<string>();
    }

    public static BasicUserDto ToDto(this User user)
    {
        return new BasicUserDto
        {
            UserId = user.UserId,
            Username = user.Username,
            FullName = user.FullName,
            Email = user.Email,
            Roles = user.ExtractRoles(),
            Permissions = user.ExtractPermissions()
        };
    }

    public static UserInfoDto ToInfoDto(this User user)
    {
        return new UserInfoDto
        {
            UserId = user.UserId,
            Username = user.Username,
            Email = user.Email,
            FullName = user.FullName,
            Phone = user.Phone,
            DateOfBirth = user.Customer?.DateOfBirth,
            TechInterest = user.Customer?.TechInterest,
            Address = user.Customer?.Address,
            Roles = user.ExtractRoles(),
            Permissions = user.ExtractPermissions(),
            IsLocked = user.IsLocked,
            CreatedAt = user.CreatedAt
        };
    }

    public static UserDto ToUserDto(this User user)
    {
        var userType = user.Admin != null
            ? UserType.ADMIN
            : (user.Employee != null ? UserType.EMPLOYEE : UserType.CUSTOMER);

        return new UserDto
        {
            UserId = user.UserId,
            Username = user.Username,
            FullName = user.FullName,
            Email = user.Email,
            Phone = user.Phone,
            DateOfBirth = user.Customer?.DateOfBirth,
            TechInterest = user.Customer?.TechInterest,
            Address = user.Customer?.Address,
            EmployeeCode = user.Employee?.EmployeeCode,
            UserType = userType,
            Roles = user.ExtractRoles(),
            Permissions = user.ExtractPermissions(),
            IsLocked = user.IsLocked,
            CreatedAt = user.CreatedAt,
            CreatedByUserId = user.CreatedByUserId
        };
    }

    // ==========================================
    // SUPPLIER & CATEGORY MAPPINGS
    // ==========================================

    public static SupplierDto ToSupplierDto(this Supplier supplier)
    {
        return new SupplierDto
        {
            SupplierId = supplier.SupplierId,
            SupplierName = supplier.SupplierName,
            Phone = supplier.Phone,
            Email = supplier.Email,
            Address = supplier.Address,
            CreatedAt = supplier.CreatedAt,
            DeletedAt = supplier.DeletedAt,
            IsActive = supplier.IsActive
        };
    }

    public static CategoryDto ToCategoryDto(this Category category)
    {
        return new CategoryDto
        {
            CategoryId = category.CategoryId,
            CategoryName = category.CategoryName,
            CreatedAt = category.CreatedAt
        };
    }

    // ==========================================
    // HELPER UTILITIES
    // ==========================================

    public static string? GetDisplayImageUrl(this ProductVariant variant) =>
        !string.IsNullOrWhiteSpace(variant.ImageUrl) ? variant.ImageUrl : variant.Product?.ImageUrl;

    public static (decimal promotionalPrice, decimal discountAmount) CalculatePromotionalPrice(
        decimal originalPrice, string discountType, decimal discountValue)
    {
        if (discountType.Equals("PERCENTAGE", StringComparison.OrdinalIgnoreCase))
        {
            var discount = Math.Round(originalPrice * (discountValue / 100m), 0);
            return (Math.Max(0, originalPrice - discount), discount);
        }
        else
        {
            var discount = Math.Min(originalPrice, discountValue);
            return (Math.Max(0, originalPrice - discount), discount);
        }
    }

    public static ProductPromotion? GetActivePromotion(this ProductVariant variant, DateTime? currentTime = null)
    {
        var now = currentTime ?? DateTime.UtcNow;
        if (variant.Promotions == null || variant.Promotions.Count == 0)
        {
            return null;
        }

        ProductPromotion? bestPromo = null;
        decimal bestDiscount = -1m;

        foreach (var promo in variant.Promotions)
        {
            if (!promo.IsActive ||
                promo.Campaign == null ||
                !promo.Campaign.IsActive ||
                promo.Campaign.StartDate > now ||
                promo.Campaign.EndDate < now)
            {
                continue;
            }

            var (_, discount) = CalculatePromotionalPrice(variant.Price, promo.DiscountType, promo.DiscountValue);
            if (bestPromo == null ||
                discount > bestDiscount ||
                (discount == bestDiscount && promo.ProductPromotionId > bestPromo.ProductPromotionId))
            {
                bestPromo = promo;
                bestDiscount = discount;
            }
        }

        return bestPromo;
    }

    public static VariantPromotionDto? ToVariantPromotionDto(this ProductVariant variant, DateTime? currentTime = null)
    {
        var activePromo = variant.GetActivePromotion(currentTime);
        if (activePromo == null) return null;

        var (calculatedPrice, amount) = CalculatePromotionalPrice(variant.Price, activePromo.DiscountType, activePromo.DiscountValue);
        return new VariantPromotionDto
        {
            HasPromotion = true,
            PromotionId = activePromo.ProductPromotionId,
            PromotionName = activePromo.Name,
            DiscountType = activePromo.DiscountType,
            DiscountValue = activePromo.DiscountValue,
            PromotionalPrice = calculatedPrice,
            DiscountAmount = amount
        };
    }

    // ==========================================
    // PRODUCT & VARIANT MAPPINGS
    // ==========================================

    public static ProductVariantDto ToVariantDto(
        this ProductVariant variant,
        DateTime? currentTime = null,
        bool includeCostInfo = false,
        decimal? lastImportPrice = null)
    {
        return new ProductVariantDto
        {
            VariantId = variant.VariantId,
            ProductId = variant.ProductId,
            ProductName = variant.Product?.ProductName ?? string.Empty,
            VariantName = variant.VariantName,
            Price = variant.Price,
            CostPrice = includeCostInfo ? variant.CostPrice : null,
            LastImportPrice = includeCostInfo ? lastImportPrice : null,
            Promotion = variant.ToVariantPromotionDto(currentTime),
            StockQuantity = variant.StockQuantity,
            ImageUrl = variant.GetDisplayImageUrl(),
            Attributes = variant.Attributes != null 
                ? new Dictionary<string, string>(variant.Attributes) 
                : new Dictionary<string, string>(),
            IsActive = variant.IsActive,
            CreatedAt = variant.CreatedAt
        };
    }

    public static T PopulateProductBase<T>(this Product product, T dto, bool onlyActiveVariants = false, DateTime? currentTime = null)
        where T : ProductBaseDto
    {
        var variants = product.Variants;
        if (onlyActiveVariants && variants != null)
        {
            variants = variants.Where(v => v.IsActive).ToList();
        }

        var variantsList = variants?.ToList() ?? new List<ProductVariant>();
        var minPrice = variantsList.Count > 0 ? variantsList.Min(v => v.Price) : 0;
        var maxPrice = variantsList.Count > 0 ? variantsList.Max(v => v.Price) : 0;
        var totalStock = variantsList.Sum(v => v.StockQuantity);

        var now = currentTime ?? DateTime.UtcNow;
        var variantPromos = variantsList
            .Select(v => new { Variant = v, Promo = v.ToVariantPromotionDto(now) })
            .ToList();

        var activePromos = variantPromos.Where(x => x.Promo != null).ToList();

        ProductPromotionSummaryDto? promoSummary = null;
        if (activePromos.Count > 0)
        {
            var firstPromo = activePromos[0].Promo!;
            var calculatedPrices = variantPromos.Select(x => x.Promo?.PromotionalPrice ?? x.Variant.Price).ToList();

            promoSummary = new ProductPromotionSummaryDto
            {
                HasPromotion = true,
                PromotionId = firstPromo.PromotionId,
                PromotionName = firstPromo.PromotionName,
                DiscountType = firstPromo.DiscountType,
                DiscountValue = firstPromo.DiscountValue,
                PromotionalMinPrice = calculatedPrices.Min(),
                PromotionalMaxPrice = calculatedPrices.Max()
            };
        }

        dto.ProductId = product.ProductId;
        dto.ProductName = product.ProductName;
        dto.CategoryId = product.CategoryId;
        dto.CategoryName = product.Category?.CategoryName ?? string.Empty;
        dto.ImageUrl = product.ImageUrl;
        dto.MinPrice = minPrice;
        dto.MaxPrice = maxPrice;
        dto.TotalStock = totalStock;
        dto.IsActive = product.IsActive;
        dto.Promotion = promoSummary;
        dto.CreatedAt = product.CreatedAt;

        return dto;
    }

    public static ProductBaseDto ToProductBaseDto(this Product product, bool onlyActiveVariants = false, DateTime? currentTime = null) =>
        product.PopulateProductBase(new ProductBaseDto(), onlyActiveVariants, currentTime);

    public static ProductDetailDto ToProductDetailDto(
        this Product product,
        bool onlyActiveVariants = false,
        DateTime? currentTime = null,
        bool includeCostInfo = false,
        IReadOnlyDictionary<int, decimal>? lastImportPriceMap = null)
    {
        var detail = product.PopulateProductBase(new ProductDetailDto(), onlyActiveVariants, currentTime);
        var variants = product.Variants;
        if (onlyActiveVariants && variants != null)
        {
            variants = variants.Where(v => v.IsActive).ToList();
        }

        detail.Description = product.Description;
        detail.VariantAttributes = product.VariantAttributes != null 
            ? new List<string>(product.VariantAttributes) 
            : new List<string>();
        detail.Variants = variants?.Select(v =>
        {
            decimal? lastImport = null;
            if (includeCostInfo && lastImportPriceMap != null && lastImportPriceMap.TryGetValue(v.VariantId, out var price))
            {
                lastImport = price;
            }
            return v.ToVariantDto(currentTime, includeCostInfo, lastImport);
        }).ToList() ?? new List<ProductVariantDto>();

        return detail;
    }

    public static Product ToEntity(this ProductCreateRequestDto dto)
    {
        var product = new Product
        {
            ProductName = dto.ProductName,
            CategoryId = dto.CategoryId,
            Description = dto.Description,
            ImageUrl = dto.ImageUrl,
            VariantAttributes = dto.VariantAttributes != null
                ? new List<string>(dto.VariantAttributes)
                : new List<string>(),
            IsActive = dto.IsActive ?? true,
            CreatedAt = DateTime.UtcNow
        };

        foreach (var v in dto.Variants)
        {
            product.Variants.Add(v.ToEntity());
        }

        return product;
    }

    // ==========================================
    // PURCHASE ORDER MAPPINGS
    // ==========================================

    public static PurchaseOrderItemDto ToPurchaseOrderItemDto(this PurchaseOrderItem item)
    {
        return new PurchaseOrderItemDto
        {
            PoItemId = item.PoItemId,
            VariantId = item.VariantId,
            ProductId = item.Variant?.ProductId ?? 0,
            ProductName = item.Variant?.Product?.ProductName ?? string.Empty,
            VariantName = item.Variant?.VariantName ?? string.Empty,
            ImportPrice = item.ImportPrice,
            Quantity = item.Quantity
        };
    }

    public static T PopulatePurchaseOrderBase<T>(this PurchaseOrder po, T dto) where T : PurchaseOrderBaseDto
    {
        dto.PurchaseOrderId = po.PurchaseOrderId;
        dto.PoCode = po.PoCode;
        dto.SupplierId = po.SupplierId;
        dto.SupplierName = po.Supplier?.SupplierName ?? string.Empty;
        dto.CreatedByUserId = po.CreatedByUserId;
        dto.CreatedByName = po.CreatedByUser?.FullName ?? po.CreatedByUser?.Username ?? string.Empty;
        dto.TotalCost = po.TotalCost;
        dto.TotalItems = po.Items?.Count ?? 0;
        dto.Status = po.Status;
        dto.Note = po.Note;
        dto.CreatedAt = po.CreatedAt;
        return dto;
    }

    public static PurchaseOrderBaseDto ToPurchaseOrderBaseDto(this PurchaseOrder po) =>
        po.PopulatePurchaseOrderBase(new PurchaseOrderBaseDto());

    public static PurchaseOrderDetailDto ToPurchaseOrderDetailDto(this PurchaseOrder po)
    {
        var detail = po.PopulatePurchaseOrderBase(new PurchaseOrderDetailDto());
        detail.Items = po.Items?.Select(i => i.ToPurchaseOrderItemDto()).ToList() ?? new List<PurchaseOrderItemDto>();
        return detail;
    }

    // ==========================================
    // CART MAPPINGS
    // ==========================================

    public static CartItemDto ToCartItemDto(this CartItem item)
    {
        return new CartItemDto
        {
            CartItemId = item.CartItemId,
            VariantId = item.VariantId,
            ProductId = item.Variant?.ProductId ?? 0,
            ProductName = item.Variant?.Product?.ProductName ?? string.Empty,
            VariantName = item.Variant?.VariantName ?? string.Empty,
            ImageUrl = item.Variant?.GetDisplayImageUrl(),
            Price = item.Variant?.Price ?? 0,
            Quantity = item.Quantity,
            StockQuantity = item.Variant?.StockQuantity ?? 0
        };
    }

    public static CartDto ToCartDto(this Cart cart)
    {
        return new CartDto
        {
            CartId = cart.CartId,
            UserId = cart.UserId,
            UpdatedAt = cart.UpdatedAt,
            Items = cart.Items?
                .OrderByDescending(i => i.AddedAt)
                .Select(i => i.ToCartItemDto())
                .ToList() ?? new List<CartItemDto>()
        };
    }

    // ==========================================
    // PROMOTION CAMPAIGN & CHILD PROMOTION MAPPINGS
    // ==========================================

    public static PromotionStatus GetCampaignStatus(this PromotionCampaign c, DateTime? currentTime = null)
    {
        var now = currentTime ?? DateTime.UtcNow;
        if (now < c.StartDate) return PromotionStatus.UPCOMING;
        if (now > c.EndDate) return PromotionStatus.EXPIRED;
        return PromotionStatus.ACTIVE;
    }

    public static PromotionCampaignBaseDto ToCampaignBaseDto(
        this PromotionCampaign c,
        DateTime? currentTime = null,
        int? productCount = null,
        int? orderCount = null,
        int? voucherCount = null)
    {
        var now = currentTime ?? DateTime.UtcNow;
        return new PromotionCampaignBaseDto
        {
            CampaignId = c.CampaignId,
            Name = c.Name,
            Description = c.Description,
            StartDate = c.StartDate,
            EndDate = c.EndDate,
            IsActive = c.IsActive,
            CreatedAt = c.CreatedAt,
            Status = c.GetCampaignStatus(now),
            ProductPromotionCount = productCount ?? c.ProductPromotions?.Count ?? 0,
            OrderPromotionCount = orderCount ?? c.OrderPromotions?.Count ?? 0,
            VoucherCount = voucherCount ?? c.Vouchers?.Count ?? 0
        };
    }

    public static PromotionVariantItemDto ToPromotionVariantItemDto(this ProductVariant v, ProductPromotion p)
    {
        var (promoPrice, discountAmt) = CalculatePromotionalPrice(v.Price, p.DiscountType, p.DiscountValue);
        return new PromotionVariantItemDto
        {
            VariantId = v.VariantId,
            ProductId = v.ProductId,
            ProductName = v.Product?.ProductName ?? string.Empty,
            VariantName = v.VariantName,
            OriginalPrice = v.Price,
            PromotionalPrice = promoPrice,
            DiscountAmount = discountAmt,
            StockQuantity = v.StockQuantity,
            ImageUrl = v.GetDisplayImageUrl(),
            Attributes = v.Attributes ?? new Dictionary<string, string>()
        };
    }

    public static T PopulateProductPromotionBase<T>(
        this ProductPromotion p,
        T dto,
        DateTime? currentTime = null,
        int? variantCount = null,
        int usedCount = 0)
        where T : ProductPromotionBaseDto
    {
        var now = currentTime ?? DateTime.UtcNow;
        dto.ProductPromotionId = p.ProductPromotionId;
        dto.CampaignId = p.CampaignId;
        dto.CampaignName = p.Campaign?.Name ?? string.Empty;
        dto.Name = p.Name;
        dto.Description = p.Description;
        dto.DiscountType = p.DiscountType;
        dto.DiscountValue = p.DiscountValue;
        dto.StartDate = p.Campaign?.StartDate ?? DateTime.MinValue;
        dto.EndDate = p.Campaign?.EndDate ?? DateTime.MinValue;
        dto.IsActive = p.IsActive && (p.Campaign?.IsActive ?? true);
        dto.CreatedAt = p.CreatedAt;
        dto.Status = p.Campaign?.GetCampaignStatus(now) ?? PromotionStatus.ACTIVE;
        dto.VariantCount = variantCount ?? (p.Variants?.Count ?? 0);
        dto.UsedCount = usedCount;
        return dto;
    }

    public static ProductPromotionBaseDto ToProductPromotionBaseDto(
        this ProductPromotion p,
        DateTime? currentTime = null,
        int? variantCount = null,
        int usedCount = 0) =>
        p.PopulateProductPromotionBase(new ProductPromotionBaseDto(), currentTime, variantCount, usedCount);

    public static ProductPromotionDetailDto ToProductPromotionDetailDto(
        this ProductPromotion p,
        DateTime? currentTime = null,
        int usedCount = 0)
    {
        var detail = p.PopulateProductPromotionBase(new ProductPromotionDetailDto(), currentTime, usedCount: usedCount);
        detail.Variants = p.Variants?.Select(v => v.ToPromotionVariantItemDto(p)).ToList() ?? new List<PromotionVariantItemDto>();
        return detail;
    }

    public static OrderPromotionDto ToOrderPromotionDto(
        this OrderPromotion p,
        DateTime? currentTime = null,
        int usedCount = 0)
    {
        var now = currentTime ?? DateTime.UtcNow;
        return new OrderPromotionDto
        {
            OrderPromotionId = p.OrderPromotionId,
            CampaignId = p.CampaignId,
            CampaignName = p.Campaign?.Name ?? string.Empty,
            Name = p.Name,
            Description = p.Description,
            MinOrderValue = p.MinOrderValue,
            MaxDiscountAmount = p.MaxDiscountAmount,
            DiscountType = p.DiscountType,
            DiscountValue = p.DiscountValue,
            StartDate = p.Campaign?.StartDate ?? DateTime.MinValue,
            EndDate = p.Campaign?.EndDate ?? DateTime.MinValue,
            IsActive = p.IsActive && (p.Campaign?.IsActive ?? true),
            CreatedAt = p.CreatedAt,
            Status = p.Campaign?.GetCampaignStatus(now) ?? PromotionStatus.ACTIVE,
            UsedCount = usedCount
        };
    }

    // ==========================================
    // VOUCHER MAPPINGS
    // ==========================================

    public static VoucherCampaignStatus GetVoucherStatus(this Voucher v, DateTime? currentTime = null)
    {
        var now = currentTime ?? DateTime.UtcNow;
        var start = v.Campaign?.StartDate ?? DateTime.MinValue;
        var end = v.Campaign?.EndDate ?? DateTime.MaxValue;
        if (now < start) return VoucherCampaignStatus.UPCOMING;
        if (now > end) return VoucherCampaignStatus.EXPIRED;
        return VoucherCampaignStatus.ACTIVE;
    }

    public static T PopulateVoucherBase<T>(this Voucher v, T dto, DateTime? currentTime = null)
        where T : VoucherBaseDto
    {
        var now = currentTime ?? DateTime.UtcNow;
        dto.VoucherId = v.VoucherId;
        dto.CampaignId = v.CampaignId;
        dto.CampaignName = v.Campaign?.Name ?? string.Empty;
        dto.Code = v.Code;
        dto.Title = v.Title;
        dto.Description = v.Description;
        dto.DiscountType = v.DiscountType;
        dto.DiscountValue = v.DiscountValue;
        dto.MinOrderValue = v.MinOrderValue;
        dto.MaxDiscountAmount = v.MaxDiscountAmount;
        dto.UsageLimit = v.UsageLimit;
        dto.UsedCount = v.UsedCount;
        dto.LimitPerUser = v.LimitPerUser;
        dto.StartDate = v.Campaign?.StartDate ?? DateTime.MinValue;
        dto.EndDate = v.Campaign?.EndDate ?? DateTime.MinValue;
        dto.IsActive = v.IsActive && (v.Campaign?.IsActive ?? true);
        dto.IsPublic = v.IsPublic;
        dto.CreatedAt = v.CreatedAt;
        dto.Status = v.GetVoucherStatus(now);
        return dto;
    }

    public static VoucherBaseDto ToVoucherBaseDto(this Voucher v, DateTime? currentTime = null) =>
        v.PopulateVoucherBase(new VoucherBaseDto(), currentTime);

    public static VoucherDetailDto ToVoucherDetailDto(this Voucher v, DateTime? currentTime = null)
    {
        var detail = v.PopulateVoucherBase(new VoucherDetailDto(), currentTime);
        detail.TotalClaimedCount = v.UserVouchers?.Count ?? 0;
        return detail;
    }

    public static bool IsCurrentlyValid(this Voucher v, DateTime? currentTime = null)
    {
        var now = currentTime ?? DateTime.UtcNow;
        return v.IsActive
            && v.Campaign != null
            && v.Campaign.IsActive
            && v.Campaign.StartDate <= now
            && v.Campaign.EndDate >= now;
    }

    public static bool HasReachedUsageLimit(this Voucher v) =>
        v.UsageLimit.HasValue && v.UsedCount >= v.UsageLimit.Value;

    public static decimal CalculateDiscount(this Voucher voucher, decimal subtotalAmount)
    {
        if (voucher.DiscountType == DiscountType.PERCENTAGE)
        {
            var rawDiscount = Math.Round(subtotalAmount * (voucher.DiscountValue / 100m), 0);
            if (voucher.MaxDiscountAmount.HasValue && voucher.MaxDiscountAmount.Value > 0)
            {
                rawDiscount = Math.Min(rawDiscount, voucher.MaxDiscountAmount.Value);
            }
            return Math.Min(subtotalAmount, rawDiscount);
        }

        return Math.Min(subtotalAmount, voucher.DiscountValue);
    }

    public static UserVoucherItemDto ToUserVoucherItemDto(
        this UserVoucher uv,
        DateTime? currentTime = null,
        int? userUsedCountForVoucher = null)
    {
        var now = currentTime ?? DateTime.UtcNow;
        var voucher = uv.Voucher;
        var reachedUserLimit = voucher != null
            && userUsedCountForVoucher.HasValue
            && userUsedCountForVoucher.Value >= voucher.LimitPerUser;
        var isUsable = !uv.IsUsed
            && voucher != null
            && voucher.IsCurrentlyValid(now)
            && !voucher.HasReachedUsageLimit()
            && !reachedUserLimit;

        return new UserVoucherItemDto
        {
            UserVoucherId = uv.UserVoucherId,
            VoucherId = uv.VoucherId,
            Code = voucher?.Code ?? string.Empty,
            Title = voucher?.Title ?? string.Empty,
            Description = voucher?.Description,
            DiscountType = voucher?.DiscountType ?? DiscountType.PERCENTAGE,
            DiscountValue = voucher?.DiscountValue ?? 0,
            MinOrderValue = voucher?.MinOrderValue ?? 0,
            MaxDiscountAmount = voucher?.MaxDiscountAmount,
            StartDate = voucher?.Campaign?.StartDate ?? DateTime.MinValue,
            EndDate = voucher?.Campaign?.EndDate ?? DateTime.MinValue,
            AssignedType = uv.AssignedType,
            AssignedAt = uv.AssignedAt,
            IsUsed = uv.IsUsed,
            UsedAt = uv.UsedAt,
            OrderId = uv.OrderId,
            IsUsable = isUsable
        };
    }

    // ==========================================
    // ORDER MAPPINGS (SNAPSHOT AUDITING)
    // ==========================================

    public static OrderItemDto ToOrderItemDto(this OrderItem item, bool includeCostInfo = false)
    {
        return new OrderItemDto
        {
            OrderItemId = item.OrderItemId,
            OrderId = item.OrderId,
            VariantId = item.VariantId,
            ProductId = item.Variant?.ProductId,
            CategoryId = item.Variant?.Product?.CategoryId,
            CategoryName = item.Variant?.Product?.Category?.CategoryName,
            ProductName = item.ProductName,
            VariantName = item.VariantName,
            ImageUrl = item.ImageUrl,
            OriginalPrice = item.OriginalPrice,
            UnitPrice = item.UnitPrice,
            CostPrice = includeCostInfo ? item.CostPrice : null,
            PromotionId = item.PromotionId,
            PromotionName = item.PromotionName,
            PromotionDiscount = item.PromotionDiscount,
            Quantity = item.Quantity,
            TotalPrice = item.TotalPrice
        };
    }

    public static T PopulateOrderBase<T>(this Order order, T dto, bool includeCostInfo = false) where T : OrderBaseDto
    {
        var items = order.Items?.ToList() ?? new List<OrderItem>();
        var totalPromotionDiscount = items.Sum(i => i.PromotionDiscount * i.Quantity);

        dto.OrderId = order.OrderId;
        dto.OrderCode = order.OrderCode;
        dto.UserId = order.UserId;
        dto.ReceiverName = order.ReceiverName;
        dto.ReceiverPhone = order.ReceiverPhone;
        dto.ShippingAddress = order.ShippingAddress;
        dto.Notes = order.Notes;
        dto.OrderStatus = order.OrderStatus;
        dto.PaymentMethod = order.PaymentMethod;
        dto.PaymentStatus = order.PaymentStatus;
        dto.SubtotalAmount = order.SubtotalAmount;
        dto.OrderPromotionId = order.OrderPromotionId;
        dto.OrderPromotionName = order.OrderPromotionName;
        dto.OrderPromotionDiscountAmount = order.OrderPromotionDiscountAmount;
        dto.AmountAfterOrderPromotion = Math.Max(0, order.SubtotalAmount - order.OrderPromotionDiscountAmount);
        dto.VoucherId = order.VoucherId;
        dto.VoucherCode = order.VoucherCode;
        dto.VoucherTitle = order.VoucherTitle;
        dto.VoucherDiscountAmount = order.VoucherDiscountAmount;
        dto.TotalAmount = order.TotalAmount;
        dto.TotalCostPrice = includeCostInfo ? items.Sum(i => i.CostPrice * i.Quantity) : null;

        dto.TotalItems = items.Count;
        dto.TotalQuantity = items.Sum(i => i.Quantity);
        dto.TotalSavings = totalPromotionDiscount + order.OrderPromotionDiscountAmount + order.VoucherDiscountAmount;
        dto.CreatedAt = order.CreatedAt;
        dto.UpdatedAt = order.UpdatedAt;
        dto.UpdatedByUserId = order.UpdatedByUserId;
        dto.UpdatedByUsername = order.UpdatedByUser?.Username;
        dto.AssignedStaffId = order.AssignedStaffId;
        dto.AssignedStaffName = order.AssignedStaff != null
            ? (!string.IsNullOrWhiteSpace(order.AssignedStaff.FullName)
                ? order.AssignedStaff.FullName
                : order.AssignedStaff.Username)
            : null;
        dto.PaidAt = order.PaidAt;
        dto.CancelledAt = order.CancelledAt;
        dto.CancellationReason = order.CancellationReason;
        return dto;
    }

    public static OrderBaseDto ToOrderBaseDto(this Order order, bool includeCostInfo = false) =>
        order.PopulateOrderBase(new OrderBaseDto(), includeCostInfo);

    public static OrderDetailDto ToOrderDetailDto(this Order order, bool includeCostInfo = false)
    {
        var detail = order.PopulateOrderBase(new OrderDetailDto(), includeCostInfo);
        detail.User = order.User != null ? order.User.ToDto() : null;
        detail.Items = order.Items?.Select(i => i.ToOrderItemDto(includeCostInfo)).ToList() ?? new List<OrderItemDto>();
        detail.Invoice = order.Invoice?.ToInvoiceDto();
        return detail;
    }

    // ==========================================
    // INVOICE MAPPINGS
    // ==========================================

    public static InvoiceDto ToInvoiceDto(this Invoice invoice)
    {
        return new InvoiceDto
        {
            InvoiceId = invoice.InvoiceId,
            InvoiceCode = invoice.InvoiceCode,
            OrderId = invoice.OrderId,
            OrderCode = invoice.Order?.OrderCode ?? string.Empty,
            UserId = invoice.UserId,
            CustomerName = invoice.Order?.ReceiverName ?? invoice.User?.FullName ?? invoice.User?.Username ?? string.Empty,
            ReceiverPhone = invoice.Order?.ReceiverPhone ?? invoice.User?.Phone ?? string.Empty,
            ShippingAddress = invoice.Order?.ShippingAddress ?? string.Empty,
            SubtotalAmount = invoice.Order?.SubtotalAmount ?? invoice.TotalAmount,
            OrderPromotionName = invoice.Order?.OrderPromotionName,
            OrderPromotionDiscountAmount = invoice.Order?.OrderPromotionDiscountAmount ?? 0,
            VoucherDiscountAmount = invoice.Order?.VoucherDiscountAmount ?? 0,
            VoucherCode = invoice.Order?.VoucherCode,
            TotalAmount = invoice.TotalAmount,
            Status = invoice.Status,
            PaymentMethod = invoice.PaymentMethod,
            PaidAt = invoice.PaidAt,
            CreatedAt = invoice.CreatedAt,
            Note = invoice.Note,
            Items = invoice.Order?.Items?.Select(item => new InvoiceItemDto
            {
                OrderItemId = item.OrderItemId,
                ProductName = item.ProductName,
                VariantName = item.VariantName,
                ImageUrl = item.ImageUrl,
                UnitPrice = item.UnitPrice,
                Quantity = item.Quantity,
                TotalPrice = item.TotalPrice
            }).ToList() ?? []
        };
    }

    // ==========================================
    // SURVEY MAPPINGS (CRM SURVEY MODULE)
    // ==========================================

    public static SurveyOptionDto ToOptionDto(this SurveyOption option, int voteCount = 0, double percentage = 0.0)
    {
        return new SurveyOptionDto
        {
            OptionId = option.OptionId,
            OptionText = option.OptionText,
            OrderNum = option.OrderNum,
            VoteCount = voteCount,
            Percentage = percentage
        };
    }

    public static SurveyQuestionDetailDto ToQuestionDetailDto(
        this SurveyQuestion question,
        List<SurveyAnswer>? questionAnswers = null,
        List<SurveyAssignment>? completedAssignments = null)
    {
        var answers = questionAnswers ?? question.Answers?.ToList() ?? new List<SurveyAnswer>();
        var respondentCount = answers.Select(a => a.AssignmentId).Distinct().Count();
        var totalAnswers = question.QuestionType == SurveyQuestionType.MULTI_CHOICE
            ? respondentCount
            : answers.Count;

        var isChoiceQuestion = question.QuestionType == SurveyQuestionType.SINGLE_CHOICE ||
                               question.QuestionType == SurveyQuestionType.MULTI_CHOICE;

        var optionsDto = new List<SurveyOptionDto>();
        if (isChoiceQuestion && question.Options != null)
        {
            var baseCount = question.QuestionType == SurveyQuestionType.MULTI_CHOICE
                ? respondentCount
                : totalAnswers;

            foreach (var opt in question.Options.OrderBy(o => o.OrderNum))
            {
                var voteCount = answers.Count(a => a.SelectedOptionId == opt.OptionId);
                var percentage = baseCount > 0 ? Math.Round((double)voteCount / baseCount * 100, 1) : 0.0;
                optionsDto.Add(opt.ToOptionDto(voteCount, percentage));
            }
        }

        var textAnswersDto = new List<TextAnswerDto>();
        if (question.QuestionType == SurveyQuestionType.TEXT && completedAssignments != null)
        {
            textAnswersDto = completedAssignments
                .SelectMany(a => a.Answers
                    .Where(ans => ans.QuestionId == question.QuestionId && !string.IsNullOrWhiteSpace(ans.TextAnswer))
                    .Select(ans => new TextAnswerDto
                    {
                        Text = ans.TextAnswer!,
                        CustomerName = a.User?.FullName ?? a.User?.Username ?? "Khách hàng",
                        SubmittedAt = a.CompletedAt ?? a.AssignedAt
                    }))
                .OrderByDescending(t => t.SubmittedAt)
                .Take(100)
                .ToList();
        }

        return new SurveyQuestionDetailDto
        {
            QuestionId = question.QuestionId,
            QuestionText = question.QuestionText,
            QuestionType = question.QuestionType,
            IsRequired = question.IsRequired,
            OrderNum = question.OrderNum,
            TotalAnswers = totalAnswers,
            Options = optionsDto,
            TextAnswers = textAnswersDto
        };
    }

    public static SurveyAdminListDto ToAdminListDto(this Survey survey, int? totalAssigned = null, int? totalCompleted = null)
    {
        var assigned = totalAssigned ?? (survey.Assignments?.Count ?? 0);
        var completed = totalCompleted ?? (survey.Assignments?.Count(a => a.CompletedAt != null) ?? 0);

        return new SurveyAdminListDto
        {
            SurveyId = survey.SurveyId,
            Title = survey.Title,
            Description = survey.Description,
            RewardVoucherId = survey.RewardVoucherId,
            RewardVoucherCode = survey.RewardVoucher?.Code,
            RewardVoucherTitle = survey.RewardVoucher?.Title,
            IsActive = survey.IsActive,
            CreatedAt = survey.CreatedAt,
            StartAt = survey.StartAt,
            ExpiredAt = survey.ExpiredAt,
            TotalAssigned = assigned,
            TotalCompleted = completed,
            AssignedUserIds = survey.Assignments?.Select(a => a.UserId).ToList() ?? new List<int>()
        };
    }

    public static SurveyAdminDetailDto ToAdminDetailDto(this Survey survey)
    {
        var completedAssignments = survey.Assignments?.Where(a => a.CompletedAt != null).ToList() ?? new List<SurveyAssignment>();
        var allAnswers = completedAssignments.SelectMany(a => a.Answers).ToList();

        return new SurveyAdminDetailDto
        {
            SurveyId = survey.SurveyId,
            Title = survey.Title,
            Description = survey.Description,
            RewardVoucherId = survey.RewardVoucherId,
            RewardVoucherCode = survey.RewardVoucher?.Code,
            RewardVoucherTitle = survey.RewardVoucher?.Title,
            IsActive = survey.IsActive,
            CreatedAt = survey.CreatedAt,
            StartAt = survey.StartAt,
            ExpiredAt = survey.ExpiredAt,
            TotalAssigned = survey.Assignments?.Count ?? 0,
            TotalCompleted = completedAssignments.Count,
            AssignedUserIds = survey.Assignments?.Select(a => a.UserId).ToList() ?? new List<int>(),
            RewardVoucher = survey.RewardVoucher?.ToVoucherBaseDto(),
            Questions = survey.Questions?
                .OrderBy(q => q.OrderNum)
                .Select(q => q.ToQuestionDetailDto(
                    allAnswers.Where(ans => ans.QuestionId == q.QuestionId).ToList(),
                    completedAssignments))
                .ToList() ?? new List<SurveyQuestionDetailDto>()
        };
    }

    public static CustomerSurveyListDto ToCustomerSurveyListDto(this SurveyAssignment assignment)
    {
        var survey = assignment.Survey;
        return new CustomerSurveyListDto
        {
            SurveyId = assignment.SurveyId,
            Title = survey?.Title ?? string.Empty,
            Description = survey?.Description,
            RewardVoucherTitle = survey?.RewardVoucher?.Title,
            RewardVoucherDiscount = survey?.RewardVoucher?.DiscountValue,
            RewardVoucherDiscountType = survey?.RewardVoucher?.DiscountType,
            IsCompleted = assignment.CompletedAt.HasValue,
            AssignedAt = assignment.AssignedAt,
            CompletedAt = assignment.CompletedAt,
            ExpiredAt = survey?.ExpiredAt,
            IsNotified = assignment.IsNotified
        };
    }

    public static TakeOptionDto ToTakeOptionDto(this SurveyOption option)
    {
        return new TakeOptionDto
        {
            OptionId = option.OptionId,
            OptionText = option.OptionText,
            OrderNum = option.OrderNum
        };
    }

    public static TakeQuestionDto ToTakeQuestionDto(this SurveyQuestion question)
    {
        return new TakeQuestionDto
        {
            QuestionId = question.QuestionId,
            QuestionText = question.QuestionText,
            QuestionType = question.QuestionType,
            IsRequired = question.IsRequired,
            OrderNum = question.OrderNum,
            Options = question.Options?
                .OrderBy(o => o.OrderNum)
                .Select(o => o.ToTakeOptionDto())
                .ToList() ?? new List<TakeOptionDto>()
        };
    }

    public static TakeSurveyDto ToTakeSurveyDto(this Survey survey)
    {
        return new TakeSurveyDto
        {
            SurveyId = survey.SurveyId,
            Title = survey.Title,
            Description = survey.Description,
            RewardVoucherTitle = survey.RewardVoucher?.Title,
            ExpiredAt = survey.ExpiredAt,
            Questions = survey.Questions?
                .OrderBy(q => q.OrderNum)
                .Select(q => q.ToTakeQuestionDto())
                .ToList() ?? new List<TakeQuestionDto>()
        };
    }

    public static SurveyRewardVoucherDto ToRewardDto(this Voucher voucher)
    {
        return new SurveyRewardVoucherDto
        {
            VoucherId = voucher.VoucherId,
            Code = voucher.Code,
            Title = voucher.Title,
            DiscountType = voucher.DiscountType,
            DiscountValue = voucher.DiscountValue,
            MinOrderValue = voucher.MinOrderValue,
            EndDate = voucher.Campaign?.EndDate ?? DateTime.MinValue
        };
    }

    public static SurveyRewardVoucherDto ToRewardDto(this UserVoucherItemDto uv)
    {
        return new SurveyRewardVoucherDto
        {
            VoucherId = uv.VoucherId,
            Code = uv.Code,
            Title = uv.Title,
            DiscountType = uv.DiscountType,
            DiscountValue = uv.DiscountValue,
            MinOrderValue = uv.MinOrderValue,
            EndDate = uv.EndDate
        };
    }

    public static ReviewDto ToDto(this ProductReview review)
    {
        return new ReviewDto
        {
            ReviewId = review.ReviewId,
            UserId = review.UserId,
            Username = review.User?.Username ?? string.Empty,
            FullName = review.User?.FullName ?? string.Empty,
            Email = review.User?.Email ?? string.Empty,
            Phone = review.User?.Phone,

            ProductId = review.ProductId,
            ProductName = review.Product?.ProductName ?? review.OrderItem?.ProductName ?? string.Empty,
            ProductImageUrl = review.Product?.ImageUrl ?? review.OrderItem?.ImageUrl,

            OrderItemId = review.OrderItemId,
            OrderId = review.OrderItem?.OrderId ?? 0,
            OrderCode = review.OrderItem?.Order?.OrderCode ?? string.Empty,
            VariantId = review.OrderItem?.VariantId ?? 0,
            VariantName = review.OrderItem?.VariantName ?? string.Empty,

            Rating = review.Rating,
            Comment = review.Comment,
            ImageUrls = review.ImageUrls ?? new List<string>(),

            ReplyContent = review.ReplyContent,
            RepliedAt = review.RepliedAt,

            IsHidden = review.IsHidden,
            CreatedAt = review.CreatedAt,
            UpdatedAt = review.UpdatedAt
        };
    }

    public static Expression<Func<OrderItem, PendingReviewItemDto>> AsPendingReviewItemDto =>
        oi => new PendingReviewItemDto
        {
            OrderItemId = oi.OrderItemId,
            OrderId = oi.OrderId,
            OrderCode = oi.Order.OrderCode,
            ProductId = oi.Variant.ProductId,
            ProductName = oi.ProductName,
            VariantId = oi.VariantId,
            VariantName = oi.VariantName,
            ImageUrl = oi.ImageUrl,
            UnitPrice = oi.UnitPrice,
            Quantity = oi.Quantity,
            OrderDate = oi.Order.CreatedAt
        };
}

