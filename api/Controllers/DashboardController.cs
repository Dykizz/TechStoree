using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using WebBanHang.Api.Common;
using WebBanHang.Api.DTOs.Dashboard;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Controllers;

/// <summary>
/// API tổng hợp dữ liệu Dashboard điều hành (tính toán 100% tại Backend PostgreSQL).
/// </summary>
[Route("api/dashboard")]
[Authorize]
[Tags("Dashboard")]
public class DashboardController(IDashboardService dashboardService) : BaseApiController
{
    [HttpGet("overview")]
    [ProducesResponseType(typeof(ApiResponse<DashboardOverviewDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> GetOverview(
        [FromQuery] DateTime? startDate,
        [FromQuery] DateTime? endDate,
        [FromQuery] DateTime? prevStartDate,
        [FromQuery] DateTime? prevEndDate)
    {
        var scope = new DashboardPermissionScope(
            CanViewOrders: HasPermission(AppPermissions.Orders.View),
            CanViewPurchaseOrders: HasPermission(AppPermissions.PurchaseOrders.View),
            CanViewProducts: HasPermission(AppPermissions.Products.View),
            CanViewCustomers: HasPermission(AppPermissions.Customers.View),
            CanViewPromotions: HasPermission(AppPermissions.Promotions.View),
            CanViewVouchers: HasPermission(AppPermissions.Vouchers.View),
            CanViewSurveys: HasPermission(AppPermissions.Surveys.View),
            CanViewReviews: HasPermission(AppPermissions.Reviews.View));

        var result = await dashboardService.GetOverviewAsync(
            startDate,
            endDate,
            prevStartDate,
            prevEndDate,
            scope);

        return Success(result, "Lấy dữ liệu tổng quan Dashboard thành công.");
    }
}
