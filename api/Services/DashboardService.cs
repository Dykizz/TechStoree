using System.Globalization;
using Microsoft.EntityFrameworkCore;
using WebBanHang.Api.Common;
using WebBanHang.Api.Data;
using WebBanHang.Api.DTOs.Dashboard;
using WebBanHang.Api.DTOs.Orders;
using WebBanHang.Api.DTOs.PurchaseOrders;
using WebBanHang.Api.DTOs.Reviews;
using WebBanHang.Api.DTOs.Surveys;
using WebBanHang.Api.DTOs.Vouchers;
using WebBanHang.Api.Enums;
using WebBanHang.Api.Extensions;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Services;

/// <summary>
/// Dịch vụ tổng hợp toàn bộ chỉ số Dashboard trực tiếp từ PostgreSQL (1 request duy nhất, không giới hạn số bản ghi).
/// </summary>
public class DashboardService(
    AppDbContext dbContext,
    IReviewService reviewService) : IDashboardService
{
    private static readonly TimeSpan VnOffset = TimeSpan.FromHours(7);

    private sealed record OrderDashboardRow(
        int OrderId,
        DateTime CreatedAt,
        DateTime? PaidAt,
        decimal TotalAmount,
        OrderStatus OrderStatus,
        PaymentStatus PaymentStatus,
        List<OrderItemDashboardRow> Items);

    private sealed record OrderItemDashboardRow(
        int VariantId,
        int? ProductId,
        string ProductName,
        string VariantName,
        string? ImageUrl,
        int Quantity,
        decimal TotalPrice,
        decimal CostPrice);

    private sealed record PoDashboardRow(
        DateTime CreatedAt,
        decimal TotalCost,
        PurchaseOrderStatus Status);

    private sealed record ProductCatalogRow(
        int ProductId,
        string ProductName,
        string? ImageUrl,
        int CategoryId,
        string CategoryName,
        List<VariantCatalogRow> Variants);

    private sealed record VariantCatalogRow(
        int VariantId,
        int ProductId,
        string VariantName,
        string? ImageUrl,
        int StockQuantity);

    public async Task<DashboardOverviewDto> GetOverviewAsync(
        DateTime? startDate,
        DateTime? endDate,
        DateTime? prevStartDate,
        DateTime? prevEndDate,
        DashboardPermissionScope scope)
    {
        var nowVn = DateTimeHelper.ToVietnamTime(DateTime.UtcNow);
        var defaultEndVn = new DateTime(nowVn.Year, nowVn.Month, nowVn.Day, 23, 59, 59);
        var defaultStartVn = defaultEndVn.Date.AddDays(-6);

        var startVn = NormalizeToVnLocal(startDate) ?? defaultStartVn;
        var endVn = NormalizeToVnLocal(endDate) ?? defaultEndVn;
        if (endVn < startVn) endVn = startVn.Date.AddDays(1).AddSeconds(-1);

        var span = endVn - startVn;
        var prevEndVn = NormalizeToVnLocal(prevEndDate) ?? startVn.AddSeconds(-1);
        var prevStartVn = NormalizeToVnLocal(prevStartDate) ?? prevEndVn.Subtract(span);

        var startUtc = VnToUtc(startVn);
        var endUtc = VnToUtc(endVn);
        var prevStartUtc = VnToUtc(prevStartVn);
        var prevEndUtc = VnToUtc(prevEndVn);

        var minRangeUtc = prevStartUtc < startUtc ? prevStartUtc : startUtc;
        var maxRangeUtc = prevEndUtc > endUtc ? prevEndUtc : endUtc;

        var orders = scope.CanViewOrders
            ? await LoadOrdersInRangeAsync(minRangeUtc, maxRangeUtc)
            : [];
        var recentOrders = scope.CanViewOrders
            ? await LoadRecentOrdersAsync()
            : [];

        var purchaseOrders = scope.CanViewPurchaseOrders
            ? await LoadPurchaseOrdersInRangeAsync(minRangeUtc, maxRangeUtc)
            : [];
        var recentPurchaseOrders = scope.CanViewPurchaseOrders
            ? await LoadRecentPurchaseOrdersAsync()
            : [];

        var products = scope.CanViewProducts
            ? await LoadProductsAsync()
            : [];

        var (currCustomers, prevCustomers) = scope.CanViewCustomers
            ? await CountCustomersAsync(startUtc, endUtc, prevStartUtc, prevEndUtc)
            : (0, 0);

        var surveyMetric = scope.CanViewSurveys
            ? await BuildSurveyMetricAsync()
            : new SurveyOverviewMetricDto();

        var promoVoucherMetric = (scope.CanViewPromotions || scope.CanViewVouchers)
            ? await BuildPromoVoucherMetricAsync(scope.CanViewPromotions, scope.CanViewVouchers)
            : new PromotionVoucherOverviewMetricDto();

        ReviewStatisticsDto? reviewMetric = scope.CanViewReviews
            ? await reviewService.GetReviewStatisticsAsync()
            : null;

        // Phân tách kỳ hiện tại & kỳ trước
        // Phân bố trạng thái đơn tính theo CreatedAt; doanh thu/COGS/lợi nhuận gộp tính theo PaidAt (đồng bộ với StatisticsService)
        var currOrders = orders.Where(o => o.CreatedAt >= startUtc && o.CreatedAt <= endUtc).ToList();
        var prevOrders = orders.Where(o => o.CreatedAt >= prevStartUtc && o.CreatedAt <= prevEndUtc).ToList();

        var currValidOrders = orders
            .Where(o => IsCountableOrder(o) && EffectivePaidAt(o) >= startUtc && EffectivePaidAt(o) <= endUtc)
            .ToList();
        var prevValidOrders = orders
            .Where(o => IsCountableOrder(o) && EffectivePaidAt(o) >= prevStartUtc && EffectivePaidAt(o) <= prevEndUtc)
            .ToList();

        var currRevenue = currValidOrders.Sum(o => o.TotalAmount);
        var prevRevenue = prevValidOrders.Sum(o => o.TotalAmount);

        var currCogs = currValidOrders.Sum(o => o.Items.Sum(i => i.CostPrice * i.Quantity));
        var prevCogs = prevValidOrders.Sum(o => o.Items.Sum(i => i.CostPrice * i.Quantity));

        var currGrossProfit = currRevenue - currCogs;
        var prevGrossProfit = prevRevenue - prevCogs;
        var grossMargin = currRevenue > 0 ? (double)(currGrossProfit / currRevenue) * 100.0 : 0.0;

        var rawGrossProfitKpi = DashboardMetricKpiDto.Calculate(currGrossProfit, prevGrossProfit);
        var grossProfitKpi = prevGrossProfit <= 0
            ? new DashboardMetricKpiDto
            {
                Current = currGrossProfit,
                Previous = prevGrossProfit,
                PercentageChange = rawGrossProfitKpi.PercentageChange,
                IsPositiveTrend = currGrossProfit >= 0
            }
            : rawGrossProfitKpi;

        var currValidPOs = purchaseOrders
            .Where(po => po.CreatedAt >= startUtc && po.CreatedAt <= endUtc && po.Status == PurchaseOrderStatus.COMPLETED)
            .ToList();
        var prevValidPOs = purchaseOrders
            .Where(po => po.CreatedAt >= prevStartUtc && po.CreatedAt <= prevEndUtc && po.Status == PurchaseOrderStatus.COMPLETED)
            .ToList();

        var currImportCost = currValidPOs.Sum(po => po.TotalCost);
        var prevImportCost = prevValidPOs.Sum(po => po.TotalCost);

        var currAov = currValidOrders.Count > 0 ? currRevenue / currValidOrders.Count : 0m;
        var prevAov = prevValidOrders.Count > 0 ? prevRevenue / prevValidOrders.Count : 0m;

        var variantAlerts = BuildVariantInventoryAlerts(products);

        return new DashboardOverviewDto
        {
            Revenue = DashboardMetricKpiDto.Calculate(currRevenue, prevRevenue),
            GrossProfit = grossProfitKpi,
            GrossMargin = grossMargin,
            Cogs = currCogs,
            OrdersCount = DashboardMetricKpiDto.Calculate(currValidOrders.Count, prevValidOrders.Count),
            ImportCost = DashboardMetricKpiDto.Calculate(currImportCost, prevImportCost),
            Aov = DashboardMetricKpiDto.Calculate(currAov, prevAov),
            NewCustomers = DashboardMetricKpiDto.Calculate(currCustomers, prevCustomers),
            LowStockVariants = DashboardMetricKpiDto.Calculate(variantAlerts.Count, variantAlerts.Count, invertTrend: true),
            TrendPoints = BuildTrendPoints(startVn, endVn, currValidOrders, currValidPOs),
            OrderStatusList = BuildOrderStatusDistribution(currOrders),
            PaymentStatusList = BuildPaymentStatusDistribution(currOrders),
            TopProducts = BuildTopProducts(currValidOrders, products),
            CategoryMetrics = BuildCategoryMetrics(currValidOrders, products),
            VariantAlerts = variantAlerts,
            SurveyMetric = surveyMetric,
            PromoVoucherMetric = promoVoucherMetric,
            ReviewMetric = reviewMetric,
            RecentOrders = recentOrders,
            RecentPurchaseOrders = recentPurchaseOrders
        };
    }

    private static bool IsCountableOrder(OrderDashboardRow o) =>
        o.OrderStatus != OrderStatus.CANCELLED
        && o.OrderStatus != OrderStatus.RETURNED
        && o.PaymentStatus == PaymentStatus.PAID;

    private static DateTime? NormalizeToVnLocal(DateTime? dt)
    {
        if (!dt.HasValue) return null;
        return dt.Value.Kind == DateTimeKind.Utc
            ? DateTimeHelper.ToVietnamTime(dt.Value)
            : DateTime.SpecifyKind(dt.Value, DateTimeKind.Unspecified);
    }

    private static DateTime VnToUtc(DateTime vnLocal) =>
        DateTime.SpecifyKind(vnLocal.Subtract(VnOffset), DateTimeKind.Utc);

    private static DateTime EffectivePaidAt(OrderDashboardRow o) => o.PaidAt ?? o.CreatedAt;

    private Task<List<OrderDashboardRow>> LoadOrdersInRangeAsync(DateTime minUtc, DateTime maxUtc)
    {
        return dbContext.Orders
            .AsNoTracking()
            .Where(o => (o.CreatedAt >= minUtc && o.CreatedAt <= maxUtc) ||
                        (o.PaidAt.HasValue && o.PaidAt.Value >= minUtc && o.PaidAt.Value <= maxUtc))
            .Select(o => new OrderDashboardRow(
                o.OrderId,
                o.CreatedAt,
                o.PaidAt,
                o.TotalAmount,
                o.OrderStatus,
                o.PaymentStatus,
                o.Items.Select(i => new OrderItemDashboardRow(
                    i.VariantId,
                    i.Variant != null ? i.Variant.ProductId : null,
                    i.ProductName,
                    i.VariantName,
                    i.Variant != null ? i.Variant.ImageUrl : null,
                    i.Quantity,
                    i.TotalPrice,
                    i.CostPrice)).ToList()))
            .ToListAsync();
    }

    private async Task<List<OrderBaseDto>> LoadRecentOrdersAsync()
    {
        var orders = await dbContext.Orders
            .AsNoTracking()
            .Include(o => o.Items)
            .Include(o => o.UpdatedByUser)
            .Include(o => o.AssignedStaff)
            .OrderByDescending(o => o.CreatedAt)
            .Take(10)
            .ToListAsync();

        return orders.Select(o => o.ToOrderBaseDto(includeCostInfo: true)).ToList();
    }

    private Task<List<PoDashboardRow>> LoadPurchaseOrdersInRangeAsync(DateTime minUtc, DateTime maxUtc)
    {
        return dbContext.PurchaseOrders
            .AsNoTracking()
            .Where(po => po.CreatedAt >= minUtc && po.CreatedAt <= maxUtc)
            .Select(po => new PoDashboardRow(po.CreatedAt, po.TotalCost, po.Status))
            .ToListAsync();
    }

    private async Task<List<PurchaseOrderBaseDto>> LoadRecentPurchaseOrdersAsync()
    {
        var pos = await dbContext.PurchaseOrders
            .AsNoTracking()
            .Include(po => po.Supplier)
            .Include(po => po.CreatedByUser)
            .OrderByDescending(po => po.CreatedAt)
            .Take(5)
            .ToListAsync();

        return pos.Select(po => po.ToPurchaseOrderBaseDto()).ToList();
    }

    private Task<List<ProductCatalogRow>> LoadProductsAsync()
    {
        return dbContext.Products
            .AsNoTracking()
            .Select(p => new ProductCatalogRow(
                p.ProductId,
                p.ProductName,
                p.ImageUrl,
                p.CategoryId,
                p.Category != null ? p.Category.CategoryName : "Khác",
                p.Variants.Select(v => new VariantCatalogRow(
                    v.VariantId,
                    v.ProductId,
                    v.VariantName,
                    v.ImageUrl,
                    v.StockQuantity)).ToList()))
            .ToListAsync();
    }

    private async Task<(int curr, int prev)> CountCustomersAsync(
        DateTime startUtc,
        DateTime endUtc,
        DateTime prevStartUtc,
        DateTime prevEndUtc)
    {
        var minUtc = prevStartUtc < startUtc ? prevStartUtc : startUtc;
        var maxUtc = prevEndUtc > endUtc ? prevEndUtc : endUtc;

        var dates = await dbContext.Users
            .AsNoTracking()
            .Where(u => u.Customer != null && u.CreatedAt >= minUtc && u.CreatedAt <= maxUtc)
            .Select(u => u.CreatedAt)
            .ToListAsync();

        var curr = dates.Count(d => d >= startUtc && d <= endUtc);
        var prev = dates.Count(d => d >= prevStartUtc && d <= prevEndUtc);
        return (curr, prev);
    }

    private async Task<SurveyOverviewMetricDto> BuildSurveyMetricAsync()
    {
        var activeSurveys = await dbContext.Surveys
            .AsNoTracking()
            .Include(s => s.Assignments)
            .Where(s => s.IsActive)
            .OrderByDescending(s => s.CreatedAt)
            .ToListAsync();

        var dtos = activeSurveys.Select(s => s.ToAdminListDto()).ToList();
        var totalAssigned = dtos.Sum(s => s.TotalAssigned);
        var totalCompleted = dtos.Sum(s => s.TotalCompleted);
        var avgRate = dtos.Count > 0 ? dtos.Average(s => s.ResponseRatePercent) : 0.0;

        return new SurveyOverviewMetricDto
        {
            ActiveSurveysCount = dtos.Count,
            TotalAssigned = totalAssigned,
            TotalCompleted = totalCompleted,
            AverageResponseRate = avgRate,
            ActiveSurveys = dtos
        };
    }

    private async Task<PromotionVoucherOverviewMetricDto> BuildPromoVoucherMetricAsync(
        bool canViewPromotions,
        bool canViewVouchers)
    {
        var nowUtc = DateTime.UtcNow;
        var activePromotionsCount = 0;
        if (canViewPromotions)
        {
            var activeProductPromos = await dbContext.ProductPromotions
                .AsNoTracking()
                .CountAsync(p => p.IsActive && p.Campaign.IsActive && p.Campaign.StartDate <= nowUtc && p.Campaign.EndDate >= nowUtc);
            var activeOrderPromos = await dbContext.OrderPromotions
                .AsNoTracking()
                .CountAsync(p => p.IsActive && p.Campaign.IsActive && p.Campaign.StartDate <= nowUtc && p.Campaign.EndDate >= nowUtc);
            activePromotionsCount = activeProductPromos + activeOrderPromos;
        }

        if (!canViewVouchers)
        {
            return new PromotionVoucherOverviewMetricDto
            {
                ActivePromotionsCount = activePromotionsCount
            };
        }

        var vouchers = await dbContext.Vouchers
            .Include(v => v.Campaign)
            .AsNoTracking()
            .OrderByDescending(v => v.UsedCount)
            .ToListAsync();

        var voucherDtos = vouchers.Select(v => v.ToVoucherBaseDto(nowUtc)).ToList();
        var activeVouchersCount = voucherDtos.Count(v => v.Status == VoucherCampaignStatus.ACTIVE || v.EndDate > nowUtc);
        var totalUsed = voucherDtos.Sum(v => v.UsedCount);
        var totalLimit = voucherDtos.Sum(v => v.UsageLimit ?? 0);
        var usageRate = totalLimit > 0 ? ((double)totalUsed / totalLimit) * 100.0 : 0.0;

        return new PromotionVoucherOverviewMetricDto
        {
            ActivePromotionsCount = activePromotionsCount,
            ActiveVouchersCount = activeVouchersCount,
            TotalVouchersUsed = totalUsed,
            TotalVouchersLimit = totalLimit,
            VoucherUsageRate = usageRate,
            TopVouchers = voucherDtos.Take(5).ToList()
        };
    }

    private static List<VariantInventoryAlertDto> BuildVariantInventoryAlerts(List<ProductCatalogRow> products)
    {
        var alerts = new List<VariantInventoryAlertDto>();

        foreach (var p in products)
        {
            foreach (var v in p.Variants)
            {
                if (v.StockQuantity > 20) continue;

                var isOut = v.StockQuantity == 0;
                var isLow = v.StockQuantity <= 10;
                alerts.Add(new VariantInventoryAlertDto
                {
                    ProductId = p.ProductId,
                    VariantId = v.VariantId,
                    ProductName = p.ProductName,
                    VariantName = v.VariantName,
                    ImageUrl = !string.IsNullOrEmpty(v.ImageUrl) ? v.ImageUrl : p.ImageUrl,
                    StockQuantity = v.StockQuantity,
                    StatusLabel = isOut ? "Hết hàng" : (isLow ? "Sắp hết" : "Tồn kho thấp"),
                    IsOutOfStock = isOut
                });
            }
        }

        return alerts.OrderBy(a => a.StockQuantity).ToList();
    }

    private static List<RevenueTrendPointDto> BuildTrendPoints(
        DateTime startVn,
        DateTime endVn,
        List<OrderDashboardRow> validOrders,
        List<PoDashboardRow> validPOs)
    {
        var points = new List<RevenueTrendPointDto>();
        var totalDays = (endVn.Date - startVn.Date).Days + 1;

        // 1 ngày -> chia theo khung 2 giờ
        if (totalDays <= 1)
        {
            for (int hour = 0; hour < 24; hour += 2)
            {
                var bucketStartVn = new DateTime(startVn.Year, startVn.Month, startVn.Day, hour, 0, 0);
                var bucketEndVn = new DateTime(startVn.Year, startVn.Month, startVn.Day, hour + 1, 59, 59);
                var bStartUtc = VnToUtc(bucketStartVn);
                var bEndUtc = VnToUtc(bucketEndVn);

                var bOrders = validOrders.Where(o => EffectivePaidAt(o) >= bStartUtc && EffectivePaidAt(o) <= bEndUtc).ToList();
                var bPos = validPOs.Where(po => po.CreatedAt >= bStartUtc && po.CreatedAt <= bEndUtc).ToList();

                points.Add(new RevenueTrendPointDto
                {
                    DateKey = bucketStartVn,
                    DisplayLabel = $"{hour:00}:00",
                    FullDateLabel = $"{FormatWeekday(bucketStartVn)}, {bucketStartVn:dd/MM/yyyy HH:mm}",
                    Revenue = bOrders.Sum(o => o.TotalAmount),
                    ImportCost = bPos.Sum(po => po.TotalCost),
                    OrderCount = bOrders.Count
                });
            }
            return points;
        }

        // <= 31 ngày -> theo từng ngày
        if (totalDays <= 31)
        {
            for (int i = 0; i < totalDays; i++)
            {
                var day = startVn.Date.AddDays(i);
                var dayStartVn = day;
                var dayEndVn = day.AddDays(1).AddSeconds(-1);
                var bStartUtc = VnToUtc(dayStartVn);
                var bEndUtc = VnToUtc(dayEndVn);

                var bOrders = validOrders.Where(o => EffectivePaidAt(o) >= bStartUtc && EffectivePaidAt(o) <= bEndUtc).ToList();
                var bPos = validPOs.Where(po => po.CreatedAt >= bStartUtc && po.CreatedAt <= bEndUtc).ToList();

                points.Add(new RevenueTrendPointDto
                {
                    DateKey = dayStartVn,
                    DisplayLabel = dayStartVn.ToString("dd/MM", CultureInfo.InvariantCulture),
                    FullDateLabel = $"{FormatWeekday(dayStartVn)}, {dayStartVn:dd/MM/yyyy}",
                    Revenue = bOrders.Sum(o => o.TotalAmount),
                    ImportCost = bPos.Sum(po => po.TotalCost),
                    OrderCount = bOrders.Count
                });
            }
            return points;
        }

        // <= 180 ngày -> theo tuần / 2 tuần
        if (totalDays <= 180)
        {
            int stepDays = totalDays > 90 ? 14 : 7;
            for (int i = 0; i < totalDays; i += stepDays)
            {
                var bucketStartVn = startVn.Date.AddDays(i);
                var bucketEndVn = bucketStartVn.AddDays(stepDays).AddSeconds(-1);
                if (bucketEndVn > endVn) bucketEndVn = endVn;

                var bStartUtc = VnToUtc(bucketStartVn);
                var bEndUtc = VnToUtc(bucketEndVn);

                var bOrders = validOrders.Where(o => EffectivePaidAt(o) >= bStartUtc && EffectivePaidAt(o) <= bEndUtc).ToList();
                var bPos = validPOs.Where(po => po.CreatedAt >= bStartUtc && po.CreatedAt <= bEndUtc).ToList();

                points.Add(new RevenueTrendPointDto
                {
                    DateKey = bucketStartVn,
                    DisplayLabel = bucketStartVn.ToString("dd/MM", CultureInfo.InvariantCulture),
                    FullDateLabel = $"Tuần từ {bucketStartVn:dd/MM} đến {bucketEndVn:dd/MM/yyyy}",
                    Revenue = bOrders.Sum(o => o.TotalAmount),
                    ImportCost = bPos.Sum(po => po.TotalCost),
                    OrderCount = bOrders.Count
                });
            }
            return points;
        }

        // > 180 ngày -> theo tháng
        for (int monthOffset = 0; monthOffset < 12; monthOffset++)
        {
            var bucketStartVn = new DateTime(startVn.Year, startVn.Month, 1).AddMonths(monthOffset);
            if (bucketStartVn > endVn) break;

            var bucketEndVn = bucketStartVn.AddMonths(1).AddSeconds(-1);
            if (bucketEndVn > endVn) bucketEndVn = endVn;

            var bStartUtc = VnToUtc(bucketStartVn);
            var bEndUtc = VnToUtc(bucketEndVn);

            var bOrders = validOrders.Where(o => o.CreatedAt >= bStartUtc && o.CreatedAt <= bEndUtc).ToList();
            var bPos = validPOs.Where(po => po.CreatedAt >= bStartUtc && po.CreatedAt <= bEndUtc).ToList();

            points.Add(new RevenueTrendPointDto
            {
                DateKey = bucketStartVn,
                DisplayLabel = $"T{bucketStartVn.Month}",
                FullDateLabel = $"Tháng {bucketStartVn.Month}/{bucketStartVn.Year}",
                Revenue = bOrders.Sum(o => o.TotalAmount),
                ImportCost = bPos.Sum(po => po.TotalCost),
                OrderCount = bOrders.Count
            });
        }

        return points;
    }

    private static string FormatWeekday(DateTime dt) => dt.DayOfWeek switch
    {
        DayOfWeek.Monday => "Thứ Hai",
        DayOfWeek.Tuesday => "Thứ Ba",
        DayOfWeek.Wednesday => "Thứ Tư",
        DayOfWeek.Thursday => "Thứ Năm",
        DayOfWeek.Friday => "Thứ Sáu",
        DayOfWeek.Saturday => "Thứ Bảy",
        DayOfWeek.Sunday => "Chủ Nhật",
        _ => string.Empty
    };

    private static List<StatusDistributionItemDto> BuildOrderStatusDistribution(List<OrderDashboardRow> orders)
    {
        var specs = new (OrderStatus Status, string Code, string Label)[]
        {
            (OrderStatus.PENDING, "PENDING", "Chờ xác nhận"),
            (OrderStatus.CONFIRMED, "CONFIRMED", "Đã xác nhận"),
            (OrderStatus.SHIPPING, "SHIPPING", "Đang giao"),
            (OrderStatus.DELIVERED, "DELIVERED", "Đã giao"),
            (OrderStatus.CANCELLED, "CANCELLED", "Đã hủy")
        };

        var total = orders.Count;
        return specs.Select(s =>
        {
            var count = orders.Count(o => o.OrderStatus == s.Status);
            return new StatusDistributionItemDto
            {
                StatusCode = s.Code,
                DisplayName = s.Label,
                Count = count,
                Percentage = total > 0 ? ((double)count / total) * 100.0 : 0.0
            };
        }).ToList();
    }

    private static List<StatusDistributionItemDto> BuildPaymentStatusDistribution(List<OrderDashboardRow> orders)
    {
        var specs = new (PaymentStatus Status, string Code, string Label)[]
        {
            (PaymentStatus.PAID, "PAID", "Đã thanh toán"),
            (PaymentStatus.PENDING, "PENDING", "Chờ thanh toán"),
            (PaymentStatus.FAILED, "FAILED", "Thất bại"),
            (PaymentStatus.REFUNDED, "REFUNDED", "Đã hoàn tiền")
        };

        var total = orders.Count;
        return specs.Select(s =>
        {
            var count = orders.Count(o => o.PaymentStatus == s.Status);
            return new StatusDistributionItemDto
            {
                StatusCode = s.Code,
                DisplayName = s.Label,
                Count = count,
                Percentage = total > 0 ? ((double)count / total) * 100.0 : 0.0
            };
        }).ToList();
    }

    private static List<TopProductItemDto> BuildTopProducts(
        List<OrderDashboardRow> validOrders,
        List<ProductCatalogRow> products)
    {
        var variantLookup = new Dictionary<int, (int ProductId, string ProductName, string? ImageUrl)>();
        foreach (var p in products)
        {
            foreach (var v in p.Variants)
            {
                variantLookup[v.VariantId] = (
                    v.ProductId,
                    p.ProductName,
                    !string.IsNullOrEmpty(v.ImageUrl) ? v.ImageUrl : p.ImageUrl);
            }
        }

        var map = new Dictionary<int, TopProductItemDto>();
        foreach (var order in validOrders)
        {
            foreach (var item in order.Items)
            {
                var hasLookup = variantLookup.TryGetValue(item.VariantId, out var lookup);
                var prodId = hasLookup ? lookup.ProductId : (item.ProductId ?? 0);
                var prodName = hasLookup ? lookup.ProductName : item.ProductName;
                var img = !string.IsNullOrEmpty(item.ImageUrl) ? item.ImageUrl : (hasLookup ? lookup.ImageUrl : null);

                if (map.TryGetValue(item.VariantId, out var existing))
                {
                    existing.QuantitySold += item.Quantity;
                    existing.Revenue += item.TotalPrice;
                    if (existing.ProductId == 0 && prodId != 0) existing.ProductId = prodId;
                    if (string.IsNullOrEmpty(existing.ImageUrl) && !string.IsNullOrEmpty(img)) existing.ImageUrl = img;
                }
                else
                {
                    map[item.VariantId] = new TopProductItemDto
                    {
                        VariantId = item.VariantId,
                        ProductId = prodId,
                        ProductName = prodName,
                        VariantName = item.VariantName,
                        ImageUrl = img,
                        QuantitySold = item.Quantity,
                        Revenue = item.TotalPrice
                    };
                }
            }
        }

        return map.Values.OrderByDescending(x => x.Revenue).Take(6).ToList();
    }

    private static List<CategoryMetricItemDto> BuildCategoryMetrics(
        List<OrderDashboardRow> validOrders,
        List<ProductCatalogRow> products)
    {
        var revMap = new Dictionary<string, decimal>(StringComparer.OrdinalIgnoreCase);
        var qtyMap = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
        var catalogCountMap = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
        var categoryIdMap = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
        var variantCategoryMap = new Dictionary<int, string>();
        var nameCategoryMap = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);

        foreach (var p in products)
        {
            var cat = string.IsNullOrWhiteSpace(p.CategoryName) ? "Khác" : p.CategoryName.Trim();
            catalogCountMap[cat] = catalogCountMap.GetValueOrDefault(cat) + 1;
            categoryIdMap.TryAdd(cat, p.CategoryId);
            nameCategoryMap[p.ProductName.Trim()] = cat;
            foreach (var v in p.Variants)
            {
                variantCategoryMap[v.VariantId] = cat;
            }
        }

        foreach (var order in validOrders)
        {
            foreach (var item in order.Items)
            {
                var cat = variantCategoryMap.GetValueOrDefault(item.VariantId)
                    ?? nameCategoryMap.GetValueOrDefault(item.ProductName.Trim())
                    ?? "Danh mục khác";

                revMap[cat] = revMap.GetValueOrDefault(cat) + item.TotalPrice;
                qtyMap[cat] = qtyMap.GetValueOrDefault(cat) + item.Quantity;
            }
        }

        if (revMap.Count > 0)
        {
            var totalRev = revMap.Values.Sum();
            return revMap
                .Select(kv => new CategoryMetricItemDto
                {
                    CategoryId = categoryIdMap.GetValueOrDefault(kv.Key),
                    CategoryName = kv.Key,
                    Revenue = kv.Value,
                    QuantitySold = qtyMap.GetValueOrDefault(kv.Key),
                    ProductCount = catalogCountMap.GetValueOrDefault(kv.Key),
                    Percentage = totalRev > 0 ? (double)(kv.Value / totalRev) * 100.0 : 0.0
                })
                .OrderByDescending(c => c.Revenue)
                .ToList();
        }

        var totalProd = catalogCountMap.Values.Sum();
        return catalogCountMap
            .Select(kv => new CategoryMetricItemDto
            {
                CategoryId = categoryIdMap.GetValueOrDefault(kv.Key),
                CategoryName = kv.Key,
                Revenue = 0m,
                QuantitySold = 0,
                ProductCount = kv.Value,
                Percentage = totalProd > 0 ? ((double)kv.Value / totalProd) * 100.0 : 0.0
            })
            .OrderByDescending(c => c.ProductCount)
            .ToList();
    }
}
