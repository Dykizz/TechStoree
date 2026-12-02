import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../../../core/models/app_user.dart';
import '../../../core/models/order.dart';
import '../../../core/models/product.dart';
import '../../../core/models/purchase_order.dart';
import '../../../core/services/api_service.dart';
import '../models/statistics_export_report.dart';
import '../models/statistics_models.dart';

class StatisticsDataset {
  final List<Order> orders;
  final List<PurchaseOrder> purchaseOrders;
  final List<Product> products;
  final List<AppUser> staffList;
  final List<int> availableYears;

  const StatisticsDataset({
    required this.orders,
    required this.purchaseOrders,
    required this.products,
    required this.staffList,
    required this.availableYears,
  });

  factory StatisticsDataset.empty() {
    return const StatisticsDataset(
      orders: [],
      purchaseOrders: [],
      products: [],
      staffList: [],
      availableYears: [2026, 2025, 2024],
    );
  }
}

class StatisticsService {
  /// Lấy toàn bộ tập dữ liệu thực tế từ hệ thống Backend API
  static Future<StatisticsDataset> fetchDataset(ApiService apiService, String? token) async {
    // 1. Tải toàn bộ đơn hàng
    List<Order> orders = [];
    try {
      final paged = await apiService.getAllOrders(page: 1, pageSize: 200, token: token);
      orders = List.from(paged.items);
      if (paged.totalPages > 1) {
        for (int p = 2; p <= paged.totalPages && p <= 5; p++) {
          final next = await apiService.getAllOrders(page: p, pageSize: 200, token: token);
          orders.addAll(next.items);
        }
      }
    } catch (e) {
      debugPrint('[StatisticsService] Lỗi tải đơn hàng: $e');
    }

    // Đơn hàng hợp lệ để tính doanh thu & giá vốn (loại CANCELLED và RETURNED)
    bool isCountableOrder(Order o) {
      final st = o.orderStatus.toUpperCase();
      return st != 'CANCELLED' && st != 'RETURNED';
    }

    // Nạp chi tiết các mặt hàng nếu đơn hàng chưa có OrderItem
    final validOrders = orders.where(isCountableOrder).toList();
    if (validOrders.any((o) => o.items.isEmpty)) {
      final enriched = await Future.wait(validOrders.map((o) async {
        if (o.items.isNotEmpty) return o;
        try {
          final detail = await apiService.getOrderById(o.orderId, token: token);
          return detail ?? o;
        } catch (_) {
          return o;
        }
      }));
      for (final en in enriched) {
        final idx = orders.indexWhere((o) => o.orderId == en.orderId);
        if (idx != -1) orders[idx] = en;
      }
    }

    // 2. Tải toàn bộ phiếu nhập hàng
    List<PurchaseOrder> purchaseOrders = [];
    try {
      purchaseOrders = await apiService.getPurchaseOrders(token: token);
    } catch (e) {
      debugPrint('[StatisticsService] Lỗi tải phiếu nhập: $e');
    }

    // 3. Tải danh sách sản phẩm
    List<Product> products = [];
    try {
      products = await apiService.getAdminProducts(token: token);
    } catch (e) {
      debugPrint('[StatisticsService] Lỗi tải sản phẩm: $e');
    }

    // 4. Tải danh sách nhân sự nội bộ từ /api/employees
    List<AppUser> staffList = [];
    try {
      staffList = await apiService.getAllEmployees(token: token);
    } catch (e) {
      debugPrint('[StatisticsService] Lỗi tải danh sách nhân viên: $e');
    }

    // Đảm bảo chỉ lấy tài khoản nhân sự nội bộ (loại bỏ hoàn toàn khách hàng thông thường)
    staffList = staffList.where((u) {
      final isStaff = u.roles.any((r) => r.toUpperCase() != 'USER') || u.role.toUpperCase() != 'USER';
      return isStaff;
    }).toList();

    // Xác định danh sách năm có dữ liệu thực tế
    final Set<int> yearSet = {DateTime.now().year};
    for (final o in orders) {
      if (o.createdAt != null) yearSet.add(o.createdAt!.year);
    }
    for (final po in purchaseOrders) {
      yearSet.add(po.createdAt.year);
    }
    yearSet.addAll([2024, 2025, 2026]);
    final sortedYears = yearSet.toList()..sort((a, b) => b.compareTo(a));

    return StatisticsDataset(
      orders: orders,
      purchaseOrders: purchaseOrders,
      products: products,
      staffList: staffList,
      availableYears: sortedYears,
    );
  }

  static bool _isCountableOrder(Order o) {
    final st = o.orderStatus.toUpperCase();
    return st != 'CANCELLED' && st != 'RETURNED';
  }

  /// Tính toán Bảng a: Hoạt động kinh doanh (Doanh thu - Giá vốn COGS - Lợi nhuận gộp - Chi phí nhập kho)
  static List<FinancialMatrixRow> calculateFinancialMatrix({
    required StatisticsDataset dataset,
    required int year,
  }) {
    // Khoảng thời gian 4 Quý
    final q1Start = DateTime(year, 1, 1);
    final q1End = DateTime(year, 3, 31, 23, 59, 59);

    final q2Start = DateTime(year, 4, 1);
    final q2End = DateTime(year, 6, 30, 23, 59, 59);

    final q3Start = DateTime(year, 7, 1);
    final q3End = DateTime(year, 9, 30, 23, 59, 59);

    final q4Start = DateTime(year, 10, 1);
    final q4End = DateTime(year, 12, 31, 23, 59, 59);

    Iterable<Order> ordersInRange(DateTime start, DateTime end) {
      return dataset.orders.where((o) =>
          _isCountableOrder(o) &&
          o.createdAt != null &&
          !o.createdAt!.isBefore(start) &&
          !o.createdAt!.isAfter(end));
    }

    double sumOrdersRevenue(DateTime start, DateTime end) =>
        ordersInRange(start, end).fold<double>(0.0, (acc, o) => acc + o.totalAmount);

    double sumOrdersCogs(DateTime start, DateTime end) =>
        ordersInRange(start, end).fold<double>(0.0, (acc, o) => acc + o.effectiveTotalCost);

    double sumPurchaseOrders(DateTime start, DateTime end) {
      return dataset.purchaseOrders
          .where((po) {
            final st = po.status.toUpperCase();
            final isCompleted = st == 'COMPLETE' || st == 'COMPLETED';
            return isCompleted && !po.createdAt.isBefore(start) && !po.createdAt.isAfter(end);
          })
          .fold<double>(0.0, (acc, po) => acc + po.totalCost);
    }

    final revQ1 = sumOrdersRevenue(q1Start, q1End);
    final revQ2 = sumOrdersRevenue(q2Start, q2End);
    final revQ3 = sumOrdersRevenue(q3Start, q3End);
    final revQ4 = sumOrdersRevenue(q4Start, q4End);

    final cogsQ1 = sumOrdersCogs(q1Start, q1End);
    final cogsQ2 = sumOrdersCogs(q2Start, q2End);
    final cogsQ3 = sumOrdersCogs(q3Start, q3End);
    final cogsQ4 = sumOrdersCogs(q4Start, q4End);

    final profitQ1 = revQ1 - cogsQ1;
    final profitQ2 = revQ2 - cogsQ2;
    final profitQ3 = revQ3 - cogsQ3;
    final profitQ4 = revQ4 - cogsQ4;

    final importQ1 = sumPurchaseOrders(q1Start, q1End);
    final importQ2 = sumPurchaseOrders(q2Start, q2End);
    final importQ3 = sumPurchaseOrders(q3Start, q3End);
    final importQ4 = sumPurchaseOrders(q4Start, q4End);

    return [
      FinancialMatrixRow(
        metricType: FinancialMetricType.revenue,
        metricName: 'Doanh thu bán hàng',
        q1: revQ1,
        q2: revQ2,
        q3: revQ3,
        q4: revQ4,
      ),
      FinancialMatrixRow(
        metricType: FinancialMetricType.cogs,
        metricName: 'Giá vốn hàng bán (COGS)',
        q1: cogsQ1,
        q2: cogsQ2,
        q3: cogsQ3,
        q4: cogsQ4,
      ),
      FinancialMatrixRow(
        metricType: FinancialMetricType.grossProfit,
        metricName: 'Lợi nhuận gộp',
        q1: profitQ1,
        q2: profitQ2,
        q3: profitQ3,
        q4: profitQ4,
        isProfit: true,
      ),
      FinancialMatrixRow(
        metricType: FinancialMetricType.importCost,
        metricName: 'Chi phí nhập kho (PO)',
        q1: importQ1,
        q2: importQ2,
        q3: importQ3,
        q4: importQ4,
      ),
    ];
  }

