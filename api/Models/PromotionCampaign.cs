using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WebBanHang.Api.Models;

/// <summary>
/// Đợt / Chiến dịch khuyến mãi (Bảng cha quản lý thời gian hiệu lực và nhóm 3 loại ưu đãi con).
/// </summary>
[Table("promotion_campaigns")]
public class PromotionCampaign
{
    [Key]
    [DatabaseGenerated(DatabaseGeneratedOption.Identity)]
    [Column("campaign_id")]
    public int CampaignId { get; set; }

    [Required]
    [Column("name")]
    [MaxLength(200)]
    public string Name { get; set; } = string.Empty;

    [Column("description")]
    [MaxLength(1000)]
    public string? Description { get; set; }

    [Column("start_date")]
    public DateTime StartDate { get; set; }

    [Column("end_date")]
    public DateTime EndDate { get; set; }

    [Column("is_active")]
    public bool IsActive { get; set; } = true;

    [Column("created_at")]
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public ICollection<ProductPromotion> ProductPromotions { get; set; } = new List<ProductPromotion>();
    public ICollection<OrderPromotion> OrderPromotions { get; set; } = new List<OrderPromotion>();
    public ICollection<Voucher> Vouchers { get; set; } = new List<Voucher>();
}
