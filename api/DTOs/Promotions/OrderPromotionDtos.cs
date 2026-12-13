using System.ComponentModel.DataAnnotations;
using WebBanHang.Api.Enums;

namespace WebBanHang.Api.DTOs.Promotions;

public class OrderPromotionDto
{
    public int OrderPromotionId { get; set; }
    public int CampaignId { get; set; }
    public string CampaignCode => $"CT{CampaignId:D4}";
    public string CampaignName { get; set; } = string.Empty;
    public string PromotionCode => $"HD{OrderPromotionId:D4}";
    public string Name { get; set; } = string.Empty;
    public string? Description { get; set; }
    public decimal MinOrderValue { get; set; }
    public decimal? MaxDiscountAmount { get; set; }
    public string DiscountType { get; set; } = "PERCENTAGE";
    public decimal DiscountValue { get; set; }
    public DateTime StartDate { get; set; }
    public DateTime EndDate { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
    public PromotionStatus Status { get; set; } = PromotionStatus.ACTIVE;
    public int UsedCount { get; set; }
}

public class OrderPromotionUpsertRequestDto : IValidatableObject
{
    [Required(ErrorMessage = "Đợt khuyến mãi cha không được để trống.")]
    [Range(1, int.MaxValue, ErrorMessage = "Mã đợt khuyến mãi không hợp lệ.")]
    public int CampaignId { get; set; }

    [Required(ErrorMessage = "Tên khuyến mãi hóa đơn không được để trống.")]
    [MaxLength(200, ErrorMessage = "Tên khuyến mãi không được vượt quá 200 ký tự.")]
    public string Name { get; set; } = string.Empty;

    public string? Description { get; set; }

    [Range(0, double.MaxValue, ErrorMessage = "Giá trị đơn tối thiểu không được âm.")]
    public decimal MinOrderValue { get; set; } = 0;

    public decimal? MaxDiscountAmount { get; set; }

    [Required(ErrorMessage = "Loại giảm giá không được để trống.")]
    [RegularExpression("^(PERCENTAGE|FIXED_AMOUNT)$", ErrorMessage = "Loại giảm giá chỉ chấp nhận PERCENTAGE hoặc FIXED_AMOUNT.")]
    public string DiscountType { get; set; } = "PERCENTAGE";

    [Range(0.01, double.MaxValue, ErrorMessage = "Giá trị giảm giá phải lớn hơn 0.")]
    public decimal DiscountValue { get; set; }

    public bool IsActive { get; set; } = true;

    public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
    {
        if (string.Equals(DiscountType, "PERCENTAGE", StringComparison.OrdinalIgnoreCase) && DiscountValue > 100)
        {
            yield return new ValidationResult(
                "Mức giảm giá theo phần trăm không được vượt quá 100%.",
                [nameof(DiscountValue)]);
        }

        if (MaxDiscountAmount.HasValue)
        {
            if (MaxDiscountAmount.Value <= 0)
            {
                yield return new ValidationResult(
                    "Mức giảm tối đa phải lớn hơn 0.",
                    [nameof(MaxDiscountAmount)]);
            }

            if (string.Equals(DiscountType, "FIXED_AMOUNT", StringComparison.OrdinalIgnoreCase))
            {
                yield return new ValidationResult(
                    "Không cấu hình mức giảm tối đa cho loại giảm số tiền cố định.",
                    [nameof(MaxDiscountAmount)]);
            }
        }
    }
}
