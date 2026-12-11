using Microsoft.EntityFrameworkCore;
using WebBanHang.Api.Common;
using WebBanHang.Api.Data;
using WebBanHang.Api.DTOs.Statistics;
using WebBanHang.Api.Enums;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Services;

/// <summary>
/// Dịch vụ thống kê kinh doanh đa chiều (Tổng hợp từ PostgreSQL theo từng phân hệ độc lập).
/// </summary>
public class StatisticsService(AppDbContext dbContext) : IStatisticsService
{
    private const string DefaultCategoryName = "Sản phẩm công nghệ";

    #region Public API Methods

    // Lấy danh sách các năm có dữ liệu đơn hàng/nhập kho (giảm dần).
    public async Task<AvailableYearsDto> GetAvailableYearsAsync()
    {
        var years = await LoadAvailableYearsAsync(DateTimeHelper.GetVietnamCurrentYear());
        return new AvailableYearsDto
        {
            AvailableYears = years.OrderByDescending(y => y).ToList()
        };
    }

    // Thống kê tài chính theo kỳ gộp (Năm / Quý / Tháng) và KPI tổng quan.
    public async Task<FinancialStatisticsDto> GetFinancialAsync(
        int? year = null,
        int? fromYear = null,
        int? toYear = null,
        string? groupBy = null)
    {
        var period = PeriodRange.Create(year, null, DateTimeHelper.GetVietnamCurrentYear(), fromYear, toYear, groupBy);

        var orders = await LoadOrderHeadersAsync(
            PeriodRange.VietnamYearStartUtc(Math.Min(period.FromYear - 1, period.TargetYear - 1)),
            PeriodRange.VietnamYearStartUtc(period.ToYear + 1));
        var purchaseOrders = await LoadCompletedPurchaseOrdersAsync(
            PeriodRange.VietnamYearStartUtc(period.FromYear),
            PeriodRange.VietnamYearStartUtc(period.ToYear + 1));

        var (kpi, rows) = CalculateFinancial(orders, purchaseOrders, period);

        return new FinancialStatisticsDto
        {
            Year = period.TargetYear,
            FromYear = period.FromYear,
            ToYear = period.ToYear,
            GroupBy = period.GroupBy,
            PeriodLabels = period.PeriodLabels.ToList(),
            Kpi = kpi,
            Rows = rows
        };
    }

    // Tìm kiếm & lọc thống kê doanh số theo nhân viên bán hàng (hỗ trợ Năm / Quý / Tháng & Từ năm - Đến năm).
    public async Task<StaffSalesStatisticsDto> SearchStaffSalesAsync(StatisticsSearchFilter filter)
    {
        var period = PeriodRange.Create(filter.Year, null, DateTimeHelper.GetVietnamCurrentYear(), filter.FromYear, filter.ToYear, filter.GroupBy);

        var orders = await LoadOrderHeadersAsync(
            PeriodRange.VietnamYearStartUtc(period.FromYear),
            PeriodRange.VietnamYearStartUtc(period.ToYear + 1));
        var salesStaff = await LoadSalesStaffAsync();

        var rows = SearchRows(
            CalculateStaffSales(orders, salesStaff, period),
            filter,
            r => r.PeriodValues.Sum(),
            (r, term) =>
                r.StaffName.Contains(term, StringComparison.OrdinalIgnoreCase) ||
                r.StaffCode.Contains(term, StringComparison.OrdinalIgnoreCase));

        return new StaffSalesStatisticsDto
        {
            Year = period.TargetYear,
            FromYear = period.FromYear,
            ToYear = period.ToYear,
            GroupBy = period.GroupBy,
            PeriodLabels = period.PeriodLabels.ToList(),
            Rows = rows
        };
    }

    // Tìm kiếm & lọc thống kê doanh số sản phẩm theo kỳ gộp (Năm / Quý / Tháng).
    public async Task<ProductStatisticsDto> SearchProductsAsync(StatisticsSearchFilter filter)
    {
        var (period, catalog, buckets) = await LoadProductCategoryContextAsync(
            filter.Year,
            filter.CompareEndYear,
            filter.FromYear,
            filter.ToYear,
            filter.GroupBy,
            includeProducts: true,
            includeCategories: false);

        var allRows = BuildProductQuarterlyRows(catalog.Products, buckets.ProductQuarterly, buckets.ProductPeriod, period.PeriodCount);
        var availableCategories = catalog.Products
            .Select(p => p.CategoryName.Trim())
            .Where(c => !string.IsNullOrWhiteSpace(c) && !string.Equals(c, "ALL", StringComparison.OrdinalIgnoreCase))
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .OrderBy(c => c)
            .ToList();

        var categoryFilter = filter.Category?.Trim();
        var hasCategoryFilter = !string.IsNullOrWhiteSpace(categoryFilter) &&
                                !string.Equals(categoryFilter, "ALL", StringComparison.OrdinalIgnoreCase);

        var filteredRows = SearchRows(
            allRows,
            filter,
            r => r.PeriodValues.Sum(),
            (r, term) =>
                r.ProductName.Contains(term, StringComparison.OrdinalIgnoreCase) ||
                r.Sku.Contains(term, StringComparison.OrdinalIgnoreCase) ||
                r.ProductCode.Contains(term, StringComparison.OrdinalIgnoreCase),
            hasCategoryFilter
                ? r => string.Equals(r.CategoryName.Trim(), categoryFilter, StringComparison.OrdinalIgnoreCase)
                : null);

        return new ProductStatisticsDto
        {
            Year = period.TargetYear,
            FromYear = period.FromYear,
            ToYear = period.ToYear,
            GroupBy = period.GroupBy,
            PeriodLabels = period.PeriodLabels.ToList(),
            AvailableCategories = availableCategories,
            CompareYears = period.CompareYears.ToList(),
            QuarterlySales = filteredRows,
            ThreeYearSales = BuildProductThreeYearRows(catalog.Products, buckets.ProductThreeYear)
        };
    }

