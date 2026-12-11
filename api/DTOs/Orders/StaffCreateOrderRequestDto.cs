using System.ComponentModel.DataAnnotations;
using WebBanHang.Api.Enums;

namespace WebBanHang.Api.DTOs.Orders;

public class StaffOrderItemRequestDto
{
    [Required(ErrorMessage = "Vui lòng chọn biến thể sản phẩm.")]
    public int VariantId { get; set; }

    [Range(1, int.MaxValue, ErrorMessage = "Số lượng sản phẩm phải lớn hơn 0.")]
    public int Quantity { get; set; }
}

public class StaffOrderPreviewRequestDto
{
    public int? CustomerUserId { get; set; }

    [Required(ErrorMessage = "Vui lòng chọn ít nhất một sản phẩm.")]
    [MinLength(1, ErrorMessage = "Đơn hàng phải có ít nhất một sản phẩm.")]
    public List<StaffOrderItemRequestDto> Items { get; set; } = [];

    [StringLength(50, ErrorMessage = "Mã giảm giá tối đa 50 ký tự.")]
    public string? VoucherCode { get; set; }
}

public class StaffCreateOrderRequestDto
{
    /// <summary>
    /// ID khách hàng có tài khoản (null nếu khách vãng lai / đặt qua điện thoại chưa có tài khoản)
    /// </summary>
    public int? CustomerUserId { get; set; }

    [Required(ErrorMessage = "Vui lòng chọn ít nhất một sản phẩm.")]
    [MinLength(1, ErrorMessage = "Đơn hàng phải có ít nhất một sản phẩm.")]
    public List<StaffOrderItemRequestDto> Items { get; set; } = [];

    [StringLength(50, ErrorMessage = "Mã giảm giá tối đa 50 ký tự.")]
    public string? VoucherCode { get; set; }

    [Required(ErrorMessage = "Tên người nhận là bắt buộc.")]
    [StringLength(100, ErrorMessage = "Tên người nhận tối đa 100 ký tự.")]
    public string ReceiverName { get; set; } = string.Empty;

    [Required(ErrorMessage = "Số điện thoại người nhận là bắt buộc.")]
    [StringLength(20, ErrorMessage = "Số điện thoại tối đa 20 ký tự.")]
    public string ReceiverPhone { get; set; } = string.Empty;

    [Required(ErrorMessage = "Địa chỉ giao hàng là bắt buộc.")]
    [StringLength(500, ErrorMessage = "Địa chỉ giao hàng tối đa 500 ký tự.")]
    public string ShippingAddress { get; set; } = string.Empty;

    [StringLength(1000, ErrorMessage = "Ghi chú tối đa 1000 ký tự.")]
    public string? Notes { get; set; }

    public PaymentMethod PaymentMethod { get; set; } = PaymentMethod.COD;
}
