using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WebBanHang.Api.Models;

/// <summary>
/// Khuyến mãi tự động áp dụng theo giá trị hóa đơn (thuộc 1 Đợt khuyến mãi cha).
/// </summary>
[Table("order_promotions")]
public class OrderPromotion
{
    [Key]
    [DatabaseGenerated(DatabaseGeneratedOption.Identity)]
    [Column("order_promotion_id")]
    public int OrderPromotionId { get; set; }

    [Column("campaign_id")]
    public int CampaignId { get; set; }

    [ForeignKey("CampaignId")]
    public PromotionCampaign Campaign { get; set; } = null!;

    [Required]
    [Column("name")]
    [MaxLength(200)]
    public string Name { get; set; } = string.Empty;

    [Column("description")]
    public string? Description { get; set; }

    [Column("min_order_value")]
    public decimal MinOrderValue { get; set; } = 0;

    [Column("max_discount_amount")]
    public decimal? MaxDiscountAmount { get; set; }

    [Required]
    [Column("discount_type")]
    [MaxLength(20)]
    public string DiscountType { get; set; } = "PERCENTAGE";

    [Column("discount_value")]
    public decimal DiscountValue { get; set; }

    [Column("is_active")]
    public bool IsActive { get; set; } = true;

    [Column("created_at")]
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
