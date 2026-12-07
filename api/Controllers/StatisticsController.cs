using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using WebBanHang.Api.Common;
using WebBanHang.Api.DTOs.Statistics;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Controllers;

/// <summary>
/// API Thống kê kinh doanh đa chiều (Tổng hợp trực tiếp từ PostgreSQL, không giới hạn số đơn hàng)
/// </summary>
[Route("api/statistics")]
[Authorize(Roles = "ADMIN")]
[Tags("Statistics")]
public class StatisticsController(
    IStatisticsService statisticsService,
    IStatisticsExportService exportService) : BaseApiController
{
    /// <summary>
    /// Lấy toàn bộ số liệu thống kê (Tài chính, Nhân viên, Sản phẩm, Danh mục) cho năm chọn lọc và chuỗi 3 năm so sánh
    /// </summary>
    [HttpGet("overview")]
    [ProducesResponseType(typeof(ApiResponse<StatisticsOverviewDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> GetOverview(
        [FromQuery] int? year = null,
        [FromQuery] int? compareEndYear = null)
    {
        var result = await statisticsService.GetOverviewAsync(year, compareEndYear);
        return Success(result, "Lấy báo cáo thống kê thành công.");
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