  static String _formatRoleTitle(String role) {
    switch (role.toUpperCase()) {
      case 'ADMIN':
        return 'Quản trị viên';
      case 'SALES_STAFF':
        return 'Nhân viên bán hàng';
      case 'WAREHOUSE_STAFF':
        return 'Thủ kho';
      case 'SURVEY_STAFF':
        return 'Nhân viên khảo sát & CRM';
      default:
        return role;
    }
  }

  /// Tính toán Bảng b: Doanh số theo Nhân viên từ số liệu thực
  static List<StaffSalesMatrixRow> calculateStaffSalesMatrix({
    required StatisticsDataset dataset,
    required int year,
  }) {
    final q1Start = DateTime(year, 1, 1);
    final q1End = DateTime(year, 3, 31, 23, 59, 59);

    final q2Start = DateTime(year, 4, 1);
    final q2End = DateTime(year, 6, 30, 23, 59, 59);

    final q3Start = DateTime(year, 7, 1);
    final q3End = DateTime(year, 9, 30, 23, 59, 59);

    final q4Start = DateTime(year, 10, 1);
    final q4End = DateTime(year, 12, 31, 23, 59, 59);

    final validOrders = dataset.orders.where((o) =>
        _isCountableOrder(o) &&
        o.createdAt != null &&
        o.createdAt!.year == year).toList();

    // Chuẩn hóa nghiệp vụ: Bảng doanh số nhân viên chỉ áp dụng cho bộ phận Bán hàng (SALES_STAFF)
    final salesStaffList = dataset.staffList.where((u) {
      final hasSalesRole = u.roles.any((r) => r.toUpperCase() == 'SALES_STAFF' || r.toUpperCase().contains('SALES'));
      final roleIsSales = u.role.toUpperCase() == 'SALES_STAFF' || u.role.toUpperCase().contains('SALES');
      return hasSalesRole || roleIsSales;
    }).toList();

    List<StaffSalesMatrixRow> result = [];

    for (int i = 0; i < salesStaffList.length; i++) {
      final staff = salesStaffList[i];
      final staffIdNum = int.tryParse(staff.id) ?? -1;

      double sumQuarter(DateTime start, DateTime end) {
        return validOrders.where((o) {
          final isTime = !o.createdAt!.isBefore(start) && !o.createdAt!.isAfter(end);
          if (!isTime) return false;

          // Ưu tiên khớp theo nhân viên phụ trách (assignedStaffId - Write-Once),
          // fallback sang updatedByUserId/updatedByName nếu dữ liệu cũ chưa có assignedStaffId
          if (o.assignedStaffId != null) {
            return o.assignedStaffId == staffIdNum;
          }
          final matchUpdatedId = o.updatedByUserId != null && o.updatedByUserId == staffIdNum;
          final matchUpdatedName = o.updatedByName != null &&
              (o.updatedByName!.toLowerCase() == staff.userName.toLowerCase() ||
               o.updatedByName!.toLowerCase() == staff.fullName.toLowerCase());
          return matchUpdatedId || matchUpdatedName;
        }).fold<double>(0.0, (acc, o) => acc + o.totalAmount);
      }

      final q1 = sumQuarter(q1Start, q1End);
      final q2 = sumQuarter(q2Start, q2End);
      final q3 = sumQuarter(q3Start, q3End);
      final q4 = sumQuarter(q4Start, q4End);

      result.add(StaffSalesMatrixRow(
        staffCode: 'NV${staff.id.padLeft(2, '0')}',
        staffName: staff.fullName,
        roleTitle: _formatRoleTitle(staff.roles.firstWhere((r) => r.toUpperCase() != 'USER', orElse: () => staff.role)),
        email: staff.email,
        q1: q1,
        q2: q2,
        q3: q3,
        q4: q4,
      ));
    }

    return result;
  }

  static _ProductLookups _buildProductLookups(List<Product> products) {
    final byProductId = <int, Product>{};
    final byVariantId = <int, Product>{};
    final byExactName = <String, Product>{};

    for (final product in products) {
      final pid = int.tryParse(product.id);
      if (pid != null && pid > 0) {
        byProductId[pid] = product;
      }
      for (final variant in product.variants) {
        final vid = variant.variantId;
        if (vid != null && vid > 0) {
          byVariantId[vid] = product;
        }
      }
      final nameKey = product.name.trim().toLowerCase();
      if (nameKey.isNotEmpty) {
        byExactName.putIfAbsent(nameKey, () => product);
      }
    }

    return _ProductLookups(
      byProductId: byProductId,
      byVariantId: byVariantId,
      byExactName: byExactName,
    );
  }

  static Product? _resolveItemProduct(OrderItem item, _ProductLookups lookups) {
    if (item.productId != null && item.productId! > 0) {
      final byId = lookups.byProductId[item.productId!];
      if (byId != null) return byId;
    }
    if (item.variantId > 0) {
      final byVariant = lookups.byVariantId[item.variantId];
      if (byVariant != null) return byVariant;
    }
    final nameKey = item.productName.trim().toLowerCase();
    return nameKey.isNotEmpty ? lookups.byExactName[nameKey] : null;
  }

