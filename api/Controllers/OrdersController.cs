using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using WebBanHang.Api.Common;
using WebBanHang.Api.DTOs.Orders;
using WebBanHang.Api.Enums;
using WebBanHang.Api.Exceptions;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Controllers;

/// <summary>
/// Quản lý Đơn hàng và Checkout thanh toán
/// </summary>
[Route("api/[controller]")]
[Authorize]
[Tags("Orders")]
public class OrdersController(IOrderService orderService) : BaseApiController
{
    /// <summary>
    /// Tính thử chi phí đơn hàng trước khi thanh toán (Preview Checkout)
    /// </summary>
    /// <remarks>
    /// Cho phép khách xem trước danh sách sản phẩm, giá gốc, giá khuyến mãi SP (Promotion),
    /// kiểm tra mã Voucher hợp lệ, số tiền được giảm bill và tổng tiền cuối cùng.
    /// </remarks>
    [HttpPost("preview")]
    [ProducesResponseType(typeof(ApiResponse<CheckoutPreviewDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> PreviewCheckout([FromBody] CheckoutPreviewRequestDto request)
    {
        var result = await orderService.PreviewCheckoutAsync(CurrentUserId, request);
        return Success(result, "Tạm tính chi phí đơn hàng thành công.");
    }

    /// <summary>
    /// Khách hàng thực hiện đặt hàng chính thức (Checkout)
    /// </summary>
    /// <remarks>
    /// - Kiểm tra tồn kho và trừ kho tức thì theo Database Transaction.
    /// - Snapshot toàn bộ thông tin sản phẩm và Promotion (Item-level).
    /// - Snapshot mã Voucher và chiết khấu bill (Order-level), đồng bộ ví UserVoucher.
    /// - Tự động xóa các mặt hàng đã mua khỏi Giỏ hàng.
    /// </remarks>
    [HttpPost("checkout")]
    [ProducesResponseType(typeof(ApiResponse<OrderDetailDto>), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> Checkout([FromBody] CreateOrderRequestDto request)
    {
        var result = await orderService.CreateOrderAsync(CurrentUserId, request);
        return CreatedSuccess(result, "Đặt hàng thành công!");
    }

    /// <summary>
    /// Lấy lịch sử danh sách đơn hàng của người dùng đang đăng nhập
    /// </summary>
    [HttpGet("my-orders")]
    [ProducesResponseType(typeof(ApiResponse<PagedResult<OrderBaseDto>>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> GetMyOrders([FromQuery] OrderQueryFilter filter)
    {
        var result = await orderService.GetMyOrdersAsync(CurrentUserId, filter);
        return Success(result, "Lấy danh sách đơn hàng của bạn thành công.");
    }

    /// <summary>
    /// Xem chi tiết một đơn hàng theo ID
    /// </summary>
    [HttpGet("{id:int}")]
    [ProducesResponseType(typeof(ApiResponse<OrderDetailDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetOrderById(int id)
    {
        var canViewAllOrders = HasPermission(AppPermissions.Orders.View);
        var result = await orderService.GetOrderByIdAsync(id, canViewAllOrders ? null : CurrentUserId, includeCostInfo: canViewAllOrders)
            ?? throw new NotFoundException($"Không tìm thấy đơn hàng có mã ID = {id}.");

        return Success(result, "Lấy thông tin chi tiết đơn hàng thành công.");
    }

    /// <summary>
    /// Xem chi tiết một đơn hàng theo Mã đơn (OrderCode)
    /// </summary>
    [HttpGet("code/{orderCode}")]
    [ProducesResponseType(typeof(ApiResponse<OrderDetailDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetOrderByCode(string orderCode)
    {
        var canViewAllOrders = HasPermission(AppPermissions.Orders.View);
        var result = await orderService.GetOrderByCodeAsync(orderCode, canViewAllOrders ? null : CurrentUserId, includeCostInfo: canViewAllOrders)
            ?? throw new NotFoundException($"Không tìm thấy đơn hàng có mã '{orderCode}'.");

        return Success(result, "Lấy thông tin chi tiết đơn hàng thành công.");
    }

    /// <summary>
    /// Hủy đơn hàng (Khách hàng hủy đơn của chính mình hoặc nhân sự có quyền Orders.Cancel)
    /// </summary>
    /// <remarks>
    /// - Chỉ cho phép hủy đơn khi ở trạng thái PENDING (Chờ xử lý) hoặc CONFIRMED (Đã xác nhận).
    /// - Tự động hoàn lại số lượng tồn kho cho các sản phẩm đã mua.
    /// - Tự động mở khóa và trả Voucher về ví khách hàng.
    /// </remarks>
    [HttpPost("{id:int}/cancel")]
    [ProducesResponseType(typeof(ApiResponse<OrderDetailDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> CancelOrder(int id, [FromBody] CancelOrderRequestDto request)
    {
        var hasCancelPermission = HasPermission(AppPermissions.Orders.Cancel);
        var result = await orderService.CancelOrderAsync(id, CurrentUserId, request, isAdmin: hasCancelPermission);
        return Success(result, "Hủy đơn hàng thành công. Tồn kho và Voucher (nếu có) đã được hoàn lại.");
    }

    /// <summary>
    /// [QUẢN TRỊ] Tạm tính chi phí đơn hàng, khuyến mãi sản phẩm và voucher trước khi nhân viên tạo đơn
    /// </summary>
    [HttpPost("admin/preview")]
    [HasPermission(AppPermissions.Orders.Create)]
    [ProducesResponseType(typeof(ApiResponse<CheckoutPreviewDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> AdminPreviewOrder([FromBody] StaffOrderPreviewRequestDto request)
    {
        var result = await orderService.PreviewAdminOrderAsync(request);
        return Success(result, "Tạm tính chi phí đơn hàng thành công.");
    }

    /// <summary>
    /// [QUẢN TRỊ] Tạo đơn hàng hộ khách hàng (khách có tài khoản hoặc khách vãng lai)
    /// </summary>
    [HttpPost("admin")]
    [HasPermission(AppPermissions.Orders.Create)]
    [ProducesResponseType(typeof(ApiResponse<OrderDetailDto>), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> AdminCreateOrder([FromBody] StaffCreateOrderRequestDto request)
    {
        var result = await orderService.CreateOrderByStaffAsync(CurrentUserId, request);
        return CreatedSuccess(result, "Tạo đơn hàng thành công.");
    }

    /// <summary>
    /// [QUẢN TRỊ] Hủy đơn hàng theo quyền Orders.Cancel
    /// </summary>
    [HttpPost("admin/{id:int}/cancel")]
    [HasPermission(AppPermissions.Orders.Cancel)]
    [ProducesResponseType(typeof(ApiResponse<OrderDetailDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> AdminCancelOrder(int id, [FromBody] CancelOrderRequestDto request)
    {
        var result = await orderService.CancelOrderAsync(id, CurrentUserId, request, isAdmin: true);
        return Success(result, "Hủy đơn hàng thành công. Tồn kho và Voucher (nếu có) đã được hoàn lại.");
    }

    /// <summary>
    /// [ADMIN / BÁN HÀNG] Tra cứu và quản lý toàn bộ đơn hàng trong hệ thống
    /// </summary>
    [HttpGet("admin/all")]
    [HasPermission(AppPermissions.Orders.View)]
    [ProducesResponseType(typeof(ApiResponse<PagedResult<OrderBaseDto>>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> GetAllOrders([FromQuery] OrderQueryFilter filter)
    {
        var result = await orderService.GetAllOrdersAsync(filter);
        return Success(result, "Lấy danh sách quản lý đơn hàng thành công.");
    }

    /// <summary>
    /// [ADMIN / BÁN HÀNG] Thống kê số lượng đơn hàng theo từng trạng thái tiến trình
    /// </summary>
    [HttpGet("admin/status-counts")]
    [HasPermission(AppPermissions.Orders.View)]
    [ProducesResponseType(typeof(ApiResponse<Dictionary<string, int>>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> GetOrderStatusCounts()
    {
        var result = await orderService.GetOrderStatusCountsAsync();
        return Success(result, "Lấy số lượng đơn hàng theo trạng thái thành công.");
    }

    /// <summary>
    /// [ADMIN / BÁN HÀNG] Cập nhật trạng thái tiến trình đơn hàng (CONFIRMED, SHIPPING, DELIVERED, CANCELLED, RETURNED)
    /// </summary>
    [HttpPatch("{id:int}/status")]
    [HasPermission(AppPermissions.Orders.UpdateStatus)]
    [ProducesResponseType(typeof(ApiResponse<OrderDetailDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateOrderStatus(int id, [FromBody] UpdateOrderStatusDto request)
    {
        var result = await orderService.UpdateOrderStatusAsync(id, request, CurrentUserId);
        return Success(result, "Cập nhật trạng thái đơn hàng thành công.");
    }

    /// <summary>
    /// [ADMIN / BÁN HÀNG] Xử lý hoàn hàng / Giao hàng thất bại (RETURNED)
    /// </summary>
    [HttpPost("{id:int}/return")]
    [HasPermission(AppPermissions.Orders.UpdateStatus)]
    [ProducesResponseType(typeof(ApiResponse<OrderDetailDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ReturnOrder(int id, [FromBody] CancelOrderRequestDto request)
    {
        var result = await orderService.ReturnOrderAsync(id, CurrentUserId, request.Reason);
        return Success(result, "Xác nhận hoàn hàng thành công. Tồn kho và voucher đã được hoàn lại.");
    }

    /// <summary>
    /// [ADMIN / BÁN HÀNG] Cập nhật trạng thái thanh toán (đối soát COD độc lập)
    /// </summary>
    [HttpPatch("{id:int}/payment-status")]
    [HasPermission(AppPermissions.Orders.UpdateStatus)]
    [ProducesResponseType(typeof(ApiResponse<OrderDetailDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdatePaymentStatus(int id, [FromBody] UpdateOrderPaymentStatusDto request)
    {
        var result = await orderService.UpdateOrderPaymentStatusAsync(id, request, CurrentUserId);
        return Success(result, "Cập nhật trạng thái thanh toán đơn hàng thành công.");
    }

    /// <summary>
    /// [ADMIN / BÁN HÀNG] Cập nhật trạng thái tiến trình đơn hàng hàng loạt (Bulk / Batch Actions)
    /// </summary>
    [HttpPost("admin/batch-status")]
    [HasPermission(AppPermissions.Orders.UpdateStatus)]
    [ProducesResponseType(typeof(ApiResponse<BatchOrderResultDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> BatchUpdateOrderStatus([FromBody] BatchUpdateOrderStatusDto request)
    {
        if (request.OrderIds == null || request.OrderIds.Count == 0)
        {
            return BadRequest(new ApiResponse<string> { Success = false, Message = "Danh sách mã đơn hàng không được để trống." });
        }

        var result = await orderService.BatchUpdateOrderStatusAsync(request, CurrentUserId);
        return Success(result, $"Thực hiện thao tác hàng loạt thành công {result.SuccessCount}/{result.TotalRequested} đơn hàng.");
    }
}
