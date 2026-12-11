using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WebBanHang.Api.Models;

[Table("promotions")]
public class Promotion
{
    [Key]
    [DatabaseGenerated(DatabaseGeneratedOption.Identity)]
    [Column("promotion_id")]
    public int PromotionId { get; set; }

    [Required]
    [Column("name")]
    [MaxLength(200)]
    public string Name { get; set; } = string.Empty;

    [Column("description")]
    public string? Description { get; set; }

    /// <summary>
    /// Loại giảm giá: "PERCENTAGE" (giảm theo %) hoặc "FIXED_AMOUNT" (giảm số tiền cố định)
    /// </summary>
    [Required]
    [Column("discount_type")]
    [MaxLength(20)]
    public string DiscountType { get; set; } = "PERCENTAGE";

    /// <summary>
    /// Giá trị giảm: VD 10 (10%) hoặc 500000 (500,000 VNĐ)
    /// </summary>
    [Column("discount_value")]
    public decimal DiscountValue { get; set; }

    /// <summary>
    /// Phạm vi áp dụng: "PRODUCT" (theo sản phẩm) hoặc "ORDER" (tự động theo mức hóa đơn)
    /// </summary>
    [Required]
    [Column("scope")]
    [MaxLength(20)]
    public string Scope { get; set; } = "PRODUCT";

    /// <summary>
    /// Giá trị đơn tối thiểu sau Product Promotion (chỉ áp dụng khi Scope == "ORDER")
    /// </summary>
    [Column("min_order_value")]
    public decimal MinOrderValue { get; set; } = 0;

    /// <summary>
    /// Mức giảm tối đa (chỉ áp dụng khi Scope == "ORDER" và DiscountType == "PERCENTAGE")
    /// </summary>
    [Column("max_discount_amount")]
    public decimal? MaxDiscountAmount { get; set; }

    [Column("start_date")]
    public DateTime StartDate { get; set; }

    [Column("end_date")]
    public DateTime EndDate { get; set; }

    [Column("is_active")]
    public bool IsActive { get; set; } = true;

    [Column("created_at")]
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    // Navigation property nhiều - nhiều trực tiếp tới ProductVariant
    public ICollection<ProductVariant> Variants { get; set; } = new List<ProductVariant>();
}