  static double _allocatedItemNetRevenue(
    Order order,
    OrderItem item,
    double itemsSubtotal,
  ) {
    if (itemsSubtotal <= 0 || order.totalAmount <= 0) return 0.0;
    return order.totalAmount * (item.totalPrice / itemsSubtotal);
  }

  /// Tính toán Bảng c: Doanh số theo Sản phẩm qua chuỗi năm từ số liệu thực (phân bổ doanh thu thuần 1-1)
  static List<ProductSalesMatrixRow> calculateProductSalesMatrix({
    required StatisticsDataset dataset,
    required List<int> years, // Ví dụ: [2024, 2025, 2026]
  }) {
    final validOrders = dataset.orders.where((o) =>
        _isCountableOrder(o) &&
        o.createdAt != null).toList();

    final y1 = years.isNotEmpty ? years[0] : 2024;
    final y2 = years.length > 1 ? years[1] : 2025;
    final y3 = years.length > 2 ? years[2] : 2026;

    final lookups = _buildProductLookups(dataset.products);
    final revenueByProductAndYear = <String, Map<int, double>>{};

    for (final order in validOrders) {
      final orderYear = order.createdAt!.year;
      if (orderYear != y1 && orderYear != y2 && orderYear != y3) continue;
      final itemsSubtotal = order.items.fold<double>(0.0, (s, i) => s + i.totalPrice);
      if (itemsSubtotal <= 0) continue;

      for (final item in order.items) {
        final resolved = _resolveItemProduct(item, lookups);
        if (resolved == null) continue;
        final netRev = _allocatedItemNetRevenue(order, item, itemsSubtotal);
        final yearMap = revenueByProductAndYear.putIfAbsent(resolved.id, () => {});
        yearMap[orderYear] = (yearMap[orderYear] ?? 0.0) + netRev;
      }
    }

    return dataset.products.map((product) {
      final yearMap = revenueByProductAndYear[product.id] ?? const {};
      return ProductSalesMatrixRow(
        productCode: product.sku.isNotEmpty ? product.sku : 'SP${product.id.padLeft(2, '0')}',
        sku: product.sku.isNotEmpty ? product.sku : 'TS-PROD-${product.id}',
        productName: product.name,
        categoryName: product.category.isNotEmpty ? product.category : 'Sản phẩm công nghệ',
        imageUrl: product.imageUrl,
        y2024: yearMap[y1] ?? 0.0,
        y2025: yearMap[y2] ?? 0.0,
        y2026: yearMap[y3] ?? 0.0,
      );
    }).toList();
  }

  /// Tính toán Tóm lược chỉ số tài chính (KPI điều hành Tab 1)
  static FinancialSummaryKpi calculateFinancialSummaryKpi({
    required StatisticsDataset dataset,
    required int year,
  }) {
    final rows = calculateFinancialMatrix(dataset: dataset, year: year);
    final revRow = rows.firstWhere((r) => r.metricType == FinancialMetricType.revenue);
    final cogsRow = rows.firstWhere((r) => r.metricType == FinancialMetricType.cogs);
    final profitRow = rows.firstWhere((r) => r.metricType == FinancialMetricType.grossProfit);
    final importRow = rows.firstWhere((r) => r.metricType == FinancialMetricType.importCost);

    final totalRev = revRow.total;
    final totalCogs = cogsRow.total;
    final totalImportCost = importRow.total;
    final grossProfit = profitRow.total;
    final margin = totalRev > 0 ? (grossProfit / totalRev) * 100 : 0.0;

    // Xác định quý có doanh thu cao nhất
    final quarters = {'Q1': revRow.q1, 'Q2': revRow.q2, 'Q3': revRow.q3, 'Q4': revRow.q4};
    var peakQ = 'Q1';
    var peakVal = revRow.q1;
    quarters.forEach((q, val) {
      if (val > peakVal) {
        peakVal = val;
        peakQ = q;
      }
    });

    // So sánh với năm trước đó (YoY)
    double? prevYearRev;
    double? growthRate;
    final prevYear = year - 1;
    if (dataset.availableYears.contains(prevYear)) {
      final prevRows = calculateFinancialMatrix(dataset: dataset, year: prevYear);
      prevYearRev = prevRows.firstWhere((r) => r.metricType == FinancialMetricType.revenue).total;
      if (prevYearRev > 0) {
        growthRate = ((totalRev - prevYearRev) / prevYearRev) * 100;
      }
    }

    return FinancialSummaryKpi(
      totalRevenue: totalRev,
      totalExpense: totalCogs,
      totalImportCost: totalImportCost,
      netProfit: grossProfit,
      profitMargin: margin,
      prevYearRevenue: prevYearRev,
      revenueGrowthRate: growthRate,
      peakQuarter: peakQ,
      peakQuarterRevenue: peakVal,
    );
  }

  /// Tính toán Bảng c (Mới): Doanh số theo Sản phẩm theo 4 Quý trong năm (phân bổ doanh thu thuần 1-1)
  static List<ProductQuarterlySalesMatrixRow> calculateProductQuarterlySalesMatrix({
    required StatisticsDataset dataset,
    required int year,
  }) {
    final validOrders = dataset.orders.where((o) =>
        _isCountableOrder(o) &&
        o.createdAt != null &&
        o.createdAt!.year == year).toList();

    final lookups = _buildProductLookups(dataset.products);
    final quarterMap = <String, List<double>>{};

    for (final order in validOrders) {
      final itemsSubtotal = order.items.fold<double>(0.0, (s, i) => s + i.totalPrice);
      if (itemsSubtotal <= 0) continue;
      final qIdx = ((order.createdAt!.month - 1) ~/ 3).clamp(0, 3);

      for (final item in order.items) {
        final resolved = _resolveItemProduct(item, lookups);
        if (resolved == null) continue;
        final netRev = _allocatedItemNetRevenue(order, item, itemsSubtotal);
        final buckets = quarterMap.putIfAbsent(resolved.id, () => [0.0, 0.0, 0.0, 0.0]);
        buckets[qIdx] += netRev;
      }
    }

    return dataset.products.map((product) {
      final buckets = quarterMap[product.id] ?? const [0.0, 0.0, 0.0, 0.0];
      return ProductQuarterlySalesMatrixRow(
        productCode: product.sku.isNotEmpty ? product.sku : 'SP${product.id.padLeft(2, '0')}',
        sku: product.sku.isNotEmpty ? product.sku : 'TS-PROD-${product.id}',
        productName: product.name,
        categoryName: product.category.isNotEmpty ? product.category : 'Sản phẩm công nghệ',
        imageUrl: product.imageUrl,
        q1: buckets[0],
        q2: buckets[1],
        q3: buckets[2],
        q4: buckets[3],
      );
    }).toList();
  }

