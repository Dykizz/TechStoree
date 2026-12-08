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

    // Thống kê tài chính 4 quý và KPI tổng quan cho năm được chọn.
    public async Task<FinancialStatisticsDto> GetFinancialAsync(int? year = null)
    {
        var period = PeriodRange.Create(year, null, DateTimeHelper.GetVietnamCurrentYear());

        var orders = await LoadOrderHeadersAsync(
            PeriodRange.VietnamYearStartUtc(period.TargetYear - 1),
            PeriodRange.VietnamYearStartUtc(period.TargetYear + 1));
        var purchaseOrders = await LoadCompletedPurchaseOrdersAsync(
            PeriodRange.VietnamYearStartUtc(period.TargetYear),
            PeriodRange.VietnamYearStartUtc(period.TargetYear + 1));

        var (kpi, rows) = CalculateFinancial(orders, purchaseOrders, period.TargetYear);

        return new FinancialStatisticsDto
        {
            Year = period.TargetYear,
            Kpi = kpi,
            Rows = rows
        };
    }

    // Thống kê doanh số theo 4 quý của từng nhân viên bán hàng.
    public async Task<StaffSalesStatisticsDto> GetStaffSalesAsync(int? year = null)
    {
        var period = PeriodRange.Create(year, null, DateTimeHelper.GetVietnamCurrentYear());

        var orders = await LoadOrderHeadersAsync(
            PeriodRange.VietnamYearStartUtc(period.TargetYear),
            PeriodRange.VietnamYearStartUtc(period.TargetYear + 1));
        var salesStaff = await LoadSalesStaffAsync();

        return new StaffSalesStatisticsDto
        {
            Year = period.TargetYear,
            Rows = CalculateStaffSales(orders, salesStaff, period.TargetYear)
        };
    }

    // Thống kê doanh số sản phẩm theo 4 quý và chuỗi 3 năm so sánh.
    public async Task<ProductStatisticsDto> GetProductsAsync(int? year = null, int? compareEndYear = null)
    {
        var (period, catalog, buckets) = await LoadProductCategoryContextAsync(
            year,
            compareEndYear,
            includeProducts: true,
            includeCategories: false);

        return new ProductStatisticsDto
        {
            Year = period.TargetYear,
            CompareYears = period.CompareYears.ToList(),
            QuarterlySales = BuildProductQuarterlyRows(catalog.Products, buckets.ProductQuarterly),
            ThreeYearSales = BuildProductThreeYearRows(catalog.Products, buckets.ProductThreeYear)
        };
    }

    // Thống kê doanh số và tỷ trọng đóng góp theo loại sản phẩm.
    public async Task<CategorySalesStatisticsDto> GetCategoriesAsync(int? year = null, int? compareEndYear = null)
    {
        var (period, catalog, buckets) = await LoadProductCategoryContextAsync(
            year,
            compareEndYear,
            includeProducts: false,
            includeCategories: true);

        return new CategorySalesStatisticsDto
        {
            Year = period.TargetYear,
            CompareYears = period.CompareYears.ToList(),
            Rows = BuildCategoryRows(catalog.CategoryMeta, buckets.CategoryQuarterly, buckets.CategoryThreeYear)
        };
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
        var (financialKpi, financialRows) = CalculateFinancial(orderHeaders, purchaseOrders, period.TargetYear);
        var staffSales = CalculateStaffSales(orderHeaders, salesStaff, period.TargetYear);
        var buckets = AccumulateProductAndCategorySales(orderLines, catalog, period);

        return new StatisticsExportSnapshot
        {
            Year = period.TargetYear,
            CompareYears = period.CompareYears.ToList(),
            FinancialKpi = financialKpi,
            FinancialRows = financialRows,
            StaffSales = staffSales,
            ProductQuarterlySales = BuildProductQuarterlyRows(catalog.Products, buckets.ProductQuarterly),
            ProductThreeYearSales = BuildProductThreeYearRows(catalog.Products, buckets.ProductThreeYear),
            CategorySales = BuildCategoryRows(catalog.CategoryMeta, buckets.CategoryQuarterly, buckets.CategoryThreeYear)
        };
    }

    // Tải và gom dữ liệu chung cho báo cáo sản phẩm và danh mục.
    private async Task<(PeriodRange Period, ProductCatalogLookup Catalog, SalesBuckets Buckets)> LoadProductCategoryContextAsync(
        int? year,
        int? compareEndYear,
        bool includeProducts,
        bool includeCategories)
    {
        var period = PeriodRange.Create(year, compareEndYear, DateTimeHelper.GetVietnamCurrentYear());
        var minYear = Math.Min(period.TargetYear, period.CompareYear1);
        var maxYear = Math.Max(period.TargetYear, period.CompareYear3);

        var orders = await LoadOrderLinesAsync(
            PeriodRange.VietnamYearStartUtc(minYear),
            PeriodRange.VietnamYearStartUtc(maxYear + 1));
        var catalog = new ProductCatalogLookup(await LoadProductCatalogAsync());
        var buckets = AccumulateProductAndCategorySales(orders, catalog, period, includeProducts, includeCategories);

        return (period, catalog, buckets);
    }

    #endregion

    #region Database Loaders

    // Lấy tập năm duy nhất từ Orders và PurchaseOrders theo giờ VN (+07:00).
    private async Task<HashSet<int>> LoadAvailableYearsAsync(int currentVnYear)
    {
        var orderYears = await dbContext.Orders
            .AsNoTracking()
            .Select(o => o.CreatedAt.Month == 12 && o.CreatedAt.Day == 31 && o.CreatedAt.Hour >= 17
                ? o.CreatedAt.Year + 1
                : o.CreatedAt.Year)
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
        foreach (var y in orderYears) years.Add(y);
        foreach (var y in poYears) years.Add(y);

        return years;
    }

    // Tải header đơn hợp lệ (không kèm OrderItems) cho Tài chính & Nhân viên.
    private Task<List<OrderHeaderRecord>> LoadOrderHeadersAsync(DateTime rangeStartUtc, DateTime rangeEndUtc)
    {
        return dbContext.Orders
            .AsNoTracking()
            .Where(o => o.OrderStatus != OrderStatus.CANCELLED
                     && o.OrderStatus != OrderStatus.RETURNED
                     && o.CreatedAt >= rangeStartUtc
                     && o.CreatedAt < rangeEndUtc)
            .Select(o => new OrderHeaderRecord(
                o.OrderId,
                o.CreatedAt,
                o.TotalAmount,
                o.AssignedStaffId,
                o.Items.Sum(i => i.CostPrice * i.Quantity)))
            .ToListAsync();
    }

    // Tải đơn hợp lệ kèm chi tiết OrderItems cho Sản phẩm & Danh mục.
    private Task<List<OrderLineRecord>> LoadOrderLinesAsync(DateTime rangeStartUtc, DateTime rangeEndUtc)
    {
        return dbContext.Orders
            .AsNoTracking()
            .Where(o => o.OrderStatus != OrderStatus.CANCELLED
                     && o.OrderStatus != OrderStatus.RETURNED
                     && o.CreatedAt >= rangeStartUtc
                     && o.CreatedAt < rangeEndUtc)
            .Select(o => new OrderLineRecord(
                new OrderHeaderRecord(
                    o.OrderId,
                    o.CreatedAt,
                    o.TotalAmount,
                    o.AssignedStaffId,
                    o.Items.Sum(i => i.CostPrice * i.Quantity)),
                o.Items.Sum(i => i.TotalPrice),
                o.Items.Select(i => new OrderItemLineRecord(
                    i.VariantId,
                    i.Variant != null ? i.Variant.ProductId : null,
                    i.ProductName,
                    i.TotalPrice)).ToList()))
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

    // Tải danh sách nhân viên có quyền xử lý đơn hàng.
    private Task<List<SalesStaffRecord>> LoadSalesStaffAsync()
    {
        var orderPermission = AppPermissions.Orders.UpdateStatus;
        return dbContext.Users
            .AsNoTracking()
            .Where(u => u.Employee != null
                     && u.Admin == null
                     && u.UserRoles.Any(ur =>
                         ur.Role != null &&
                         ur.Role.RolePermissions.Any(rp => rp.PermissionId == orderPermission)))
            .Select(u => new SalesStaffRecord(
                u.UserId,
                u.FullName,
                u.Email,
                u.UserRoles
                    .Where(ur => ur.Role != null)
                    .Select(ur => new StaffRoleRecord(
                        ur.RoleId,
                        ur.Role!.RoleName,
                        ur.Role!.RolePermissions.Any(rp => rp.PermissionId == orderPermission)))
                    .ToList()))
            .OrderBy(u => u.UserId)
            .ToListAsync();
    }

    // Tải danh mục sản phẩm và tên ngành hàng hiện có.
    private Task<List<ProductCatalogRecord>> LoadProductCatalogAsync()
    {
        return dbContext.Products
            .AsNoTracking()
            .Select(p => new ProductCatalogRecord(
                p.ProductId,
                p.ProductName,
                p.CategoryId,
                p.Category != null ? p.Category.CategoryName : DefaultCategoryName,
                p.ImageUrl ?? string.Empty))
            .OrderBy(p => p.ProductId)
            .ToListAsync();
    }

    #endregion

    #region Financial Calculations

    // Tính toán bảng ma trận tài chính 4 quý và bộ KPI điều hành.
    private static (FinancialSummaryKpiDto Kpi, List<FinancialMatrixRowDto> Rows) CalculateFinancial(
        IReadOnlyList<OrderHeaderRecord> orders,
        IReadOnlyList<PurchaseOrderRecord> completedPurchaseOrders,
        int targetYear)
    {
        var (quarterlyRevenue, quarterlyCogs, prevYearRevenue, hasPrevYearOrders) =
            AggregateOrderMetrics(orders, targetYear);
        var quarterlyImportCost = AggregateImportCosts(completedPurchaseOrders, targetYear);

        var rows = BuildFinancialMatrixRows(quarterlyRevenue, quarterlyCogs, quarterlyImportCost);
        var kpi = BuildFinancialKpiSummary(
            quarterlyRevenue,
            quarterlyCogs,
            quarterlyImportCost,
            prevYearRevenue,
            hasPrevYearOrders);

        return (kpi, rows);
    }

    // Gom doanh thu, COGS theo 4 quý của năm chọn và doanh thu năm liền trước.
    private static (decimal[] Revenue, decimal[] Cogs, decimal PrevYearRevenue, bool HasPrevYearOrders) AggregateOrderMetrics(
        IReadOnlyList<OrderHeaderRecord> orders,
        int targetYear)
    {
        var revenue = new decimal[4];
        var cogs = new decimal[4];
        decimal prevYearRevenue = 0m;
        bool hasPrevYearOrders = false;

        foreach (var order in orders)
        {
            var vnDate = DateTimeHelper.ToVietnamTime(order.CreatedAt);
            if (vnDate.Year == targetYear)
            {
                var quarterIndex = (vnDate.Month - 1) / 3;
                revenue[quarterIndex] += order.TotalAmount;
                cogs[quarterIndex] += order.TotalCost;
            }
            else if (vnDate.Year == targetYear - 1)
            {
                hasPrevYearOrders = true;
                prevYearRevenue += order.TotalAmount;
            }
        }

        return (revenue, cogs, prevYearRevenue, hasPrevYearOrders);
    }

    // Gom chi phí nhập kho theo 4 quý từ các phiếu PO đã hoàn thành.
    private static decimal[] AggregateImportCosts(
        IReadOnlyList<PurchaseOrderRecord> purchaseOrders,
        int targetYear)
    {
        var importCosts = new decimal[4];
        foreach (var po in purchaseOrders)
        {
            var vnDate = DateTimeHelper.ToVietnamTime(po.CreatedAt);
            if (vnDate.Year != targetYear) continue;

            var quarterIndex = (vnDate.Month - 1) / 3;
            importCosts[quarterIndex] += po.TotalCost;
        }

        return importCosts;
    }

    // Dựng 4 dòng chỉ tiêu tài chính (Doanh thu, COGS, Lợi nhuận gộp, Nhập kho).
    private static List<FinancialMatrixRowDto> BuildFinancialMatrixRows(
        decimal[] revenue,
        decimal[] cogs,
        decimal[] importCost)
    {
        var profit = new decimal[4];
        for (int i = 0; i < 4; i++)
        {
            profit[i] = revenue[i] - cogs[i];
        }

        (string MetricType, decimal[] Quarters, bool IsProfit)[] definitions =
        [
            ("revenue", revenue, false),
            ("cogs", cogs, false),
            ("grossProfit", profit, true),
            ("importCost", importCost, false)
        ];

        return definitions.Select(d => new FinancialMatrixRowDto
        {
            MetricType = d.MetricType,
            Q1 = d.Quarters[0],
            Q2 = d.Quarters[1],
            Q3 = d.Quarters[2],
            Q4 = d.Quarters[3],
            IsProfit = d.IsProfit
        }).ToList();
    }

    // Tổng hợp các chỉ số KPI tài chính (tổng, biên lợi nhuận, tăng trưởng, quý đỉnh).
    private static FinancialSummaryKpiDto BuildFinancialKpiSummary(
        decimal[] quarterlyRevenue,
        decimal[] quarterlyCogs,
        decimal[] quarterlyImportCost,
        decimal prevYearRevenue,
        bool hasPreviousYear)
    {
        var totalRevenue = quarterlyRevenue.Sum();
        var totalCogs = quarterlyCogs.Sum();
        var totalImportCost = quarterlyImportCost.Sum();
        var grossProfit = totalRevenue - totalCogs;
        var margin = totalRevenue > 0 ? (double)(grossProfit / totalRevenue) * 100.0 : 0.0;

        var peakQuarterIndex = 0;
        for (int i = 1; i < 4; i++)
        {
            if (quarterlyRevenue[i] > quarterlyRevenue[peakQuarterIndex])
            {
                peakQuarterIndex = i;
            }
        }

        double? growthRate = hasPreviousYear && prevYearRevenue > 0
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
            PeakQuarter = $"Q{peakQuarterIndex + 1}",
            PeakQuarterRevenue = quarterlyRevenue[peakQuarterIndex]
        };
    }

    #endregion

    #region Staff Sales Calculations

    // Map doanh số bán hàng 4 quý vào từng nhân viên.
    private static List<StaffSalesMatrixRowDto> CalculateStaffSales(
        IReadOnlyList<OrderHeaderRecord> orders,
        IReadOnlyList<SalesStaffRecord> salesStaff,
        int targetYear)
    {
        var revenueByStaffId = AggregateStaffQuarterlyRevenue(orders, targetYear);

        return salesStaff.Select(staff =>
        {
            var quarters = revenueByStaffId.TryGetValue(staff.UserId, out var buckets)
                ? buckets
                : new decimal[4];

            return new StaffSalesMatrixRowDto
            {
                StaffCode = $"NV{staff.UserId.ToString().PadLeft(2, '0')}",
                StaffName = staff.FullName,
                RoleTitle = ResolvePrimaryRoleTitle(staff.Roles),
                Email = staff.Email,
                Q1 = quarters[0],
                Q2 = quarters[1],
                Q3 = quarters[2],
                Q4 = quarters[3]
            };
        }).ToList();
    }

    // Cộng dồn doanh thu theo quý cho từng nhân viên phụ trách đơn.
    private static Dictionary<int, decimal[]> AggregateStaffQuarterlyRevenue(
        IReadOnlyList<OrderHeaderRecord> orders,
        int targetYear)
    {
        var revenueByStaffId = new Dictionary<int, decimal[]>();

        foreach (var order in orders)
        {
            if (!order.AssignedStaffId.HasValue) continue;

            var vnDate = DateTimeHelper.ToVietnamTime(order.CreatedAt);
            if (vnDate.Year != targetYear) continue;

            var staffId = order.AssignedStaffId.Value;
            if (!revenueByStaffId.TryGetValue(staffId, out var quarters))
            {
                quarters = new decimal[4];
                revenueByStaffId[staffId] = quarters;
            }

            var quarterIndex = (vnDate.Month - 1) / 3;
            quarters[quarterIndex] += order.TotalAmount;
        }

        return revenueByStaffId;
    }

    // Chọn chức danh chính ưu tiên vai trò có quyền cập nhật đơn hàng.
    private static string ResolvePrimaryRoleTitle(IReadOnlyList<StaffRoleRecord> roles)
    {
        var primaryRole = roles.FirstOrDefault(r => r.HasOrderUpdatePermission)
            ?? roles.FirstOrDefault(r => !r.RoleId.Equals("USER", StringComparison.OrdinalIgnoreCase));

        if (primaryRole is null) return string.Empty;
        return !string.IsNullOrWhiteSpace(primaryRole.RoleName)
            ? primaryRole.RoleName
            : primaryRole.RoleId;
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
            if (!isTargetYear && compareYearIndex == -1) continue;

            var quarterIndex = (vnDate.Month - 1) / 3;
            AccumulateOrderItems(
                order,
                catalog,
                buckets,
                isTargetYear,
                quarterIndex,
                compareYearIndex,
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
        bool includeProducts,
        bool includeCategories)
    {
        foreach (var item in order.Items)
        {
            var netRevenue = order.Header.TotalAmount * (item.TotalPrice / order.ItemsSubtotal);
            var product = catalog.ResolveProduct(item);

            if (includeProducts && product is not null)
            {
                if (isTargetYear) AddToBucket(buckets.ProductQuarterly, product.ProductId, 4, quarterIndex, netRevenue);
                if (compareYearIndex != -1) AddToBucket(buckets.ProductThreeYear, product.ProductId, 3, compareYearIndex, netRevenue);
            }

            if (includeCategories)
            {
                var categoryName = catalog.ResolveCategoryName(product);
                if (isTargetYear) AddToBucket(buckets.CategoryQuarterly, categoryName, 4, quarterIndex, netRevenue);
                if (compareYearIndex != -1) AddToBucket(buckets.CategoryThreeYear, categoryName, 3, compareYearIndex, netRevenue);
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

    // Map bucket sản phẩm theo 4 quý sang DTO trả về.
    private static List<ProductQuarterlySalesRowDto> BuildProductQuarterlyRows(
        IReadOnlyList<ProductCatalogRecord> products,
        Dictionary<int, decimal[]> quarterlyMap)
    {
        return products.Select(product =>
        {
            var quarters = quarterlyMap.TryGetValue(product.ProductId, out var values) ? values : new decimal[4];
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
                Q4 = RoundVnd(quarters[3])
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

    // Map bucket danh mục (4 quý, 3 năm, tỷ trọng %) và sắp xếp giảm dần.
    private static List<CategorySalesMatrixRowDto> BuildCategoryRows(
        IReadOnlyDictionary<string, (int CategoryId, int ProductCount)> categoryMeta,
        Dictionary<string, decimal[]> quarterlyMap,
        Dictionary<string, decimal[]> threeYearMap)
    {
        var grandTotalYear = quarterlyMap.Values.Sum(arr => arr[0] + arr[1] + arr[2] + arr[3]);

        return categoryMeta.Select(entry =>
        {
            var categoryName = entry.Key;
            var meta = entry.Value;
            var rawQuarters = quarterlyMap.TryGetValue(categoryName, out var q) ? q : new decimal[4];
            var rawYears = threeYearMap.TryGetValue(categoryName, out var y) ? y : new decimal[3];

            var q1 = RoundVnd(rawQuarters[0]);
            var q2 = RoundVnd(rawQuarters[1]);
            var q3 = RoundVnd(rawQuarters[2]);
            var q4 = RoundVnd(rawQuarters[3]);
            var y1 = RoundVnd(rawYears[0]);
            var y2 = RoundVnd(rawYears[1]);
            var y3 = RoundVnd(rawYears[2]);

            var rawTotalYear = rawQuarters[0] + rawQuarters[1] + rawQuarters[2] + rawQuarters[3];
            var share = grandTotalYear > 0 ? (double)(rawTotalYear / grandTotalYear) * 100.0 : 0.0;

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
                SharePercentage = share
            };
        })
        .OrderByDescending(c => c.TotalQuarterly)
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
        int CompareYear1,
        int CompareYear2,
        int CompareYear3)
    {
        public IReadOnlyList<int> CompareYears => [CompareYear1, CompareYear2, CompareYear3];
        public int MinYearNeeded => Math.Min(TargetYear - 1, CompareYear1);
        public int MaxYearNeeded => Math.Max(TargetYear, CompareYear3);

        public static PeriodRange Create(int? year, int? compareEndYear, int currentVnYear)
        {
            var targetYear = year is >= 2000 and <= 2100 ? year.Value : currentVnYear;
            var endCompareYear = compareEndYear is >= 2002 and <= 2100 ? compareEndYear.Value : targetYear;

            return new PeriodRange(targetYear, endCompareYear - 2, endCompareYear - 1, endCompareYear);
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

    private sealed record StaffRoleRecord(string RoleId, string RoleName, bool HasOrderUpdatePermission);

    private sealed record SalesStaffRecord(
        int UserId,
        string FullName,
        string? Email,
        IReadOnlyList<StaffRoleRecord> Roles);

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
        public Dictionary<string, decimal[]> CategoryQuarterly { get; } = new(StringComparer.OrdinalIgnoreCase);
        public Dictionary<string, decimal[]> CategoryThreeYear { get; } = new(StringComparer.OrdinalIgnoreCase);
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
