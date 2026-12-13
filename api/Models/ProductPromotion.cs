using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WebBanHang.Api.Models;

/// <summary>
/// Khuyến mãi giảm giá trực tiếp theo biến thể sản phẩm (thuộc 1 Đợt khuyến mãi cha).
/// </summary>
[Table("product_promotions")]
public class ProductPromotion
{
    [Key]
    [DatabaseGenerated(DatabaseGeneratedOption.Identity)]
    [Column("product_promotion_id")]
    public int ProductPromotionId { get; set; }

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

    public ICollection<ProductVariant> Variants { get; set; } = new List<ProductVariant>();
}
