namespace WebBanHang.Api.DTOs.Statistics;

public class AvailableYearsDto
{
    public List<int> AvailableYears { get; set; } = new();
}

public class StatisticsSearchFilter
{
    public int? Year { get; set; }
    public int? CompareEndYear { get; set; }
    public int? FromYear { get; set; }
    public int? ToYear { get; set; }
    public string? GroupBy { get; set; }
    public string? Search { get; set; }
    public string? Category { get; set; }
    public string? MatchMode { get; set; }
    public decimal? MinAmount { get; set; }
    public decimal? MaxAmount { get; set; }
}

public class FinancialStatisticsDto
{
    public int Year { get; set; }
    public int FromYear { get; set; }
    public int ToYear { get; set; }
    public string GroupBy { get; set; } = "quarter";
    public List<string> PeriodLabels { get; set; } = new();
    public FinancialSummaryKpiDto Kpi { get; set; } = new();
    public List<FinancialMatrixRowDto> Rows { get; set; } = new();
}

public class StaffSalesStatisticsDto
{
    public int Year { get; set; }
    public int FromYear { get; set; }
    public int ToYear { get; set; }
    public string GroupBy { get; set; } = "quarter";
    public List<string> PeriodLabels { get; set; } = new();
    public List<StaffSalesMatrixRowDto> Rows { get; set; } = new();
}

public class ProductStatisticsDto
{
    public int Year { get; set; }
    public int FromYear { get; set; }
    public int ToYear { get; set; }
    public string GroupBy { get; set; } = "quarter";
    public List<string> PeriodLabels { get; set; } = new();
    public List<string> AvailableCategories { get; set; } = new();
    public List<int> CompareYears { get; set; } = new();
    public List<ProductQuarterlySalesRowDto> QuarterlySales { get; set; } = new();
    public List<ProductThreeYearSalesRowDto> ThreeYearSales { get; set; } = new();
}

public class CategorySalesStatisticsDto
{
    public int Year { get; set; }
    public int FromYear { get; set; }
    public int ToYear { get; set; }
    public string GroupBy { get; set; } = "quarter";
    public List<string> PeriodLabels { get; set; } = new();
    public List<int> CompareYears { get; set; } = new();
    public List<CategorySalesMatrixRowDto> Rows { get; set; } = new();
}

/// <summary>
/// Snapshot nội bộ dùng riêng cho StatisticsExportService để tổng hợp 4 báo cáo trong 1 lần truy vấn.
/// </summary>
public class StatisticsExportSnapshot
{
    public int Year { get; set; }
    public List<int> CompareYears { get; set; } = new();
    public FinancialSummaryKpiDto FinancialKpi { get; set; } = new();
    public List<FinancialMatrixRowDto> FinancialRows { get; set; } = new();
    public List<StaffSalesMatrixRowDto> StaffSales { get; set; } = new();
    public List<ProductQuarterlySalesRowDto> ProductQuarterlySales { get; set; } = new();
    public List<ProductThreeYearSalesRowDto> ProductThreeYearSales { get; set; } = new();
    public List<CategorySalesMatrixRowDto> CategorySales { get; set; } = new();
}

public class FinancialSummaryKpiDto
{
    public decimal TotalRevenue { get; set; }
    public decimal TotalExpense { get; set; }
    public decimal TotalImportCost { get; set; }
    public decimal NetProfit { get; set; }
    public double ProfitMargin { get; set; }
    public decimal? PrevYearRevenue { get; set; }
    public double? RevenueGrowthRate { get; set; }
    public string PeakQuarter { get; set; } = "Q1";
    public decimal PeakQuarterRevenue { get; set; }
}

public class FinancialMatrixRowDto
{
    /// <summary>
    /// revenue | cogs | grossProfit | importCost
    /// </summary>
    public string MetricType { get; set; } = "revenue";
    public decimal Q1 { get; set; }
    public decimal Q2 { get; set; }
    public decimal Q3 { get; set; }
    public decimal Q4 { get; set; }
    public List<decimal> PeriodValues { get; set; } = new();
    public bool IsProfit { get; set; }
}

public class StaffSalesMatrixRowDto
{
    public string StaffCode { get; set; } = string.Empty;
    public string StaffName { get; set; } = string.Empty;
    public string? Email { get; set; }
    public decimal Q1 { get; set; }
    public decimal Q2 { get; set; }
    public decimal Q3 { get; set; }
    public decimal Q4 { get; set; }
    public List<decimal> PeriodValues { get; set; } = new();
}

public class ProductQuarterlySalesRowDto
{
    public string ProductCode { get; set; } = string.Empty;
    public string Sku { get; set; } = string.Empty;
    public string ProductName { get; set; } = string.Empty;
    public string CategoryName { get; set; } = string.Empty;
    public string ImageUrl { get; set; } = string.Empty;
    public decimal Q1 { get; set; }
    public decimal Q2 { get; set; }
    public decimal Q3 { get; set; }
    public decimal Q4 { get; set; }
    public List<decimal> PeriodValues { get; set; } = new();
}

public class ProductThreeYearSalesRowDto
{
    public string ProductCode { get; set; } = string.Empty;
    public string Sku { get; set; } = string.Empty;
    public string ProductName { get; set; } = string.Empty;
    public string CategoryName { get; set; } = string.Empty;
    public string ImageUrl { get; set; } = string.Empty;
    public decimal Y1 { get; set; }
    public decimal Y2 { get; set; }
    public decimal Y3 { get; set; }
}

public class CategorySalesMatrixRowDto
{
    public int CategoryId { get; set; }
    public string CategoryCode { get; set; } = string.Empty;
    public string CategoryName { get; set; } = string.Empty;
    public int ProductCount { get; set; }
    public decimal Q1 { get; set; }
    public decimal Q2 { get; set; }
    public decimal Q3 { get; set; }
    public decimal Q4 { get; set; }
    public decimal Y1 { get; set; }
    public decimal Y2 { get; set; }
    public decimal Y3 { get; set; }
    public decimal TotalQuarterly { get; set; }
    public decimal Total3Years { get; set; }
    public List<decimal> PeriodValues { get; set; } = new();
    public double SharePercentage { get; set; }
}
