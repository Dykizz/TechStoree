using WebBanHang.Api.DTOs.Orders;
using WebBanHang.Api.DTOs.PurchaseOrders;
using WebBanHang.Api.DTOs.Reviews;
using WebBanHang.Api.DTOs.Surveys;
using WebBanHang.Api.DTOs.Vouchers;

namespace WebBanHang.Api.DTOs.Dashboard;

public class DashboardOverviewDto
{
    public DashboardMetricKpiDto Revenue { get; set; } = new();
    public DashboardMetricKpiDto GrossProfit { get; set; } = new();
    public double GrossMargin { get; set; }
    public decimal Cogs { get; set; }
    public DashboardMetricKpiDto OrdersCount { get; set; } = new();
    public DashboardMetricKpiDto ImportCost { get; set; } = new();
    public DashboardMetricKpiDto Aov { get; set; } = new();
    public DashboardMetricKpiDto NewCustomers { get; set; } = new();
    public DashboardMetricKpiDto LowStockVariants { get; set; } = new();

    public List<RevenueTrendPointDto> TrendPoints { get; set; } = [];
    public List<StatusDistributionItemDto> OrderStatusList { get; set; } = [];
    public List<StatusDistributionItemDto> PaymentStatusList { get; set; } = [];
    public List<TopProductItemDto> TopProducts { get; set; } = [];
    public List<CategoryMetricItemDto> CategoryMetrics { get; set; } = [];
    public List<VariantInventoryAlertDto> VariantAlerts { get; set; } = [];

    public SurveyOverviewMetricDto SurveyMetric { get; set; } = new();
    public PromotionVoucherOverviewMetricDto PromoVoucherMetric { get; set; } = new();
    public ReviewStatisticsDto? ReviewMetric { get; set; }

    public List<OrderBaseDto> RecentOrders { get; set; } = [];
    public List<PurchaseOrderBaseDto> RecentPurchaseOrders { get; set; } = [];
}

public class DashboardMetricKpiDto
{
    public decimal Current { get; set; }
    public decimal Previous { get; set; }
    public double? PercentageChange { get; set; }
    public bool IsPositiveTrend { get; set; } = true;

    public static DashboardMetricKpiDto Calculate(decimal current, decimal previous, bool invertTrend = false)
    {
        double? change = null;
        bool positive = true;

        if (previous > 0)
        {
            change = (double)((current - previous) / previous) * 100.0;
            positive = change >= 0;
        }
        else if (current > 0)
        {
            change = 100.0;
            positive = true;
        }

        if (invertTrend)
        {
            positive = !positive;
        }

        return new DashboardMetricKpiDto
        {
            Current = current,
            Previous = previous,
            PercentageChange = change,
            IsPositiveTrend = positive
        };
    }
}

public class RevenueTrendPointDto
{
    public DateTime DateKey { get; set; }
    public string DisplayLabel { get; set; } = string.Empty;
    public string FullDateLabel { get; set; } = string.Empty;
    public decimal Revenue { get; set; }
    public decimal ImportCost { get; set; }
    public int OrderCount { get; set; }
}

public class StatusDistributionItemDto
{
    public string StatusCode { get; set; } = string.Empty;
    public string DisplayName { get; set; } = string.Empty;
    public int Count { get; set; }
    public double Percentage { get; set; }
}

public class TopProductItemDto
{
    public int VariantId { get; set; }
    public int ProductId { get; set; }
    public string ProductName { get; set; } = string.Empty;
    public string VariantName { get; set; } = string.Empty;
    public string? ImageUrl { get; set; }
    public int QuantitySold { get; set; }
    public decimal Revenue { get; set; }
}

public class CategoryMetricItemDto
{
    public int CategoryId { get; set; }
    public string CategoryName { get; set; } = string.Empty;
    public decimal Revenue { get; set; }
    public int QuantitySold { get; set; }
    public int ProductCount { get; set; }
    public double Percentage { get; set; }
}

public class VariantInventoryAlertDto
{
    public int ProductId { get; set; }
    public int VariantId { get; set; }
    public string ProductName { get; set; } = string.Empty;
    public string VariantName { get; set; } = string.Empty;
    public string? ImageUrl { get; set; }
    public int StockQuantity { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public bool IsOutOfStock { get; set; }
}

public class SurveyOverviewMetricDto
{
    public int ActiveSurveysCount { get; set; }
    public int TotalAssigned { get; set; }
    public int TotalCompleted { get; set; }
    public double AverageResponseRate { get; set; }
    public List<SurveyAdminListDto> ActiveSurveys { get; set; } = [];
}

public class PromotionVoucherOverviewMetricDto
{
    public int ActivePromotionsCount { get; set; }
    public int ActiveVouchersCount { get; set; }
    public int TotalVouchersUsed { get; set; }
    public int TotalVouchersLimit { get; set; }
    public double VoucherUsageRate { get; set; }
    public List<VoucherBaseDto> TopVouchers { get; set; } = [];
}