    // Tìm kiếm & lọc thống kê doanh số và tỷ trọng đóng góp theo loại sản phẩm.
    public async Task<CategorySalesStatisticsDto> SearchCategoriesAsync(StatisticsSearchFilter filter)
    {
        var (period, catalog, buckets) = await LoadProductCategoryContextAsync(
            filter.Year,
            filter.CompareEndYear,
            filter.FromYear,
            filter.ToYear,
            filter.GroupBy,
            includeProducts: false,
            includeCategories: true);

        var allRows = BuildCategoryRows(catalog.CategoryMeta, buckets.CategoryQuarterly, buckets.CategoryThreeYear, buckets.CategoryPeriod, period.PeriodCount);
        var filteredRows = SearchRows(
            allRows,
            filter,
            r => r.PeriodValues.Sum(),
            (r, term) =>
                r.CategoryName.Contains(term, StringComparison.OrdinalIgnoreCase) ||
                r.CategoryCode.Contains(term, StringComparison.OrdinalIgnoreCase));

        return new CategorySalesStatisticsDto
        {
            Year = period.TargetYear,
            FromYear = period.FromYear,
            ToYear = period.ToYear,
            GroupBy = period.GroupBy,
            PeriodLabels = period.PeriodLabels.ToList(),
            CompareYears = period.CompareYears.ToList(),
            Rows = filteredRows
        };
    }

    private static List<T> SearchRows<T>(
        List<T> rows,
        StatisticsSearchFilter filter,
        Func<T, decimal> totalSelector,
        Func<T, string, bool> keywordMatcher,
        Func<T, bool>? extraPredicate = null)
    {
        var keyword = filter.Search?.Trim();
        var hasKeyword = !string.IsNullOrWhiteSpace(keyword);
        var hasMin = filter.MinAmount.HasValue;
        var hasMax = filter.MaxAmount.HasValue;
        var isRangeInvalid = hasMin && hasMax && filter.MinAmount!.Value > filter.MaxAmount!.Value;
        var hasAmountRange = !isRangeInvalid && (hasMin || hasMax);
        var isOrMode = string.Equals(filter.MatchMode?.Trim(), "OR", StringComparison.OrdinalIgnoreCase);

        if (!hasKeyword && extraPredicate == null && !hasAmountRange)
        {
            return rows;
        }

        return rows.Where(row =>
        {
            if (hasKeyword && !keywordMatcher(row, keyword!))
                return false;

            bool? matchExtra = extraPredicate != null ? extraPredicate(row) : null;
            bool? matchAmount = null;
            if (hasAmountRange)
            {
                var total = totalSelector(row);
                matchAmount = (!hasMin || total >= filter.MinAmount!.Value) &&
                              (!hasMax || total <= filter.MaxAmount!.Value);
            }

            if (matchExtra.HasValue && matchAmount.HasValue)
            {
                return isOrMode
                    ? (matchExtra.Value || matchAmount.Value)
                    : (matchExtra.Value && matchAmount.Value);
            }
            if (matchExtra.HasValue) return matchExtra.Value;
            if (matchAmount.HasValue) return matchAmount.Value;

            return true;
        }).ToList();
    }

    // Tổng hợp toàn bộ số liệu trong 1 lần query phục vụ xuất Excel/PDF.
    public async Task<StatisticsExportSnapshot> GetExportSnapshotAsync(int? year = null, int? compareEndYear = null)
    {
        var period = PeriodRange.Create(year, compareEndYear, DateTimeHelper.GetVietnamCurrentYear());

        var orderLines = await LoadOrderLinesAsync(
            PeriodRange.VietnamYearStartUtc(period.MinYearNeeded),
            PeriodRange.VietnamYearStartUtc(period.MaxYearNeeded + 1));
        var purchaseOrders = await LoadCompletedPurchaseOrdersAsync(
            PeriodRange.VietnamYearStartUtc(period.TargetYear),
            PeriodRange.VietnamYearStartUtc(period.TargetYear + 1));
        var salesStaff = await LoadSalesStaffAsync();
        var catalog = new ProductCatalogLookup(await LoadProductCatalogAsync());

        var orderHeaders = orderLines.Select(o => o.Header).ToList();
        var (financialKpi, financialRows) = CalculateFinancial(orderHeaders, purchaseOrders, period);
        var staffSales = CalculateStaffSales(orderHeaders, salesStaff, period);
        var buckets = AccumulateProductAndCategorySales(orderLines, catalog, period);

        return new StatisticsExportSnapshot
        {
            Year = period.TargetYear,
            CompareYears = period.CompareYears.ToList(),
            FinancialKpi = financialKpi,
            FinancialRows = financialRows,
            StaffSales = staffSales,
            ProductQuarterlySales = BuildProductQuarterlyRows(catalog.Products, buckets.ProductQuarterly, buckets.ProductPeriod, period.PeriodCount),
            ProductThreeYearSales = BuildProductThreeYearRows(catalog.Products, buckets.ProductThreeYear),
            CategorySales = BuildCategoryRows(catalog.CategoryMeta, buckets.CategoryQuarterly, buckets.CategoryThreeYear, buckets.CategoryPeriod, period.PeriodCount)
        };
    }