  /// Tính toán Bảng d: Doanh số theo Loại sản phẩm (Danh mục) qua 4 Quý và 3 năm
  static List<CategorySalesMatrixRow> calculateCategorySalesMatrix({
    required StatisticsDataset dataset,
    required int year,
    required List<int> years,
  }) {
    // 1. Khởi tạo bucket theo tất cả danh mục sản phẩm hiện có
    final categoryMeta = <String, ({int categoryId, int productCount})>{};
    int fallbackCatIdx = 1;
    for (final p in dataset.products) {
      final catName = p.category.trim().isNotEmpty ? p.category.trim() : 'Sản phẩm công nghệ';
      final existing = categoryMeta[catName];
      final resolvedCatId = p.categoryId > 0
          ? p.categoryId
          : (existing?.categoryId ?? fallbackCatIdx);
      categoryMeta[catName] = (
        categoryId: resolvedCatId,
        productCount: (existing?.productCount ?? 0) + 1,
      );
      if (existing == null) fallbackCatIdx++;
    }

    final validOrders = dataset.orders.where((o) =>
        _isCountableOrder(o) &&
        o.createdAt != null).toList();

    final y1 = years.isNotEmpty ? years[0] : 2024;
    final y2 = years.length > 1 ? years[1] : 2025;
    final y3 = years.length > 2 ? years[2] : 2026;

    final lookups = _buildProductLookups(dataset.products);
    final qBuckets = <String, List<double>>{};
    final yBuckets = <String, Map<int, double>>{};

    for (final order in validOrders) {
      final itemsSubtotal = order.items.fold<double>(0.0, (s, i) => s + i.totalPrice);
      if (itemsSubtotal <= 0) continue;

      final orderDate = order.createdAt!;
      final orderYear = orderDate.year;
      final qIdx = ((orderDate.month - 1) ~/ 3).clamp(0, 3);

      for (final item in order.items) {
        final resolved = _resolveItemProduct(item, lookups);
        final catName = (resolved != null && resolved.category.trim().isNotEmpty)
            ? resolved.category.trim()
            : ((item.categoryName != null && item.categoryName!.trim().isNotEmpty)
                ? item.categoryName!.trim()
                : 'Sản phẩm công nghệ');

        categoryMeta.putIfAbsent(catName, () {
          final cid = item.categoryId != null && item.categoryId! > 0
              ? item.categoryId!
              : fallbackCatIdx++;
          return (categoryId: cid, productCount: 0);
        });

        final netRev = _allocatedItemNetRevenue(order, item, itemsSubtotal);

        if (orderYear == year) {
          final qList = qBuckets.putIfAbsent(catName, () => [0.0, 0.0, 0.0, 0.0]);
          qList[qIdx] += netRev;
        }
        if (orderYear == y1 || orderYear == y2 || orderYear == y3) {
          final yMap = yBuckets.putIfAbsent(catName, () => {});
          yMap[orderYear] = (yMap[orderYear] ?? 0.0) + netRev;
        }
      }
    }

    // Tổng doanh thu toàn bộ các danh mục trong năm được chọn làm mẫu số chung (đảm bảo tổng tỷ trọng = 100%)
    double grandTotalYearRevenue = 0.0;
    for (final qList in qBuckets.values) {
      grandTotalYearRevenue += qList[0] + qList[1] + qList[2] + qList[3];
    }

    final result = categoryMeta.entries.map((entry) {
      final catName = entry.key;
      final meta = entry.value;
      final qList = qBuckets[catName] ?? const [0.0, 0.0, 0.0, 0.0];
      final yMap = yBuckets[catName] ?? const {};
      final totalQ = qList[0] + qList[1] + qList[2] + qList[3];
      final y1Val = yMap[y1] ?? 0.0;
      final y2Val = yMap[y2] ?? 0.0;
      final y3Val = yMap[y3] ?? 0.0;
      final total3Y = y1Val + y2Val + y3Val;
      final share = grandTotalYearRevenue > 0
          ? (totalQ / grandTotalYearRevenue) * 100.0
          : 0.0;

      return CategorySalesMatrixRow(
        categoryId: meta.categoryId,
        categoryCode: 'DM${meta.categoryId.toString().padLeft(2, '0')}',
        categoryName: catName,
        productCount: meta.productCount,
        q1: qList[0],
        q2: qList[1],
        q3: qList[2],
        q4: qList[3],
        y2024: y1Val,
        y2025: y2Val,
        y2026: y3Val,
        totalQuarterly: totalQ,
        total3Years: total3Y,
        sharePercentage: share,
      );
    }).toList();

    // Sắp xếp mặc định theo Doanh thu giảm dần
    result.sort((a, b) => b.totalQuarterly.compareTo(a.totalQuarterly));
    return result;
  }

  /// Lấy Top N (mặc định Top 5) sản phẩm bán chạy nhất trong một quý cụ thể (1..4),
  /// sau đó sắp xếp tập Top N này theo chiều giảm dần hoặc tăng dần.
  static List<TopQuarterlyProductItem> calculateTopProductsByQuarter({
    required List<ProductQuarterlySalesMatrixRow> quarterlyProducts,
    required int quarter,
    int limit = 5,
    bool ascending = false,
  }) {
    final safeQuarter = quarter.clamp(1, 4);

    double revenueOf(ProductQuarterlySalesMatrixRow row) {
      switch (safeQuarter) {
        case 1:
          return row.q1;
        case 2:
          return row.q2;
        case 3:
          return row.q3;
        case 4:
        default:
          return row.q4;
      }
    }

    final positiveRows = quarterlyProducts
        .where((row) => revenueOf(row) > 0)
        .toList();

    // Luôn lấy Top N bán chạy nhất (doanh số giảm dần, tie-breaker theo tên sản phẩm)
    positiveRows.sort((a, b) {
      final cmp = revenueOf(b).compareTo(revenueOf(a));
      if (cmp != 0) return cmp;
      return a.productName.toLowerCase().compareTo(b.productName.toLowerCase());
    });

    final topRows = positiveRows.take(limit).toList();
    final ranked = List<TopQuarterlyProductItem>.generate(topRows.length, (i) {
      final row = topRows[i];
      return TopQuarterlyProductItem(
        rank: i + 1,
        productCode: row.productCode,
        sku: row.sku,
        productName: row.productName,
        categoryName: row.categoryName,
        imageUrl: row.imageUrl,
        revenue: revenueOf(row),
      );
    });

    if (ascending) {
      ranked.sort((a, b) {
        final cmp = a.revenue.compareTo(b.revenue);
        if (cmp != 0) return cmp;
        return b.rank.compareTo(a.rank);
      });
    }

    return ranked;
  }

