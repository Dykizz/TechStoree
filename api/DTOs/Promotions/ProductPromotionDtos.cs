using System.ComponentModel.DataAnnotations;
using WebBanHang.Api.Enums;

namespace WebBanHang.Api.DTOs.Promotions;

public class ProductPromotionBaseDto
{
    public int ProductPromotionId { get; set; }
    public int CampaignId { get; set; }
    public string CampaignCode => $"CT{CampaignId:D4}";
    public string CampaignName { get; set; } = string.Empty;
    public string PromotionCode => $"SP{ProductPromotionId:D4}";
    public string Name { get; set; } = string.Empty;
    public string? Description { get; set; }
    public string DiscountType { get; set; } = "PERCENTAGE";
    public decimal DiscountValue { get; set; }
    public DateTime StartDate { get; set; }
    public DateTime EndDate { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
    public PromotionStatus Status { get; set; } = PromotionStatus.ACTIVE;
    public int VariantCount { get; set; }
    public int UsedCount { get; set; }
}

public class ProductPromotionDetailDto : ProductPromotionBaseDto
{
    public List<PromotionVariantItemDto> Variants { get; set; } = new();
}

public class PromotionVariantItemDto
{
    public int VariantId { get; set; }
    public int ProductId { get; set; }
    public string ProductName { get; set; } = string.Empty;
    public string VariantName { get; set; } = string.Empty;
    public decimal OriginalPrice { get; set; }
    public decimal PromotionalPrice { get; set; }
    public decimal DiscountAmount { get; set; }
    public int StockQuantity { get; set; }
    public string? ImageUrl { get; set; }
    public Dictionary<string, string> Attributes { get; set; } = new();
}

public class ProductPromotionUpsertRequestDto : IValidatableObject
{
    [Required(ErrorMessage = "Đợt khuyến mãi cha không được để trống.")]
    [Range(1, int.MaxValue, ErrorMessage = "Mã đợt khuyến mãi không hợp lệ.")]
    public int CampaignId { get; set; }

    [Required(ErrorMessage = "Tên khuyến mãi sản phẩm không được để trống.")]
    [MaxLength(200, ErrorMessage = "Tên khuyến mãi không được vượt quá 200 ký tự.")]
    public string Name { get; set; } = string.Empty;

    public string? Description { get; set; }

    [Required(ErrorMessage = "Loại giảm giá không được để trống.")]
    [RegularExpression("^(PERCENTAGE|FIXED_AMOUNT)$", ErrorMessage = "Loại giảm giá chỉ chấp nhận PERCENTAGE hoặc FIXED_AMOUNT.")]
    public string DiscountType { get; set; } = "PERCENTAGE";

    [Range(0.01, double.MaxValue, ErrorMessage = "Giá trị giảm giá phải lớn hơn 0.")]
    public decimal DiscountValue { get; set; }

    public bool IsActive { get; set; } = true;

    public List<int>? VariantIds { get; set; }

    public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
    {
        if (string.Equals(DiscountType, "PERCENTAGE", StringComparison.OrdinalIgnoreCase) && DiscountValue > 100)
        {
            yield return new ValidationResult(
                "Mức giảm giá theo phần trăm không được vượt quá 100%.",
                [nameof(DiscountValue)]);
        }

        if (VariantIds != null && VariantIds.Any(id => id <= 0))
        {
            yield return new ValidationResult(
                "Mã ID biến thể phải là số nguyên dương lớn hơn 0.",
                [nameof(VariantIds)]);
        }
    }
}