    // Tải và gom dữ liệu chung cho báo cáo sản phẩm và danh mục.
    private async Task<(PeriodRange Period, ProductCatalogLookup Catalog, SalesBuckets Buckets)> LoadProductCategoryContextAsync(
        int? year,
        int? compareEndYear,
        int? fromYear,
        int? toYear,
        string? groupBy,
        bool includeProducts,
        bool includeCategories)
    {
        var period = PeriodRange.Create(year, compareEndYear, DateTimeHelper.GetVietnamCurrentYear(), fromYear, toYear, groupBy);
        var minYear = Math.Min(Math.Min(period.TargetYear, period.FromYear), period.CompareYear1);
        var maxYear = Math.Max(Math.Max(period.TargetYear, period.ToYear), period.CompareYear3);

        var orders = await LoadOrderLinesAsync(
            PeriodRange.VietnamYearStartUtc(minYear),
            PeriodRange.VietnamYearStartUtc(maxYear + 1));
        var catalog = new ProductCatalogLookup(await LoadProductCatalogAsync());
        var buckets = AccumulateProductAndCategorySales(orders, catalog, period, includeProducts, includeCategories);

        return (period, catalog, buckets);
    }

    #endregion

    #region Database Loaders

    // Lấy tập năm duy nhất từ Hóa đơn đã thanh toán (PaidAt) và PurchaseOrders theo giờ VN (+07:00).
    private async Task<HashSet<int>> LoadAvailableYearsAsync(int currentVnYear)
    {
        var invoiceYears = await dbContext.Invoices
            .AsNoTracking()
            .Where(i => i.Status == InvoiceStatus.PAID && i.PaidAt.HasValue)
            .Select(i => i.PaidAt!.Value.Month == 12 && i.PaidAt.Value.Day == 31 && i.PaidAt.Value.Hour >= 17
                ? i.PaidAt.Value.Year + 1
                : i.PaidAt.Value.Year)
            .Distinct()
            .ToListAsync();

        var poYears = await dbContext.PurchaseOrders
            .AsNoTracking()
            .Select(po => po.CreatedAt.Month == 12 && po.CreatedAt.Day == 31 && po.CreatedAt.Hour >= 17
                ? po.CreatedAt.Year + 1
                : po.CreatedAt.Year)
            .Distinct()
            .ToListAsync();

        var years = new HashSet<int> { currentVnYear, currentVnYear - 1, currentVnYear - 2 };
        foreach (var y in invoiceYears) years.Add(y);
        foreach (var y in poYears) years.Add(y);

        return years;
    }

    // Tải header hóa đơn PAID (theo PaidAt, không fallback CreatedAt) cho Tài chính & Nhân viên.
    private Task<List<OrderHeaderRecord>> LoadOrderHeadersAsync(DateTime rangeStartUtc, DateTime rangeEndUtc)
    {
        return dbContext.Invoices
            .AsNoTracking()
            .Where(i => i.Status == InvoiceStatus.PAID
                     && i.PaidAt.HasValue
                     && i.PaidAt.Value >= rangeStartUtc
                     && i.PaidAt.Value < rangeEndUtc)
            .Select(i => new OrderHeaderRecord(
                i.OrderId,
                i.PaidAt!.Value,
                i.TotalAmount,
                i.Order.AssignedStaffId,
                i.Order.Items.Sum(item => item.CostPrice * item.Quantity)))
            .ToListAsync();
    }

    // Tải hóa đơn PAID (theo PaidAt, không fallback CreatedAt) kèm chi tiết OrderItems cho Sản phẩm & Danh mục.
    private Task<List<OrderLineRecord>> LoadOrderLinesAsync(DateTime rangeStartUtc, DateTime rangeEndUtc)
    {
        return dbContext.Invoices
            .AsNoTracking()
            .Where(i => i.Status == InvoiceStatus.PAID
                     && i.PaidAt.HasValue
                     && i.PaidAt.Value >= rangeStartUtc
                     && i.PaidAt.Value < rangeEndUtc)
            .Select(i => new OrderLineRecord(
                new OrderHeaderRecord(
                    i.OrderId,
                    i.PaidAt!.Value,
                    i.TotalAmount,
                    i.Order.AssignedStaffId,
                    i.Order.Items.Sum(item => item.CostPrice * item.Quantity)),
                i.Order.Items.Sum(item => item.TotalPrice),
                i.Order.Items.Select(item => new OrderItemLineRecord(
                    item.VariantId,
                    item.Variant != null ? item.Variant.ProductId : null,
                    item.ProductName,
                    item.TotalPrice)).ToList()))
            .ToListAsync();
    }

    // Tải các phiếu nhập kho đã hoàn thành trong năm.
    private Task<List<PurchaseOrderRecord>> LoadCompletedPurchaseOrdersAsync(DateTime yearStartUtc, DateTime yearEndUtc)
    {
        return dbContext.PurchaseOrders
            .AsNoTracking()
            .Where(po => po.Status == PurchaseOrderStatus.COMPLETED
                      && po.CreatedAt >= yearStartUtc
                      && po.CreatedAt < yearEndUtc)
            .Select(po => new PurchaseOrderRecord(po.CreatedAt, po.TotalCost))
            .ToListAsync();
    }