  /// Xây dựng nguồn dữ liệu báo cáo thống nhất trực tiếp từ `StatisticsOverviewData` của Backend API.
  static StatisticsExportReport buildExportReportFromOverview({
    required StatisticsOverviewData overview,
    required int tabIndex,
    int selectedQuarter = 1,
    bool topProductsAscending = false,
    String? exportedBy,
    DateTime? exportedAt,
  }) {
    final year = overview.year;
    final kpi = overview.financialKpi;
    final timestamp = exportedAt ?? DateTime.now();
    final exporter = exportedBy ?? '';

    if (tabIndex == 0) {
      final rows = overview.financialRows;
      final highlightIndices = <int>{};
      final exportRows = <List<StatisticsExportCell>>[];
      for (var i = 0; i < rows.length; i++) {
        final r = rows[i];
        if (r.isProfit) highlightIndices.add(i);
        exportRows.add([
          StatisticsExportCell.text(r.metricName),
          StatisticsExportCell.currency(r.q1),
          StatisticsExportCell.currency(r.q2),
          StatisticsExportCell.currency(r.q3),
          StatisticsExportCell.currency(r.q4),
          StatisticsExportCell.currency(r.total),
        ]);
      }

      return StatisticsExportReport(
        fileBaseName: 'BaoCao_TaiChinh_$year',
        reportTitle: 'Báo cáo hoạt động kinh doanh năm $year',
        reportSubtitle:
            'Phân tích doanh thu, giá vốn hàng bán, lợi nhuận gộp và chi phí nhập kho theo 4 quý',
        year: year,
        kpi: kpi,
        exportedAt: timestamp,
        exportedBy: exporter,
        headers: [
          'Chỉ tiêu ($year)',
          'Quý 1',
          'Quý 2',
          'Quý 3',
          'Quý 4',
          'Tổng cộng',
        ],
        rows: exportRows,
        rightAlignedColumns: const {1, 2, 3, 4, 5},
        highlightRowIndices: highlightIndices,
        columnWidthWeights: const [2.6, 1.3, 1.3, 1.3, 1.3, 1.5],
      );
    }

    if (tabIndex == 1) {
      final rows = overview.staffSales;
      double sumQ1 = 0, sumQ2 = 0, sumQ3 = 0, sumQ4 = 0, sumTotal = 0;
      final exportRows = rows.map((r) {
        sumQ1 += r.q1;
        sumQ2 += r.q2;
        sumQ3 += r.q3;
        sumQ4 += r.q4;
        sumTotal += r.total;
        return [
          StatisticsExportCell.text(r.staffCode),
          StatisticsExportCell.text(r.staffName),
          StatisticsExportCell.text(r.roleTitle),
          StatisticsExportCell.currency(r.q1),
          StatisticsExportCell.currency(r.q2),
          StatisticsExportCell.currency(r.q3),
          StatisticsExportCell.currency(r.q4),
          StatisticsExportCell.currency(r.total),
        ];
      }).toList();

      final summaryRow = rows.isEmpty
          ? null
          : [
              StatisticsExportCell.text(''),
              StatisticsExportCell.text('Tổng cộng (${rows.length} nhân viên)'),
              StatisticsExportCell.text(''),
              StatisticsExportCell.currency(sumQ1),
              StatisticsExportCell.currency(sumQ2),
              StatisticsExportCell.currency(sumQ3),
              StatisticsExportCell.currency(sumQ4),
              StatisticsExportCell.currency(sumTotal),
            ];

      return StatisticsExportReport(
        fileBaseName: 'BaoCao_DoanhSo_NhanVien_$year',
        reportTitle: 'Báo cáo doanh số nhân viên năm $year',
        reportSubtitle: 'Tổng hợp doanh số bán hàng của đội ngũ nhân viên theo 4 quý',
        year: year,
        kpi: kpi,
        exportedAt: timestamp,
        exportedBy: exporter,
        headers: const [
          'Mã NV',
          'Họ và tên nhân viên',
          'Chức vụ',
          'Quý 1',
          'Quý 2',
          'Quý 3',
          'Quý 4',
          'Tổng cộng',
        ],
        rows: exportRows,
        summaryRow: summaryRow,
        rightAlignedColumns: const {3, 4, 5, 6, 7},
        columnWidthWeights: const [0.9, 2.0, 1.3, 1.2, 1.2, 1.2, 1.2, 1.4],
      );
    }

    if (tabIndex == 2) {
      final rows = overview.productQuarterlySales;
      double sumQ1 = 0, sumQ2 = 0, sumQ3 = 0, sumQ4 = 0, sumTotal = 0;
      final exportRows = rows.map((r) {
        sumQ1 += r.q1;
        sumQ2 += r.q2;
        sumQ3 += r.q3;
        sumQ4 += r.q4;
        sumTotal += r.total;
        return [
          StatisticsExportCell.text(r.productCode),
          StatisticsExportCell.text(r.productName),
          StatisticsExportCell.text(r.categoryName),
          StatisticsExportCell.currency(r.q1),
          StatisticsExportCell.currency(r.q2),
          StatisticsExportCell.currency(r.q3),
          StatisticsExportCell.currency(r.q4),
          StatisticsExportCell.currency(r.total),
        ];
      }).toList();

      final summaryRow = rows.isEmpty
          ? null
          : [
              StatisticsExportCell.text(''),
              StatisticsExportCell.text('Tổng cộng (${rows.length} sản phẩm)'),
              StatisticsExportCell.text(''),
              StatisticsExportCell.currency(sumQ1),
              StatisticsExportCell.currency(sumQ2),
              StatisticsExportCell.currency(sumQ3),
              StatisticsExportCell.currency(sumQ4),
              StatisticsExportCell.currency(sumTotal),
            ];

      return StatisticsExportReport(
        fileBaseName: 'BaoCao_DoanhSo_SanPham_$year',
        reportTitle: 'Báo cáo doanh số sản phẩm năm $year',
        reportSubtitle: 'Chi tiết doanh thu từng dòng sản phẩm theo 4 quý',
        year: year,
        kpi: kpi,
        exportedAt: timestamp,
        exportedBy: exporter,
        headers: const [
          'Mã SP',
          'Tên sản phẩm',
          'Ngành hàng',
          'Quý 1',
          'Quý 2',
          'Quý 3',
          'Quý 4',
          'Tổng cộng',
        ],
        rows: exportRows,
        summaryRow: summaryRow,
        rightAlignedColumns: const {3, 4, 5, 6, 7},
        columnWidthWeights: const [0.9, 2.4, 1.3, 1.15, 1.15, 1.15, 1.15, 1.35],
      );
    }

    if (tabIndex == 4) {
      final safeQuarter = selectedQuarter.clamp(1, 4);
      final topItems = calculateTopProductsByQuarter(
        quarterlyProducts: overview.productQuarterlySales,
        quarter: safeQuarter,
        limit: 5,
        ascending: topProductsAscending,
      );

      double sumRevenue = 0;
      final exportRows = topItems.map((item) {
        sumRevenue += item.revenue;
        return [
          StatisticsExportCell.text('#${item.rank}'),
          StatisticsExportCell.text(item.productCode),
          StatisticsExportCell.text(item.productName),
          StatisticsExportCell.currency(item.revenue),
        ];
      }).toList();

      final summaryRow = topItems.isEmpty
          ? null
          : [
              StatisticsExportCell.text(''),
              StatisticsExportCell.text(''),
              StatisticsExportCell.text('Tổng doanh số Top ${topItems.length} (Quý $safeQuarter)'),
              StatisticsExportCell.currency(sumRevenue),
            ];

      final sortLabel = topProductsAscending ? 'tăng dần' : 'giảm dần';
      return StatisticsExportReport(
        fileBaseName: 'BaoCao_Top5_SanPham_Q${safeQuarter}_$year',
        reportTitle: 'Báo cáo Top 5 sản phẩm bán chạy — Quý $safeQuarter/$year',
        reportSubtitle: 'Xếp hạng Top 5 sản phẩm có doanh số cao nhất Quý $safeQuarter (sắp xếp $sortLabel)',
        year: year,
        kpi: kpi,
        exportedAt: timestamp,
        exportedBy: exporter,
        headers: [
          'Hạng',
          'Mã SP',
          'Tên sản phẩm',
          'Doanh số Quý $safeQuarter',
        ],
        rows: exportRows,
        summaryRow: summaryRow,
        rightAlignedColumns: const {3},
        columnWidthWeights: const [0.7, 1.1, 3.2, 1.8],
      );
    }

    final rows = overview.categorySales;
    double sumQ1 = 0, sumQ2 = 0, sumQ3 = 0, sumQ4 = 0, sumTotal = 0;
    final exportRows = rows.map((r) {
      sumQ1 += r.q1;
      sumQ2 += r.q2;
      sumQ3 += r.q3;
      sumQ4 += r.q4;
      sumTotal += r.totalQuarterly;
      return [
        StatisticsExportCell.text(r.categoryCode),
        StatisticsExportCell.text(r.categoryName),
        StatisticsExportCell.currency(r.q1),
        StatisticsExportCell.currency(r.q2),
        StatisticsExportCell.currency(r.q3),
        StatisticsExportCell.currency(r.q4),
        StatisticsExportCell.currency(r.totalQuarterly),
        StatisticsExportCell.percentage(r.sharePercentage),
      ];
    }).toList();

    final summaryRow = rows.isEmpty
        ? null
        : [
            StatisticsExportCell.text(''),
            StatisticsExportCell.text('Tổng cộng (${rows.length} ngành hàng)'),
            StatisticsExportCell.currency(sumQ1),
            StatisticsExportCell.currency(sumQ2),
            StatisticsExportCell.currency(sumQ3),
            StatisticsExportCell.currency(sumQ4),
            StatisticsExportCell.currency(sumTotal),
            StatisticsExportCell.percentage(sumTotal > 0 ? 100.0 : 0.0),
          ];

    return StatisticsExportReport(
      fileBaseName: 'BaoCao_DoanhSo_LoaiSanPham_$year',
      reportTitle: 'Báo cáo doanh số ngành hàng năm $year',
      reportSubtitle: 'Phân bổ doanh thu và tỷ trọng đóng góp theo từng loại sản phẩm',
      year: year,
      kpi: kpi,
      exportedAt: timestamp,
      exportedBy: exporter,
      headers: const [
        'Mã loại',
        'Tên loại sản phẩm',
        'Quý 1',
        'Quý 2',
        'Quý 3',
        'Quý 4',
        'Tổng cộng',
        'Tỷ trọng (%)',
      ],
      rows: exportRows,
      summaryRow: summaryRow,
      rightAlignedColumns: const {2, 3, 4, 5, 6, 7},
      columnWidthWeights: const [0.95, 2.1, 1.2, 1.2, 1.2, 1.2, 1.35, 0.9],
    );
  }

