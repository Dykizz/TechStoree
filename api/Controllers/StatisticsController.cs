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
    public async Task<IActionResult> GetFinancial([FromQuery] int? year = null)
    {
        var result = await statisticsService.GetFinancialAsync(year);
        return Success(result, "Lấy báo cáo tài chính thành công.");
    }

    [HttpGet("staff-sales")]
    [ProducesResponseType(typeof(ApiResponse<StaffSalesStatisticsDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> GetStaffSales([FromQuery] int? year = null)
    {
        var result = await statisticsService.GetStaffSalesAsync(year);
        return Success(result, "Lấy báo cáo doanh số nhân viên thành công.");
    }

    [HttpGet("products")]
    [ProducesResponseType(typeof(ApiResponse<ProductStatisticsDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> GetProducts(
        [FromQuery] int? year = null,
        [FromQuery] int? compareEndYear = null)
    {
        var result = await statisticsService.GetProductsAsync(year, compareEndYear);
        return Success(result, "Lấy báo cáo doanh số sản phẩm thành công.");
    }

    [HttpGet("categories")]
    [ProducesResponseType(typeof(ApiResponse<CategorySalesStatisticsDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> GetCategories(
        [FromQuery] int? year = null,
        [FromQuery] int? compareEndYear = null)
    {
        var result = await statisticsService.GetCategoriesAsync(year, compareEndYear);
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