    // Tải danh sách chỉ gồm Nhân viên bán hàng (SALES_STAFF) và Quản trị viên (ADMIN).
    private Task<List<SalesStaffRecord>> LoadSalesStaffAsync()
    {
        return dbContext.Users
            .AsNoTracking()
            .Where(u => u.Admin != null
                     || (u.Employee != null
                         && u.UserRoles.Any(ur => ur.RoleId == UserRoleTypeExtensions.SalesStaff)))
            .OrderBy(u => u.UserId)
            .Select(u => new SalesStaffRecord(
                u.UserId,
                u.FullName,
                u.Email))
            .ToListAsync();
    }

    // Tải danh mục sản phẩm và tên ngành hàng hiện có.
    private Task<List<ProductCatalogRecord>> LoadProductCatalogAsync()
    {
        return dbContext.Products
            .AsNoTracking()
            .OrderBy(p => p.ProductId)
            .Select(p => new ProductCatalogRecord(
                p.ProductId,
                p.ProductName,
                p.CategoryId,
                p.Category != null ? p.Category.CategoryName : DefaultCategoryName,
                p.ImageUrl ?? string.Empty))
            .ToListAsync();
    }

    #endregion

    #region Financial Calculations

    // Tính toán bảng ma trận tài chính theo kỳ gộp và bộ KPI điều hành.
    private static (FinancialSummaryKpiDto Kpi, List<FinancialMatrixRowDto> Rows) CalculateFinancial(
        IReadOnlyList<OrderHeaderRecord> orders,
        IReadOnlyList<PurchaseOrderRecord> completedPurchaseOrders,
        PeriodRange period)
    {
        var (quarterlyRevenue, quarterlyCogs, periodRevenue, periodCogs, prevYearRevenue, hasPrevYearOrders) =
            AggregateOrderMetrics(orders, period);
        var (quarterlyImportCost, periodImportCost) = AggregateImportCosts(completedPurchaseOrders, period);

        var rows = BuildFinancialMatrixRows(
            quarterlyRevenue,
            quarterlyCogs,
            quarterlyImportCost,
            periodRevenue,
            periodCogs,
            periodImportCost);
        var kpi = BuildFinancialKpiSummary(
            periodRevenue,
            periodCogs,
            periodImportCost,
            prevYearRevenue,
            hasPrevYearOrders,
            period);

        return (kpi, rows);
    }

    // Gom doanh thu, COGS theo 4 quý và theo các kỳ gộp động.
    private static (
        decimal[] RevenueQ,
        decimal[] CogsQ,
        decimal[] PeriodRevenue,
        decimal[] PeriodCogs,
        decimal PrevYearRevenue,
        bool HasPrevYearOrders) AggregateOrderMetrics(
        IReadOnlyList<OrderHeaderRecord> orders,
        PeriodRange period)
    {
        var revenueQ = new decimal[4];
        var cogsQ = new decimal[4];
        var periodRevenue = new decimal[period.PeriodCount];
        var periodCogs = new decimal[period.PeriodCount];
        decimal prevYearRevenue = 0m;
        bool hasPrevYearOrders = false;

        foreach (var order in orders)
        {
            var vnDate = DateTimeHelper.ToVietnamTime(order.CreatedAt);
            if (vnDate.Year == period.TargetYear)
            {
                var quarterIndex = (vnDate.Month - 1) / 3;
                revenueQ[quarterIndex] += order.TotalAmount;
                cogsQ[quarterIndex] += order.TotalCost;
            }
            else if (vnDate.Year == period.FromYear - 1)
            {
                hasPrevYearOrders = true;
                prevYearRevenue += order.TotalAmount;
            }

            var pIdx = period.GetPeriodBucketIndex(vnDate);
            if (pIdx != -1)
            {
                periodRevenue[pIdx] += order.TotalAmount;
                periodCogs[pIdx] += order.TotalCost;
            }
        }

        return (revenueQ, cogsQ, periodRevenue, periodCogs, prevYearRevenue, hasPrevYearOrders);
    }

    // Gom chi phí nhập kho từ các phiếu PO đã hoàn thành.
    private static (decimal[] ImportQ, decimal[] PeriodImport) AggregateImportCosts(
        IReadOnlyList<PurchaseOrderRecord> purchaseOrders,
        PeriodRange period)
    {
        var importQ = new decimal[4];
        var periodImport = new decimal[period.PeriodCount];

        foreach (var po in purchaseOrders)
        {
            var vnDate = DateTimeHelper.ToVietnamTime(po.CreatedAt);
            if (vnDate.Year == period.TargetYear)
            {
                var quarterIndex = (vnDate.Month - 1) / 3;
                importQ[quarterIndex] += po.TotalCost;
            }

            var pIdx = period.GetPeriodBucketIndex(vnDate);
            if (pIdx != -1)
            {
                periodImport[pIdx] += po.TotalCost;
            }
        }

        return (importQ, periodImport);
    }

