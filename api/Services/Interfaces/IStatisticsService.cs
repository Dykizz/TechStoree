using WebBanHang.Api.DTOs.Statistics;

namespace WebBanHang.Api.Services.Interfaces;

public interface IStatisticsService
{
    /// <summary>
    /// Tổng hợp toàn bộ số liệu thống kê (Tài chính, Nhân viên, Sản phẩm, Danh mục) trực tiếp từ PostgreSQL
    /// cho năm chọn lọc và chuỗi 3 năm so sánh.
    /// </summary>
    Task<StatisticsOverviewDto> GetOverviewAsync(int? year = null, int? compareEndYear = null);
}
