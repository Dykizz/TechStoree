using WebBanHang.Api.DTOs.Dashboard;

namespace WebBanHang.Api.Services.Interfaces;

public record DashboardPermissionScope(
    bool CanViewOrders,
    bool CanViewPurchaseOrders,
    bool CanViewProducts,
    bool CanViewCustomers,
    bool CanViewPromotions,
    bool CanViewVouchers,
    bool CanViewSurveys,
    bool CanViewReviews);

public interface IDashboardService
{
    Task<DashboardOverviewDto> GetOverviewAsync(
        DateTime? startDate,
        DateTime? endDate,
        DateTime? prevStartDate,
        DateTime? prevEndDate,
        DashboardPermissionScope scope);
}
