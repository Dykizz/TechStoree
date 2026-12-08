using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using WebBanHang.Api.Common;
using WebBanHang.Api.DTOs.Statistics;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Controllers;

[Route("api/statistics")]
[Authorize(Roles = "ADMIN")]
[Tags("Statistics")]
public class StatisticsController(
    IStatisticsService statisticsService,
    IStatisticsExportService exportService) : BaseApiController
{
    [HttpGet("years")]
    [ProducesResponseType(typeof(ApiResponse<AvailableYearsDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> GetAvailableYears()
    {
        var result = await statisticsService.GetAvailableYearsAsync();
        return Success(result, "Lấy danh sách năm thống kê thành công.");
    }

    [HttpGet("financial")]
    [ProducesResponseType(typeof(ApiResponse<FinancialStatisticsDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> GetFinancial(
        [FromQuery] int? year = null,
        [FromQuery] int? fromYear = null,
        [FromQuery] int? toYear = null,
        [FromQuery] string? groupBy = null)
    {
        var result = await statisticsService.GetFinancialAsync(year, fromYear, toYear, groupBy);
        return Success(result, "Lấy báo cáo tài chính thành công.");
    }

    [HttpGet("staff-sales")]
    [ProducesResponseType(typeof(ApiResponse<StaffSalesStatisticsDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> SearchStaffSales([FromQuery] StatisticsSearchFilter filter)
    {
        var result = await statisticsService.SearchStaffSalesAsync(filter);
        return Success(result, "Lấy báo cáo doanh số nhân viên thành công.");
    }

    [HttpGet("products")]
    [ProducesResponseType(typeof(ApiResponse<ProductStatisticsDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> SearchProducts([FromQuery] StatisticsSearchFilter filter)
    {
        var result = await statisticsService.SearchProductsAsync(filter);
        return Success(result, "Lấy báo cáo doanh số sản phẩm thành công.");
    }

    [HttpGet("categories")]
    [ProducesResponseType(typeof(ApiResponse<CategorySalesStatisticsDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> SearchCategories([FromQuery] StatisticsSearchFilter filter)
    {
        var result = await statisticsService.SearchCategoriesAsync(filter);
        return Success(result, "Lấy báo cáo doanh số loại sản phẩm thành công.");
    }

    [HttpGet("export")]
    [ProducesResponseType(typeof(FileContentResult), StatusCodes.Status200OK)]
    public async Task<IActionResult> Export(
        [FromQuery] int? year,
        [FromQuery] int? compareEndYear,
        [FromQuery] string format = "xlsx")
    {
        var exportedBy = User.FindFirst(ClaimTypes.Name)?.Value
            ?? User.FindFirst(ClaimTypes.Email)?.Value
            ?? User.Identity?.Name
            ?? "Quản trị viên";

        var file = await exportService.ExportAsync(
            year,
            compareEndYear,
            format,
            exportedBy);

        return File(file.Bytes, file.ContentType, file.FileName);
    }
}