    // Dựng 4 dòng chỉ tiêu tài chính (Doanh thu, COGS, Lợi nhuận gộp, Nhập kho).
    private static List<FinancialMatrixRowDto> BuildFinancialMatrixRows(
        decimal[] revenueQ,
        decimal[] cogsQ,
        decimal[] importQ,
        decimal[] periodRevenue,
        decimal[] periodCogs,
        decimal[] periodImport)
    {
        var profitQ = new decimal[4];
        for (int i = 0; i < 4; i++)
        {
            profitQ[i] = revenueQ[i] - cogsQ[i];
        }

        var periodProfit = new decimal[periodRevenue.Length];
        for (int i = 0; i < periodRevenue.Length; i++)
        {
            periodProfit[i] = periodRevenue[i] - periodCogs[i];
        }

        (string MetricType, decimal[] Quarters, decimal[] Periods, bool IsProfit)[] definitions =
        [
            ("revenue", revenueQ, periodRevenue, false),
            ("cogs", cogsQ, periodCogs, false),
            ("grossProfit", profitQ, periodProfit, true),
            ("importCost", importQ, periodImport, false)
        ];

        return definitions.Select(d => new FinancialMatrixRowDto
        {
            MetricType = d.MetricType,
            Q1 = d.Quarters[0],
            Q2 = d.Quarters[1],
            Q3 = d.Quarters[2],
            Q4 = d.Quarters[3],
            PeriodValues = d.Periods.ToList(),
            IsProfit = d.IsProfit
        }).ToList();
    }

    // Tổng hợp các chỉ số KPI tài chính trong khoảng thời gian chọn.
    private static FinancialSummaryKpiDto BuildFinancialKpiSummary(
        decimal[] periodRevenue,
        decimal[] periodCogs,
        decimal[] periodImportCost,
        decimal prevYearRevenue,
        bool hasPreviousYear,
        PeriodRange period)
    {
        var totalRevenue = periodRevenue.Sum();
        var totalCogs = periodCogs.Sum();
        var totalImportCost = periodImportCost.Sum();
        var grossProfit = totalRevenue - totalCogs;
        var margin = totalRevenue > 0 ? (double)(grossProfit / totalRevenue) * 100.0 : 0.0;

        var peakIndex = 0;
        for (int i = 1; i < periodRevenue.Length; i++)
        {
            if (periodRevenue[i] > periodRevenue[peakIndex])
            {
                peakIndex = i;
            }
        }

        double? growthRate = period.FromYear == period.ToYear && hasPreviousYear && prevYearRevenue > 0
            ? (double)((totalRevenue - prevYearRevenue) / prevYearRevenue) * 100.0
            : null;

        return new FinancialSummaryKpiDto
        {
            TotalRevenue = totalRevenue,
            TotalExpense = totalCogs,
            TotalImportCost = totalImportCost,
            NetProfit = grossProfit,
            ProfitMargin = margin,
            PrevYearRevenue = hasPreviousYear ? prevYearRevenue : null,
            RevenueGrowthRate = growthRate,
            PeakQuarter = period.PeriodLabels.Count > peakIndex ? period.PeriodLabels[peakIndex] : "Q1",
            PeakQuarterRevenue = periodRevenue.Length > peakIndex ? periodRevenue[peakIndex] : 0m
        };
    }

    #endregion

    #region 4. Tính toán Doanh số Nhân viên bán hàng

    // Map doanh số bán hàng theo kỳ gộp vào từng nhân viên.
    private static List<StaffSalesMatrixRowDto> CalculateStaffSales(
        IReadOnlyList<OrderHeaderRecord> orders,
        IReadOnlyList<SalesStaffRecord> salesStaff,
        PeriodRange period)
    {
        var (quarterlyMap, periodMap) = AggregateStaffRevenue(orders, period);

        return salesStaff.Select(staff =>
        {
            var quarters = quarterlyMap.TryGetValue(staff.UserId, out var qBuckets)
                ? qBuckets
                : new decimal[4];
            var periodVals = periodMap.TryGetValue(staff.UserId, out var pBuckets)
                ? pBuckets
                : new decimal[period.PeriodCount];

            return new StaffSalesMatrixRowDto
            {
                StaffCode = $"NV{staff.UserId.ToString().PadLeft(2, '0')}",
                StaffName = staff.FullName,
                Email = staff.Email,
                Q1 = quarters[0],
                Q2 = quarters[1],
                Q3 = quarters[2],
                Q4 = quarters[3],
                PeriodValues = periodVals.ToList()
            };
        }).ToList();
    }

    // Cộng dồn doanh thu theo 4 quý và theo kỳ gộp động cho từng nhân viên.
    private static (Dictionary<int, decimal[]> QuarterlyMap, Dictionary<int, decimal[]> PeriodMap) AggregateStaffRevenue(
        IReadOnlyList<OrderHeaderRecord> orders,
        PeriodRange period)
    {
        var quarterlyMap = new Dictionary<int, decimal[]>();
        var periodMap = new Dictionary<int, decimal[]>();

        foreach (var order in orders)
        {
            if (!order.AssignedStaffId.HasValue) continue;

            var vnDate = DateTimeHelper.ToVietnamTime(order.CreatedAt);
            var staffId = order.AssignedStaffId.Value;

            if (vnDate.Year == period.TargetYear)
            {
                var quarterIndex = (vnDate.Month - 1) / 3;
                AddToBucket(quarterlyMap, staffId, 4, quarterIndex, order.TotalAmount);
            }

            var pIdx = period.GetPeriodBucketIndex(vnDate);
            if (pIdx != -1)
            {
                AddToBucket(periodMap, staffId, period.PeriodCount, pIdx, order.TotalAmount);
            }
        }

        return (quarterlyMap, periodMap);
    }

    #endregion

    #region Product & Category Sales Calculations