  /// Xây dựng nguồn dữ liệu báo cáo thống nhất (Single Source of Truth) cho cả Excel (CSV) và PDF.
  static StatisticsExportReport buildExportReport({
    required StatisticsDataset dataset,
    required int tabIndex,
    required int year,
    required List<int> productYears,
    int selectedQuarter = 1,
    bool topProductsAscending = false,
    String? exportedBy,
    DateTime? exportedAt,
  }) {
    final kpi = calculateFinancialSummaryKpi(dataset: dataset, year: year);
    final timestamp = exportedAt ?? DateTime.now();
    final exporter = exportedBy ?? '';

    if (tabIndex == 0) {
      final rows = calculateFinancialMatrix(dataset: dataset, year: year);
      final highlightIndices = <int>{};
      final exportRows = <List<StatisticsExportCell>>[];
      for (var i = 0; i < rows.length; i++) {
        final r = rows[i];
        if (r.isProfit) highlightIndices.add(i);
        exportRows.add([
          StatisticsExportCell.text(r.metricName),
          StatisticsExportCell.currency(r.q1),
          StatisticsExportCell.currency(r.q2),
          StatisticsExportCell.currency(r.q3),
          StatisticsExportCell.currency(r.q4),
          StatisticsExportCell.currency(r.total),
        ]);
      }

      return StatisticsExportReport(
        fileBaseName: 'BaoCao_TaiChinh_$year',
        reportTitle: 'Báo cáo hoạt động kinh doanh năm $year',
        reportSubtitle:
            'Phân tích doanh thu, giá vốn hàng bán, lợi nhuận gộp và chi phí nhập kho theo 4 quý',
        year: year,
        kpi: kpi,
        exportedAt: timestamp,
        exportedBy: exporter,
        headers: [
          'Chỉ tiêu ($year)',
          'Quý 1',
          'Quý 2',
          'Quý 3',
          'Quý 4',
          'Tổng cộng',
        ],
        rows: exportRows,
        rightAlignedColumns: const {1, 2, 3, 4, 5},
        highlightRowIndices: highlightIndices,
        columnWidthWeights: const [2.6, 1.3, 1.3, 1.3, 1.3, 1.5],
      );
    }

    if (tabIndex == 1) {
      final rows = calculateStaffSalesMatrix(dataset: dataset, year: year);
      double sumQ1 = 0, sumQ2 = 0, sumQ3 = 0, sumQ4 = 0, sumTotal = 0;
      final exportRows = rows.map((r) {
        sumQ1 += r.q1;
        sumQ2 += r.q2;
        sumQ3 += r.q3;
        sumQ4 += r.q4;
        sumTotal += r.total;
        return [
          StatisticsExportCell.text(r.staffCode),
          StatisticsExportCell.text(r.staffName),
          StatisticsExportCell.text(r.roleTitle),
          StatisticsExportCell.currency(r.q1),
          StatisticsExportCell.currency(r.q2),
          StatisticsExportCell.currency(r.q3),
          StatisticsExportCell.currency(r.q4),
          StatisticsExportCell.currency(r.total),
        ];
      }).toList();

      final summaryRow = rows.isEmpty
          ? null
          : [
              StatisticsExportCell.text(''),
              StatisticsExportCell.text('Tổng cộng (${rows.length} nhân viên)'),
              StatisticsExportCell.text(''),
              StatisticsExportCell.currency(sumQ1),
              StatisticsExportCell.currency(sumQ2),
              StatisticsExportCell.currency(sumQ3),
              StatisticsExportCell.currency(sumQ4),
              StatisticsExportCell.currency(sumTotal),
            ];

      return StatisticsExportReport(
        fileBaseName: 'BaoCao_DoanhSo_NhanVien_$year',
        reportTitle: 'Báo cáo doanh số nhân viên năm $year',
        reportSubtitle: 'Tổng hợp doanh số bán hàng của đội ngũ nhân viên theo 4 quý',
        year: year,
        kpi: kpi,
        exportedAt: timestamp,
        exportedBy: exporter,
        headers: const [
          'Mã NV',
          'Họ và tên nhân viên',
          'Chức vụ',
          'Quý 1',
          'Quý 2',
          'Quý 3',
          'Quý 4',
          'Tổng cộng',
        ],
        rows: exportRows,
        summaryRow: summaryRow,
        rightAlignedColumns: const {3, 4, 5, 6, 7},
        columnWidthWeights: const [0.9, 2.0, 1.3, 1.2, 1.2, 1.2, 1.2, 1.4],
      );
    }

    if (tabIndex == 2) {
      final rows = calculateProductQuarterlySalesMatrix(dataset: dataset, year: year);
      double sumQ1 = 0, sumQ2 = 0, sumQ3 = 0, sumQ4 = 0, sumTotal = 0;
      final exportRows = rows.map((r) {
        sumQ1 += r.q1;
        sumQ2 += r.q2;
        sumQ3 += r.q3;
        sumQ4 += r.q4;
        sumTotal += r.total;
        return [
          StatisticsExportCell.text(r.productCode),
          StatisticsExportCell.text(r.productName),
          StatisticsExportCell.text(r.categoryName),
          StatisticsExportCell.currency(r.q1),
          StatisticsExportCell.currency(r.q2),
          StatisticsExportCell.currency(r.q3),
          StatisticsExportCell.currency(r.q4),
          StatisticsExportCell.currency(r.total),
        ];
      }).toList();

      final summaryRow = rows.isEmpty
          ? null
          : [
              StatisticsExportCell.text(''),
              StatisticsExportCell.text('Tổng cộng (${rows.length} sản phẩm)'),
              StatisticsExportCell.text(''),
              StatisticsExportCell.currency(sumQ1),
              StatisticsExportCell.currency(sumQ2),
              StatisticsExportCell.currency(sumQ3),
              StatisticsExportCell.currency(sumQ4),
              StatisticsExportCell.currency(sumTotal),
            ];

      return StatisticsExportReport(
        fileBaseName: 'BaoCao_DoanhSo_SanPham_$year',
        reportTitle: 'Báo cáo doanh số sản phẩm năm $year',
        reportSubtitle: 'Chi tiết doanh thu từng dòng sản phẩm theo 4 quý',
        year: year,
        kpi: kpi,
        exportedAt: timestamp,
        exportedBy: exporter,
        headers: const [
          'Mã SP',
          'Tên sản phẩm',
          'Ngành hàng',
          'Quý 1',
          'Quý 2',
          'Quý 3',
          'Quý 4',
          'Tổng cộng',
        ],
        rows: exportRows,
        summaryRow: summaryRow,
        rightAlignedColumns: const {3, 4, 5, 6, 7},
        columnWidthWeights: const [0.9, 2.4, 1.3, 1.15, 1.15, 1.15, 1.15, 1.35],
      );
    }

    if (tabIndex == 4) {
      final safeQuarter = selectedQuarter.clamp(1, 4);
      final quarterlyRows = calculateProductQuarterlySalesMatrix(dataset: dataset, year: year);
      final topItems = calculateTopProductsByQuarter(
        quarterlyProducts: quarterlyRows,
        quarter: safeQuarter,
        limit: 5,
        ascending: topProductsAscending,
      );

      double sumRevenue = 0;
      final exportRows = topItems.map((item) {
        sumRevenue += item.revenue;
        return [
          StatisticsExportCell.text('#${item.rank}'),
          StatisticsExportCell.text(item.productCode),
          StatisticsExportCell.text(item.productName),
          StatisticsExportCell.currency(item.revenue),
        ];
      }).toList();

      final summaryRow = topItems.isEmpty
          ? null
          : [
              StatisticsExportCell.text(''),
              StatisticsExportCell.text(''),
              StatisticsExportCell.text('Tổng doanh số Top ${topItems.length} (Quý $safeQuarter)'),
              StatisticsExportCell.currency(sumRevenue),
            ];

      final sortLabel = topProductsAscending ? 'tăng dần' : 'giảm dần';
      return StatisticsExportReport(
        fileBaseName: 'BaoCao_Top5_SanPham_Q${safeQuarter}_$year',
        reportTitle: 'Báo cáo Top 5 sản phẩm bán chạy — Quý $safeQuarter/$year',
        reportSubtitle: 'Xếp hạng Top 5 sản phẩm có doanh số cao nhất Quý $safeQuarter (sắp xếp $sortLabel)',
        year: year,
        kpi: kpi,
        exportedAt: timestamp,
        exportedBy: exporter,
        headers: [
          'Hạng',
          'Mã SP',
          'Tên sản phẩm',
          'Doanh số Quý $safeQuarter',
        ],
        rows: exportRows,
        summaryRow: summaryRow,
        rightAlignedColumns: const {3},
        columnWidthWeights: const [0.7, 1.1, 3.2, 1.8],
      );
    }

    final rows = calculateCategorySalesMatrix(
      dataset: dataset,
      year: year,
      years: productYears,
    );
    double sumQ1 = 0, sumQ2 = 0, sumQ3 = 0, sumQ4 = 0, sumTotal = 0;
    final exportRows = rows.map((r) {
      sumQ1 += r.q1;
      sumQ2 += r.q2;
      sumQ3 += r.q3;
      sumQ4 += r.q4;
      sumTotal += r.totalQuarterly;
      return [
        StatisticsExportCell.text(r.categoryCode),
        StatisticsExportCell.text(r.categoryName),
        StatisticsExportCell.currency(r.q1),
        StatisticsExportCell.currency(r.q2),
        StatisticsExportCell.currency(r.q3),
        StatisticsExportCell.currency(r.q4),
        StatisticsExportCell.currency(r.totalQuarterly),
        StatisticsExportCell.percentage(r.sharePercentage),
      ];
    }).toList();

    final summaryRow = rows.isEmpty
        ? null
        : [
            StatisticsExportCell.text(''),
            StatisticsExportCell.text('Tổng cộng (${rows.length} ngành hàng)'),
            StatisticsExportCell.currency(sumQ1),
            StatisticsExportCell.currency(sumQ2),
            StatisticsExportCell.currency(sumQ3),
            StatisticsExportCell.currency(sumQ4),
            StatisticsExportCell.currency(sumTotal),
            StatisticsExportCell.percentage(sumTotal > 0 ? 100.0 : 0.0),
          ];

    return StatisticsExportReport(
      fileBaseName: 'BaoCao_DoanhSo_LoaiSanPham_$year',
      reportTitle: 'Báo cáo doanh số ngành hàng năm $year',
      reportSubtitle: 'Phân bổ doanh thu và tỷ trọng đóng góp theo từng loại sản phẩm',
      year: year,
      kpi: kpi,
      exportedAt: timestamp,
      exportedBy: exporter,
      headers: const [
        'Mã loại',
        'Tên loại sản phẩm',
        'Quý 1',
        'Quý 2',
        'Quý 3',
        'Quý 4',
        'Tổng cộng',
        'Tỷ trọng (%)',
      ],
      rows: exportRows,
      summaryRow: summaryRow,
      rightAlignedColumns: const {2, 3, 4, 5, 6, 7},
      columnWidthWeights: const [0.95, 2.1, 1.2, 1.2, 1.2, 1.2, 1.35, 0.9],
    );
  }

