using WebBanHang.Api.DTOs.Statistics;

namespace WebBanHang.Api.Services.Interfaces;

public interface IStatisticsService
{
    Task<AvailableYearsDto> GetAvailableYearsAsync();
    Task<FinancialStatisticsDto> GetFinancialAsync(int? year = null, int? fromYear = null, int? toYear = null, string? groupBy = null);
    Task<StaffSalesStatisticsDto> SearchStaffSalesAsync(StatisticsSearchFilter filter);
    Task<ProductStatisticsDto> SearchProductsAsync(StatisticsSearchFilter filter);
    Task<CategorySalesStatisticsDto> SearchCategoriesAsync(StatisticsSearchFilter filter);
    Task<StatisticsExportSnapshot> GetExportSnapshotAsync(int? year = null, int? compareEndYear = null);
}
