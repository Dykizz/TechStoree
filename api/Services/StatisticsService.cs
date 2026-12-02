using Microsoft.EntityFrameworkCore;
using WebBanHang.Api.Common;
using WebBanHang.Api.Data;
using WebBanHang.Api.DTOs.Statistics;
using WebBanHang.Api.Enums;
using WebBanHang.Api.Models;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Services;

public class StatisticsService(AppDbContext dbContext) : IStatisticsService
{
    public async Task<StatisticsOverviewDto> GetOverviewAsync(int? year = null, int? compareEndYear = null)
    {
        var currentVnYear = DateTimeHelper.GetVietnamCurrentYear();
        var targetYear = year.HasValue && year.Value >= 2000 && year.Value <= 2100
            ? year.Value
            : currentVnYear;

        var endCompareYear = compareEndYear.HasValue && compareEndYear.Value >= 2002 && compareEndYear.Value <= 2100
            ? compareEndYear.Value
            : targetYear;

        var y1 = endCompareYear - 2;
        var y2 = endCompareYear - 1;
        var y3 = endCompareYear;
        var compareYears = new List<int> { y1, y2, y3 };

        // 1. Lấy danh sách các năm có dữ liệu thực tế (truy vấn cực nhẹ trên cột created_at)
        var orderDates = await dbContext.Orders
            .AsNoTracking()
            .Select(o => o.CreatedAt)
            .ToListAsync();

        var poDates = await dbContext.PurchaseOrders
            .AsNoTracking()
            .Select(po => po.CreatedAt)
            .ToListAsync();

        var availableYearSet = new HashSet<int> { currentVnYear, currentVnYear - 1, currentVnYear - 2, targetYear };
        foreach (var dt in orderDates)
        {
            availableYearSet.Add(DateTimeHelper.ToVietnamTime(dt).Year);
        }
        foreach (var dt in poDates)
        {
            availableYearSet.Add(DateTimeHelper.ToVietnamTime(dt).Year);
        }
        var availableYears = availableYearSet.OrderByDescending(y => y).ToList();

        // Tính khoảng UTC bao phủ tất cả các năm cần tổng hợp (targetYear, targetYear-1 cho YoY, và y1..y3)
        var minYearNeeded = Math.Min(Math.Min(targetYear - 1, y1), targetYear);
        var maxYearNeeded = Math.Max(targetYear, y3);
        var rangeStartUtc = VietnamYearStartUtc(minYearNeeded);
        var rangeEndUtc = VietnamYearStartUtc(maxYearNeeded + 1);

        // 2. Truy vấn gọn nhẹ tất cả đơn hàng hợp lệ trong khung năm cần thiết (không giới hạn số lượng)
        var validOrders = await dbContext.Orders
            .AsNoTracking()
            .Where(o => o.OrderStatus != OrderStatus.CANCELLED
                     && o.OrderStatus != OrderStatus.RETURNED
                     && o.CreatedAt >= rangeStartUtc
                     && o.CreatedAt < rangeEndUtc)
            .Select(o => new
            {
                o.OrderId,
                o.CreatedAt,
                o.TotalAmount,
                o.AssignedStaffId,
                TotalCost = o.Items.Sum(i => i.CostPrice * i.Quantity),
                ItemsSubtotal = o.Items.Sum(i => i.TotalPrice),
                Items = o.Items.Select(i => new
                {
                    i.VariantId,
                    VariantProductId = i.Variant != null ? (int?)i.Variant.ProductId : null,
                    i.ProductName,
                    i.TotalPrice
                }).ToList()
            })
            .ToListAsync();

        // 3. Truy vấn tất cả phiếu nhập COMPLETED trong targetYear
        var targetYearStartUtc = VietnamYearStartUtc(targetYear);
        var targetYearEndUtc = VietnamYearStartUtc(targetYear + 1);

        var completedPOs = await dbContext.PurchaseOrders
            .AsNoTracking()
            .Where(po => po.Status == PurchaseOrderStatus.COMPLETED
                      && po.CreatedAt >= targetYearStartUtc
                      && po.CreatedAt < targetYearEndUtc)
            .Select(po => new { po.CreatedAt, po.TotalCost })
            .ToListAsync();

        // 4. Tính Ma trận Tài chính & KPI (targetYear + YoY với targetYear - 1)
        var revQ = new decimal[4];
        var cogsQ = new decimal[4];
        var importQ = new decimal[4];
        decimal prevYearRevenue = 0m;
        var staffRevenueByUser = new Dictionary<int, decimal[]>();

        foreach (var o in validOrders)
        {
            var vnDate = DateTimeHelper.ToVietnamTime(o.CreatedAt);
            var oYear = vnDate.Year;
            var qIdx = (vnDate.Month - 1) / 3;

            if (oYear == targetYear)
            {
                revQ[qIdx] += o.TotalAmount;
                cogsQ[qIdx] += o.TotalCost;

                if (o.AssignedStaffId.HasValue)
                {
                    var uid = o.AssignedStaffId.Value;
                    if (!staffRevenueByUser.TryGetValue(uid, out var buckets))
                    {
                        buckets = new decimal[4];
                        staffRevenueByUser[uid] = buckets;
                    }
                    buckets[qIdx] += o.TotalAmount;
                }
            }
            else if (oYear == targetYear - 1)
            {
                prevYearRevenue += o.TotalAmount;
            }
        }

        foreach (var po in completedPOs)
        {
            var vnDate = DateTimeHelper.ToVietnamTime(po.CreatedAt);
            if (vnDate.Year == targetYear)
            {
                var qIdx = (vnDate.Month - 1) / 3;
                importQ[qIdx] += po.TotalCost;
            }
        }

        var profitQ = new decimal[4];
        for (int i = 0; i < 4; i++)
        {
            profitQ[i] = revQ[i] - cogsQ[i];
        }

        var financialRows = new List<FinancialMatrixRowDto>
        {
            new()
            {
                MetricType = "revenue",
                MetricName = "Doanh thu bán hàng",
                Q1 = revQ[0], Q2 = revQ[1], Q3 = revQ[2], Q4 = revQ[3]
            },
            new()
            {
                MetricType = "cogs",
                MetricName = "Giá vốn hàng bán (COGS)",
                Q1 = cogsQ[0], Q2 = cogsQ[1], Q3 = cogsQ[2], Q4 = cogsQ[3]
            },
            new()
            {
                MetricType = "grossProfit",
                MetricName = "Lợi nhuận gộp",
                Q1 = profitQ[0], Q2 = profitQ[1], Q3 = profitQ[2], Q4 = profitQ[3],
                IsProfit = true
            },
            new()
            {
                MetricType = "importCost",
                MetricName = "Chi phí nhập kho (PO)",
                Q1 = importQ[0], Q2 = importQ[1], Q3 = importQ[2], Q4 = importQ[3]
            }
        };

        var totalRev = revQ.Sum();
        var totalCogs = cogsQ.Sum();
        var totalImport = importQ.Sum();
        var grossProfit = totalRev - totalCogs;
        var margin = totalRev > 0 ? (double)(grossProfit / totalRev) * 100.0 : 0.0;

        var peakIdx = 0;
        for (int i = 1; i < 4; i++)
        {
            if (revQ[i] > revQ[peakIdx]) peakIdx = i;
        }

        var hasPrevYear = availableYearSet.Contains(targetYear - 1);
        double? growthRate = hasPrevYear && prevYearRevenue > 0
            ? (double)((totalRev - prevYearRevenue) / prevYearRevenue) * 100.0
            : null;

        var financialKpi = new FinancialSummaryKpiDto
        {
            TotalRevenue = totalRev,
            TotalExpense = totalCogs,
            TotalImportCost = totalImport,
            NetProfit = grossProfit,
            ProfitMargin = margin,
            PrevYearRevenue = hasPrevYear ? prevYearRevenue : null,
            RevenueGrowthRate = growthRate,
            PeakQuarter = $"Q{peakIdx + 1}",
            PeakQuarterRevenue = revQ[peakIdx]
        };

        // 5. Doanh số nhân viên phụ trách xử lý đơn hàng (lọc chuẩn RBAC theo quyền Orders.UpdateStatus, loại trừ ADMIN)
        var orderPermission = AppPermissions.Orders.UpdateStatus;
        var salesStaffUsers = await dbContext.Users
            .AsNoTracking()
            .Where(u => u.Employee != null
                     && u.Admin == null
                     && u.UserRoles.Any(ur =>
                         ur.Role != null &&
                         ur.Role.RolePermissions.Any(rp => rp.PermissionId == orderPermission)))
            .Select(u => new
            {
                u.UserId,
                u.FullName,
                u.Email,
                Roles = u.UserRoles
                    .Where(ur => ur.Role != null)
                    .Select(ur => new
                    {
                        ur.RoleId,
                        RoleName = ur.Role!.RoleName,
                        HasOrderUpdatePermission = ur.Role!.RolePermissions.Any(rp => rp.PermissionId == orderPermission)
                    })
                    .ToList()
            })
            .OrderBy(u => u.UserId)
            .ToListAsync();

        var staffSales = salesStaffUsers.Select(s =>
        {
            var buckets = staffRevenueByUser.TryGetValue(s.UserId, out var b) ? b : new decimal[4];
            var primaryRole = s.Roles.FirstOrDefault(r => r.HasOrderUpdatePermission)
                ?? s.Roles.FirstOrDefault(r => !r.RoleId.Equals("USER", StringComparison.OrdinalIgnoreCase));
            var roleTitle = primaryRole != null && !string.IsNullOrWhiteSpace(primaryRole.RoleName)
                ? primaryRole.RoleName
                : (primaryRole?.RoleId ?? string.Empty);

            return new StaffSalesMatrixRowDto
            {
                StaffCode = $"NV{s.UserId.ToString().PadLeft(2, '0')}",
                StaffName = s.FullName,
                RoleTitle = roleTitle,
                Email = s.Email,
                Q1 = buckets[0],
                Q2 = buckets[1],
                Q3 = buckets[2],
                Q4 = buckets[3]
            };
        }).ToList();

        // 6. Doanh số Sản phẩm (Theo 4 quý & 3 năm) + Doanh số Loại sản phẩm (phân bổ doanh thu thuần 1-1 sau Voucher)
        var products = await dbContext.Products
            .AsNoTracking()
            .Select(p => new
            {
                p.ProductId,
                p.ProductName,
                p.CategoryId,
                CategoryName = p.Category != null ? p.Category.CategoryName : "Sản phẩm công nghệ",
                ImageUrl = p.ImageUrl ?? string.Empty
            })
            .OrderBy(p => p.ProductId)
            .ToListAsync();

        var productById = products.ToDictionary(p => p.ProductId);
        var productByExactName = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
        foreach (var p in products)
        {
            var key = p.ProductName.Trim();
            if (!string.IsNullOrEmpty(key))
            {
                productByExactName.TryAdd(key, p.ProductId);
            }
        }

        // Khởi tạo metadata danh mục
        var categoryMeta = new Dictionary<string, (int CategoryId, int ProductCount)>(StringComparer.OrdinalIgnoreCase);
        var fallbackCatIdx = 1;
        foreach (var p in products)
        {
            var catName = string.IsNullOrWhiteSpace(p.CategoryName) ? "Sản phẩm công nghệ" : p.CategoryName.Trim();
            if (categoryMeta.TryGetValue(catName, out var existing))
            {
                categoryMeta[catName] = (p.CategoryId > 0 ? p.CategoryId : existing.CategoryId, existing.ProductCount + 1);
            }
            else
            {
                categoryMeta[catName] = (p.CategoryId > 0 ? p.CategoryId : fallbackCatIdx++, 1);
            }
        }

        var prodQMap = new Dictionary<int, decimal[]>();
        var prodYMap = new Dictionary<int, decimal[]>();
        var catQMap = new Dictionary<string, decimal[]>(StringComparer.OrdinalIgnoreCase);
        var catYMap = new Dictionary<string, decimal[]>(StringComparer.OrdinalIgnoreCase);

        foreach (var o in validOrders)
        {
            if (o.ItemsSubtotal <= 0 || o.TotalAmount <= 0) continue;

            var vnDate = DateTimeHelper.ToVietnamTime(o.CreatedAt);
            var oYear = vnDate.Year;
            var qIdx = (vnDate.Month - 1) / 3;
            var isTargetYear = oYear == targetYear;
            var yIdx = oYear == y1 ? 0 : (oYear == y2 ? 1 : (oYear == y3 ? 2 : -1));

            if (!isTargetYear && yIdx == -1) continue;

            foreach (var item in o.Items)
            {
                var netRev = o.TotalAmount * (item.TotalPrice / o.ItemsSubtotal);

                int? resolvedProductId = null;
                if (item.VariantProductId.HasValue && productById.ContainsKey(item.VariantProductId.Value))
                {
                    resolvedProductId = item.VariantProductId.Value;
                }
                else if (!string.IsNullOrWhiteSpace(item.ProductName) &&
                         productByExactName.TryGetValue(item.ProductName.Trim(), out var pidByName))
                {
                    resolvedProductId = pidByName;
                }

                string catName = "Sản phẩm công nghệ";
                if (resolvedProductId.HasValue)
                {
                    var prod = productById[resolvedProductId.Value];
                    catName = string.IsNullOrWhiteSpace(prod.CategoryName)
                        ? "Sản phẩm công nghệ"
                        : prod.CategoryName.Trim();

                    if (isTargetYear)
                    {
                        if (!prodQMap.TryGetValue(prod.ProductId, out var pq))
                        {
                            pq = new decimal[4];
                            prodQMap[prod.ProductId] = pq;
                        }
                        pq[qIdx] += netRev;
                    }

                    if (yIdx != -1)
                    {
                        if (!prodYMap.TryGetValue(prod.ProductId, out var py))
                        {
                            py = new decimal[3];
                            prodYMap[prod.ProductId] = py;
                        }
                        py[yIdx] += netRev;
                    }
                }
                else if (!categoryMeta.ContainsKey(catName))
                {
                    categoryMeta[catName] = (fallbackCatIdx++, 0);
                }

                if (isTargetYear)
                {
                    if (!catQMap.TryGetValue(catName, out var cq))
                    {
                        cq = new decimal[4];
                        catQMap[catName] = cq;
                    }
                    cq[qIdx] += netRev;
                }

                if (yIdx != -1)
                {
                    if (!catYMap.TryGetValue(catName, out var cy))
                    {
                        cy = new decimal[3];
                        catYMap[catName] = cy;
                    }
                    cy[yIdx] += netRev;
                }
            }
        }

        var productQuarterlySales = products.Select(p =>
        {
            var q = prodQMap.TryGetValue(p.ProductId, out var b) ? b : new decimal[4];
            var sku = $"TS-PROD-{p.ProductId}";
            return new ProductQuarterlySalesRowDto
            {
                ProductCode = sku,
                Sku = sku,
                ProductName = p.ProductName,
                CategoryName = string.IsNullOrWhiteSpace(p.CategoryName) ? "Sản phẩm công nghệ" : p.CategoryName.Trim(),
                ImageUrl = p.ImageUrl,
                Q1 = Math.Round(q[0], 0, MidpointRounding.AwayFromZero),
                Q2 = Math.Round(q[1], 0, MidpointRounding.AwayFromZero),
                Q3 = Math.Round(q[2], 0, MidpointRounding.AwayFromZero),
                Q4 = Math.Round(q[3], 0, MidpointRounding.AwayFromZero)
            };
        }).ToList();

        var productThreeYearSales = products.Select(p =>
        {
            var y = prodYMap.TryGetValue(p.ProductId, out var b) ? b : new decimal[3];
            var sku = $"TS-PROD-{p.ProductId}";
            return new ProductThreeYearSalesRowDto
            {
                ProductCode = sku,
                Sku = sku,
                ProductName = p.ProductName,
                CategoryName = string.IsNullOrWhiteSpace(p.CategoryName) ? "Sản phẩm công nghệ" : p.CategoryName.Trim(),
                ImageUrl = p.ImageUrl,
                Y1 = Math.Round(y[0], 0, MidpointRounding.AwayFromZero),
                Y2 = Math.Round(y[1], 0, MidpointRounding.AwayFromZero),
                Y3 = Math.Round(y[2], 0, MidpointRounding.AwayFromZero)
            };
        }).ToList();

        decimal grandTotalCatYear = catQMap.Values.Sum(arr => arr[0] + arr[1] + arr[2] + arr[3]);

        var categorySales = categoryMeta.Select(kvp =>
        {
            var catName = kvp.Key;
            var meta = kvp.Value;
            var cq = catQMap.TryGetValue(catName, out var qArr) ? qArr : new decimal[4];
            var cy = catYMap.TryGetValue(catName, out var yArr) ? yArr : new decimal[3];

            var q1 = Math.Round(cq[0], 0, MidpointRounding.AwayFromZero);
            var q2 = Math.Round(cq[1], 0, MidpointRounding.AwayFromZero);
            var q3 = Math.Round(cq[2], 0, MidpointRounding.AwayFromZero);
            var q4 = Math.Round(cq[3], 0, MidpointRounding.AwayFromZero);
            var totalQRaw = cq[0] + cq[1] + cq[2] + cq[3];
            var totalQ = q1 + q2 + q3 + q4;

            var vy1 = Math.Round(cy[0], 0, MidpointRounding.AwayFromZero);
            var vy2 = Math.Round(cy[1], 0, MidpointRounding.AwayFromZero);
            var vy3 = Math.Round(cy[2], 0, MidpointRounding.AwayFromZero);
            var total3Y = vy1 + vy2 + vy3;

            var share = grandTotalCatYear > 0 ? (double)(totalQRaw / grandTotalCatYear) * 100.0 : 0.0;

            return new CategorySalesMatrixRowDto
            {
                CategoryId = meta.CategoryId,
                CategoryCode = $"DM{meta.CategoryId.ToString().PadLeft(2, '0')}",
                CategoryName = catName,
                ProductCount = meta.ProductCount,
                Q1 = q1,
                Q2 = q2,
                Q3 = q3,
                Q4 = q4,
                Y1 = vy1,
                Y2 = vy2,
                Y3 = vy3,
                TotalQuarterly = totalQ,
                Total3Years = total3Y,
                SharePercentage = share
            };
        })
        .OrderByDescending(c => c.TotalQuarterly)
        .ToList();

        return new StatisticsOverviewDto
        {
            Year = targetYear,
            CompareYears = compareYears,
            AvailableYears = availableYears,
            FinancialKpi = financialKpi,
            FinancialRows = financialRows,
            StaffSales = staffSales,
            ProductQuarterlySales = productQuarterlySales,
            ProductThreeYearSales = productThreeYearSales,
            CategorySales = categorySales
        };
    }

    private static DateTime VietnamYearStartUtc(int year)
    {
        // 00:00:00 ngày 01/01 theo giờ Việt Nam (+07:00) tương đương 17:00:00 ngày 31/12 năm trước theo UTC
        return new DateTime(year, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddHours(-7);
    }
}