  static String _csvLine(List<Object?> cells) {
    return cells
        .map((cell) => '"${(cell ?? '').toString().replaceAll('"', '""')}"')
        .join(',');
  }

  /// Tạo nội dung CSV UTF-8 BOM đồng bộ hoàn toàn (tiêu đề, KPI, cột, số liệu làm tròn, dòng tổng cộng) với PDF.
  static String buildCsvContent(StatisticsExportReport report) {
    final buffer = StringBuffer();
    final exportedAtStr = DateFormat('dd/MM/yyyy HH:mm').format(report.exportedAt);
    final kpi = report.kpi;
    final peakQuarterDisplay = kpi.peakQuarterRevenue > 0
        ? '${kpi.peakQuarter} (${NumberDisplayFormatter.format(kpi.peakQuarterRevenue)})'
        : 'Chưa có dữ liệu';

    // UTF-8 BOM để Excel hiển thị đúng dấu tiếng Việt không bị lỗi font
    buffer.write('\uFEFF');

    // 1. Thông tin chung báo cáo (khớp 100% header PDF)
    buffer.writeln(_csvLine([report.reportTitle.toUpperCase()]));
    buffer.writeln(_csvLine([report.reportSubtitle]));
    buffer.writeln(_csvLine(['Kỳ thống kê', 'Năm ${report.year}', 'Đơn vị tiền tệ', 'VNĐ']));
    buffer.writeln(_csvLine(['Ngày xuất', exportedAtStr, 'Người xuất', report.normalizedExporter]));
    buffer.writeln();

    // 2. Dải chỉ số KPI tổng quan (khớp 100% dải KPI PDF)
    buffer.writeln(_csvLine(['TÓM TẮT CHỈ SỐ KPI NĂM ${report.year}']));
    buffer.writeln(_csvLine(['Chỉ số', 'Giá trị', 'Ghi chú']));
    buffer.writeln(_csvLine([
      'Tổng doanh thu (${report.year})',
      kpi.totalRevenue.round(),
      kpi.revenueGrowthRate != null
          ? 'So với năm ${report.year - 1}: ${kpi.revenueGrowthRate! >= 0 ? '+' : ''}${kpi.revenueGrowthRate!.toStringAsFixed(1)}%'
          : 'Đơn hàng hoàn thành',
    ]));
    buffer.writeln(_csvLine([
      'Giá vốn hàng bán (COGS)',
      kpi.totalExpense.round(),
      'Nhập kho PO: ${NumberDisplayFormatter.format(kpi.totalImportCost)}',
    ]));
    buffer.writeln(_csvLine([
      'Lợi nhuận gộp',
      kpi.netProfit.round(),
      'Biên lợi nhuận: ${kpi.profitMargin.toStringAsFixed(1)}%',
    ]));
    buffer.writeln(_csvLine([
      'Quý đỉnh doanh thu',
      peakQuarterDisplay,
      'Phân bổ 4 quý năm ${report.year}',
    ]));
    buffer.writeln();

    // 3. Bảng số liệu chi tiết + dòng Tổng cộng (khớp 100% bảng PDF)
    buffer.writeln(_csvLine(report.headers));
    for (final row in report.csvRows) {
      buffer.writeln(_csvLine(row));
    }
    final summaryRow = report.csvSummaryRow;
    if (summaryRow != null) {
      buffer.writeln(_csvLine(summaryRow));
    }

    return buffer.toString();
  }

  /// Trích xuất báo cáo thống kê ra file CSV / Excel chuẩn UTF-8 BOM.
  /// Trả về đường dẫn tệp đã lưu, hoặc `null` nếu người dùng bấm Hủy.
  static Future<String?> exportCsvReport(StatisticsExportReport report) async {
    final csvContent = buildCsvContent(report);
    final bytes = utf8.encode(csvContent);
    final fileName = report.csvFileName;

    try {
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Chọn nơi lưu tệp thống kê (CSV / Excel)',
        fileName: fileName,
        bytes: Uint8List.fromList(bytes),
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (savedUri == null) {
        return null;
      }
      final f = File.fromUri(savedUri);
      if (!await f.exists() || await f.length() == 0) {
        await f.writeAsBytes(bytes, flush: true);
      }
      return f.path;
    } catch (e) {
      debugPrint('[StatisticsService] FilePicker CSV thất bại, chuyển sang Downloads: $e');
    }

    // Lưu dự phòng vào Downloads khi FilePicker gặp lỗi hệ thống
    try {
      final userProfile = Platform.environment['USERPROFILE'] ?? 'C:\\Users\\Public';
      final downloadsDir = Directory('$userProfile\\Downloads');
      final targetDir = await downloadsDir.exists() ? downloadsDir.path : userProfile;
      final file = File('$targetDir\\$fileName');
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (e) {
      debugPrint('[StatisticsService] Lỗi lưu file CSV: $e');
      return null;
    }
  }
}

class _ProductLookups {
  final Map<int, Product> byProductId;
  final Map<int, Product> byVariantId;
  final Map<String, Product> byExactName;

  const _ProductLookups({
    required this.byProductId,
    required this.byVariantId,
    required this.byExactName,
  });
}