    // Phân bổ doanh thu thuần từng đơn vào bucket sản phẩm và danh mục.
    private static SalesBuckets AccumulateProductAndCategorySales(
        IReadOnlyList<OrderLineRecord> orders,
        ProductCatalogLookup catalog,
        PeriodRange period,
        bool includeProducts = true,
        bool includeCategories = true)
    {
        var buckets = new SalesBuckets();

        foreach (var order in orders)
        {
            if (order.ItemsSubtotal <= 0 || order.Header.TotalAmount <= 0) continue;

            var vnDate = DateTimeHelper.ToVietnamTime(order.Header.CreatedAt);
            var isTargetYear = vnDate.Year == period.TargetYear;
            var compareYearIndex = period.GetCompareYearIndex(vnDate.Year);
            var periodIndex = period.GetPeriodBucketIndex(vnDate);
            if (!isTargetYear && compareYearIndex == -1 && periodIndex == -1) continue;

            var quarterIndex = (vnDate.Month - 1) / 3;
            AccumulateOrderItems(
                order,
                catalog,
                buckets,
                isTargetYear,
                quarterIndex,
                compareYearIndex,
                periodIndex,
                period.PeriodCount,
                includeProducts,
                includeCategories);
        }

        return buckets;
    }

    // Chia doanh thu thực thu của đơn theo tỷ trọng giá trị từng sản phẩm.
    private static void AccumulateOrderItems(
        OrderLineRecord order,
        ProductCatalogLookup catalog,
        SalesBuckets buckets,
        bool isTargetYear,
        int quarterIndex,
        int compareYearIndex,
        int periodIndex,
        int periodCount,
        bool includeProducts,
        bool includeCategories)
    {
        var validItems = order.Items.Where(i => i.TotalPrice > 0).ToList();
        if (validItems.Count == 0 || order.ItemsSubtotal <= 0) return;

        decimal allocatedSoFar = 0m;
        for (int i = 0; i < validItems.Count; i++)
        {
            var item = validItems[i];
            var netRevenue = i == validItems.Count - 1
                ? Math.Max(0m, order.Header.TotalAmount - allocatedSoFar)
                : Math.Round(order.Header.TotalAmount * (item.TotalPrice / order.ItemsSubtotal), 0, MidpointRounding.AwayFromZero);
            allocatedSoFar += netRevenue;
            var product = catalog.ResolveProduct(item);

            if (includeProducts && product is not null)
            {
                if (isTargetYear) AddToBucket(buckets.ProductQuarterly, product.ProductId, 4, quarterIndex, netRevenue);
                if (compareYearIndex != -1) AddToBucket(buckets.ProductThreeYear, product.ProductId, 3, compareYearIndex, netRevenue);
                if (periodIndex != -1) AddToBucket(buckets.ProductPeriod, product.ProductId, periodCount, periodIndex, netRevenue);
            }

            if (includeCategories)
            {
                var categoryName = catalog.ResolveCategoryName(product);
                if (isTargetYear) AddToBucket(buckets.CategoryQuarterly, categoryName, 4, quarterIndex, netRevenue);
                if (compareYearIndex != -1) AddToBucket(buckets.CategoryThreeYear, categoryName, 3, compareYearIndex, netRevenue);
                if (periodIndex != -1) AddToBucket(buckets.CategoryPeriod, categoryName, periodCount, periodIndex, netRevenue);
            }
        }
    }

    private static void AddToBucket<TKey>(
        Dictionary<TKey, decimal[]> map,
        TKey key,
        int size,
        int index,
        decimal amount) where TKey : notnull
    {
        if (!map.TryGetValue(key, out var values))
        {
            values = new decimal[size];
            map[key] = values;
        }
        values[index] += amount;
    }

    // Map bucket sản phẩm theo 4 quý & kỳ gộp sang DTO trả về.
    private static List<ProductQuarterlySalesRowDto> BuildProductQuarterlyRows(
        IReadOnlyList<ProductCatalogRecord> products,
        Dictionary<int, decimal[]> quarterlyMap,
        Dictionary<int, decimal[]> periodMap,
        int periodCount)
    {
        return products.Select(product =>
        {
            var quarters = quarterlyMap.TryGetValue(product.ProductId, out var values) ? values : new decimal[4];
            var periodVals = periodMap.TryGetValue(product.ProductId, out var pValues) ? pValues : new decimal[periodCount];
            var sku = $"TS-PROD-{product.ProductId}";

            return new ProductQuarterlySalesRowDto
            {
                ProductCode = sku,
                Sku = sku,
                ProductName = product.ProductName,
                CategoryName = NormalizeCategoryName(product.CategoryName),
                ImageUrl = product.ImageUrl,
                Q1 = RoundVnd(quarters[0]),
                Q2 = RoundVnd(quarters[1]),
                Q3 = RoundVnd(quarters[2]),
                Q4 = RoundVnd(quarters[3]),
                PeriodValues = periodVals.Select(RoundVnd).ToList()
            };
        }).ToList();
    }

    // Map bucket sản phẩm chuỗi 3 năm sang DTO trả về.
    private static List<ProductThreeYearSalesRowDto> BuildProductThreeYearRows(
        IReadOnlyList<ProductCatalogRecord> products,
        Dictionary<int, decimal[]> threeYearMap)
    {
        return products.Select(product =>
        {
            var years = threeYearMap.TryGetValue(product.ProductId, out var values) ? values : new decimal[3];
            var sku = $"TS-PROD-{product.ProductId}";

            return new ProductThreeYearSalesRowDto
            {
                ProductCode = sku,
                Sku = sku,
                ProductName = product.ProductName,
                CategoryName = NormalizeCategoryName(product.CategoryName),
                ImageUrl = product.ImageUrl,
                Y1 = RoundVnd(years[0]),
                Y2 = RoundVnd(years[1]),
                Y3 = RoundVnd(years[2])
            };
        }).ToList();
    }

