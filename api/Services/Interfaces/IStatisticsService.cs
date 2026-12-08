using WebBanHang.Api.DTOs.Statistics;

namespace WebBanHang.Api.Services.Interfaces;

public interface IStatisticsService
{
    Task<AvailableYearsDto> GetAvailableYearsAsync();
    Task<FinancialStatisticsDto> GetFinancialAsync(int? year = null);
    Task<StaffSalesStatisticsDto> GetStaffSalesAsync(int? year = null);
    Task<ProductStatisticsDto> GetProductsAsync(int? year = null, int? compareEndYear = null);
    Task<CategorySalesStatisticsDto> GetCategoriesAsync(int? year = null, int? compareEndYear = null);
    Task<StatisticsExportSnapshot> GetExportSnapshotAsync(int? year = null, int? compareEndYear = null);
}
