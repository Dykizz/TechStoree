using WebBanHang.Api.Enums;

namespace WebBanHang.Api.DTOs.Promotions;

public class PromotionCampaignBaseDto
{
    public int CampaignId { get; set; }
    public string CampaignCode => $"CT{CampaignId:D4}";
    public string Name { get; set; } = string.Empty;
    public string? Description { get; set; }
    public DateTime StartDate { get; set; }
    public DateTime EndDate { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
    public PromotionStatus Status { get; set; } = PromotionStatus.ACTIVE;
    public int ProductPromotionCount { get; set; }
    public int OrderPromotionCount { get; set; }
    public int VoucherCount { get; set; }
}

public class PromotionCampaignDetailDto : PromotionCampaignBaseDto
{
    public List<ProductPromotionBaseDto> ProductPromotions { get; set; } = new();
    public List<OrderPromotionDto> OrderPromotions { get; set; } = new();
    public List<Vouchers.VoucherDetailDto> Vouchers { get; set; } = new();
}

public class PromotionCampaignUpsertRequestDto : System.ComponentModel.DataAnnotations.IValidatableObject
{
    [System.ComponentModel.DataAnnotations.Required(ErrorMessage = "Tên đợt khuyến mãi không được để trống.")]
    [System.ComponentModel.DataAnnotations.MaxLength(200, ErrorMessage = "Tên đợt khuyến mãi không được vượt quá 200 ký tự.")]
    public string Name { get; set; } = string.Empty;

    [System.ComponentModel.DataAnnotations.MaxLength(1000, ErrorMessage = "Mô tả không được vượt quá 1000 ký tự.")]
    public string? Description { get; set; }

    [System.ComponentModel.DataAnnotations.Required(ErrorMessage = "Thời gian bắt đầu không được để trống.")]
    public DateTime StartDate { get; set; }

    [System.ComponentModel.DataAnnotations.Required(ErrorMessage = "Thời gian kết thúc không được để trống.")]
    public DateTime EndDate { get; set; }

    public bool IsActive { get; set; } = true;

    public IEnumerable<System.ComponentModel.DataAnnotations.ValidationResult> Validate(
        System.ComponentModel.DataAnnotations.ValidationContext validationContext)
    {
        if (EndDate <= StartDate)
        {
            yield return new System.ComponentModel.DataAnnotations.ValidationResult(
                "Thời gian kết thúc đợt khuyến mãi phải sau thời gian bắt đầu.",
                [nameof(EndDate), nameof(StartDate)]);
        }
    }
}