    // Map bucket danh mục (4 quý, 3 năm, kỳ gộp, tỷ trọng %) và sắp xếp giảm dần.
    private static List<CategorySalesMatrixRowDto> BuildCategoryRows(
        IReadOnlyDictionary<string, (int CategoryId, int ProductCount)> categoryMeta,
        Dictionary<string, decimal[]> quarterlyMap,
        Dictionary<string, decimal[]> threeYearMap,
        Dictionary<string, decimal[]> periodMap,
        int periodCount)
    {
        var grandTotalPeriod = periodMap.Values.Sum(arr => arr.Sum());
        var grandTotalYear = grandTotalPeriod > 0
            ? grandTotalPeriod
            : quarterlyMap.Values.Sum(arr => arr[0] + arr[1] + arr[2] + arr[3]);

        return categoryMeta.Select(entry =>
        {
            var categoryName = entry.Key;
            var meta = entry.Value;
            var rawQuarters = quarterlyMap.TryGetValue(categoryName, out var q) ? q : new decimal[4];
            var rawYears = threeYearMap.TryGetValue(categoryName, out var y) ? y : new decimal[3];
            var rawPeriod = periodMap.TryGetValue(categoryName, out var p) ? p : new decimal[periodCount];

            var q1 = RoundVnd(rawQuarters[0]);
            var q2 = RoundVnd(rawQuarters[1]);
            var q3 = RoundVnd(rawQuarters[2]);
            var q4 = RoundVnd(rawQuarters[3]);
            var y1 = RoundVnd(rawYears[0]);
            var y2 = RoundVnd(rawYears[1]);
            var y3 = RoundVnd(rawYears[2]);

            var rawPeriodTotal = rawPeriod.Sum();
            var rawBase = rawPeriodTotal > 0 ? rawPeriodTotal : (rawQuarters[0] + rawQuarters[1] + rawQuarters[2] + rawQuarters[3]);
            var share = grandTotalYear > 0 ? (double)(rawBase / grandTotalYear) * 100.0 : 0.0;
            var roundedPeriod = rawPeriod.Select(RoundVnd).ToList();

            return new CategorySalesMatrixRowDto
            {
                CategoryId = meta.CategoryId,
                CategoryCode = $"DM{meta.CategoryId.ToString().PadLeft(2, '0')}",
                CategoryName = categoryName,
                ProductCount = meta.ProductCount,
                Q1 = q1,
                Q2 = q2,
                Q3 = q3,
                Q4 = q4,
                Y1 = y1,
                Y2 = y2,
                Y3 = y3,
                TotalQuarterly = q1 + q2 + q3 + q4,
                Total3Years = y1 + y2 + y3,
                PeriodValues = roundedPeriod,
                SharePercentage = share
            };
        })
        .OrderByDescending(c => c.PeriodValues.Sum())
        .ToList();
    }

    private static string NormalizeCategoryName(string? categoryName) =>
        string.IsNullOrWhiteSpace(categoryName) ? DefaultCategoryName : categoryName.Trim();

    private static decimal RoundVnd(decimal amount) =>
        Math.Round(amount, 0, MidpointRounding.AwayFromZero);

    #endregion

    #region Internal Support Types

    private sealed record PeriodRange(
        int TargetYear,
        int FromYear,
        int ToYear,
        string GroupBy,
        IReadOnlyList<string> PeriodLabels,
        int CompareYear1,
        int CompareYear2,
        int CompareYear3)
    {
        public IReadOnlyList<int> CompareYears => [CompareYear1, CompareYear2, CompareYear3];
        public int PeriodCount => PeriodLabels.Count;
        public int MinYearNeeded => Math.Min(Math.Min(TargetYear - 1, FromYear), CompareYear1);
        public int MaxYearNeeded => Math.Max(Math.Max(TargetYear, ToYear), CompareYear3);

        public static PeriodRange Create(
            int? year,
            int? compareEndYear,
            int currentVnYear,
            int? fromYear = null,
            int? toYear = null,
            string? groupBy = null)
        {
            var fallbackYear = year is >= 2000 and <= 2100 ? year.Value : currentVnYear;
            var safeTo = toYear is >= 2000 and <= 2100 ? toYear.Value : fallbackYear;
            var safeFrom = fromYear is >= 2000 and <= 2100 ? fromYear.Value : safeTo;
            if (safeFrom > safeTo) (safeFrom, safeTo) = (safeTo, safeFrom);

            var normalizedGroup = (groupBy ?? "quarter").Trim().ToLowerInvariant();
            if (normalizedGroup is not ("year" or "quarter" or "month"))
            {
                normalizedGroup = "quarter";
            }

            var labels = BuildPeriodLabels(safeFrom, safeTo, normalizedGroup);
            var endCompareYear = compareEndYear is >= 2002 and <= 2100 ? compareEndYear.Value : safeTo;

            return new PeriodRange(safeTo, safeFrom, safeTo, normalizedGroup, labels, endCompareYear - 2, endCompareYear - 1, endCompareYear);
        }

        private static List<string> BuildPeriodLabels(int fromYear, int toYear, string groupBy)
        {
            var labels = new List<string>();
            if (groupBy == "year")
            {
                for (int y = fromYear; y <= toYear; y++) labels.Add(y.ToString());
                return labels;
            }

            var singleYear = fromYear == toYear;
            if (groupBy == "month")
            {
                for (int y = fromYear; y <= toYear; y++)
                {
                    for (int m = 1; m <= 12; m++)
                    {
                        labels.Add(singleYear ? $"T{m}" : $"T{m}/{y % 100:D2}");
                    }
                }
                return labels;
            }

            for (int y = fromYear; y <= toYear; y++)
            {
                for (int q = 1; q <= 4; q++)
                {
                    labels.Add(singleYear ? $"Q{q}" : $"Q{q}/{y % 100:D2}");
                }
            }
            return labels;
        }

        public int GetPeriodBucketIndex(DateTime vnDate)
        {
            if (vnDate.Year < FromYear || vnDate.Year > ToYear) return -1;
            var yearOffset = vnDate.Year - FromYear;
            return GroupBy switch
            {
                "year" => yearOffset,
                "month" => (yearOffset * 12) + (vnDate.Month - 1),
                _ => (yearOffset * 4) + ((vnDate.Month - 1) / 3),
            };
        }

        public int GetCompareYearIndex(int orderYear)
        {
            if (orderYear == CompareYear1) return 0;
            if (orderYear == CompareYear2) return 1;
            if (orderYear == CompareYear3) return 2;
            return -1;
        }

        public static DateTime VietnamYearStartUtc(int year) =>
            new DateTime(year, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddHours(-7);
    }

    private sealed record OrderHeaderRecord(
        int OrderId,
        DateTime CreatedAt,
        decimal TotalAmount,
        int? AssignedStaffId,
        decimal TotalCost);

    private sealed record OrderItemLineRecord(
        int VariantId,
        int? VariantProductId,
        string ProductName,
        decimal TotalPrice);

    private sealed record OrderLineRecord(
        OrderHeaderRecord Header,
        decimal ItemsSubtotal,
        IReadOnlyList<OrderItemLineRecord> Items);

    private sealed record PurchaseOrderRecord(DateTime CreatedAt, decimal TotalCost);

    private sealed record SalesStaffRecord(
        int UserId,
        string FullName,
        string? Email);

    private sealed record ProductCatalogRecord(
        int ProductId,
        string ProductName,
        int CategoryId,
        string CategoryName,
        string ImageUrl);

    private sealed class SalesBuckets
    {
        public Dictionary<int, decimal[]> ProductQuarterly { get; } = new();
        public Dictionary<int, decimal[]> ProductThreeYear { get; } = new();
        public Dictionary<int, decimal[]> ProductPeriod { get; } = new();
        public Dictionary<string, decimal[]> CategoryQuarterly { get; } = new(StringComparer.OrdinalIgnoreCase);
        public Dictionary<string, decimal[]> CategoryThreeYear { get; } = new(StringComparer.OrdinalIgnoreCase);
        public Dictionary<string, decimal[]> CategoryPeriod { get; } = new(StringComparer.OrdinalIgnoreCase);
    }

    private sealed class ProductCatalogLookup
    {
        private readonly Dictionary<int, ProductCatalogRecord> _productsById;
        private readonly Dictionary<string, int> _productIdsByExactName = new(StringComparer.OrdinalIgnoreCase);
        private readonly Dictionary<string, (int CategoryId, int ProductCount)> _categoryMeta = new(StringComparer.OrdinalIgnoreCase);
        private int _fallbackCategoryIndex = 1;

        public IReadOnlyList<ProductCatalogRecord> Products { get; }
        public IReadOnlyDictionary<string, (int CategoryId, int ProductCount)> CategoryMeta => _categoryMeta;

        public ProductCatalogLookup(IReadOnlyList<ProductCatalogRecord> products)
        {
            Products = products;
            _productsById = products.ToDictionary(p => p.ProductId);

            foreach (var product in products)
            {
                var trimmedName = product.ProductName.Trim();
                if (!string.IsNullOrEmpty(trimmedName))
                {
                    _productIdsByExactName.TryAdd(trimmedName, product.ProductId);
                }
                RegisterCategoryMetadata(product);
            }
        }

        public ProductCatalogRecord? ResolveProduct(OrderItemLineRecord item)
        {
            if (item.VariantProductId.HasValue && _productsById.TryGetValue(item.VariantProductId.Value, out var byId))
            {
                return byId;
            }

            if (!string.IsNullOrWhiteSpace(item.ProductName) &&
                _productIdsByExactName.TryGetValue(item.ProductName.Trim(), out var resolvedId))
            {
                return _productsById[resolvedId];
            }

            return null;
        }

        public string ResolveCategoryName(ProductCatalogRecord? product)
        {
            if (product is null || string.IsNullOrWhiteSpace(product.CategoryName))
            {
                _categoryMeta.TryAdd(DefaultCategoryName, (_fallbackCategoryIndex++, 0));
                return DefaultCategoryName;
            }

            return product.CategoryName.Trim();
        }

        private void RegisterCategoryMetadata(ProductCatalogRecord product)
        {
            var categoryName = NormalizeCategoryName(product.CategoryName);
            if (_categoryMeta.TryGetValue(categoryName, out var existing))
            {
                var resolvedId = product.CategoryId > 0 ? product.CategoryId : existing.CategoryId;
                _categoryMeta[categoryName] = (resolvedId, existing.ProductCount + 1);
                return;
            }

            var initialId = product.CategoryId > 0 ? product.CategoryId : _fallbackCategoryIndex++;
            _categoryMeta[categoryName] = (initialId, 1);
        }
    }

    #endregion
}
