import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import '../../../core/models/app_user.dart';
import '../../../core/models/order.dart';
import '../../../core/models/product.dart';
import '../../../core/models/purchase_order.dart';
import '../../../core/services/api_service.dart';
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

          // Khớp theo ID người phụ trách / xác nhận đơn hàng (updatedByUserId hoặc updatedByName)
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

  /// Trích xuất bảng số liệu ra file CSV / Excel thuần UTF-8 BOM
  static Future<String?> exportCsvFile({
    required String fileName,
    required List<String> headers,
    required List<List<dynamic>> rows,
  }) async {
    final buffer = StringBuffer();
    // Ghi UTF-8 BOM để Excel hiển thị đúng dấu tiếng Việt không bị lỗi font
    buffer.write('\uFEFF');

    // Dòng tiêu đề
    buffer.writeln(headers.map((h) => '"$h"').join(','));

    // Các dòng dữ liệu
    for (final row in rows) {
      buffer.writeln(row.map((cell) => '"${cell.toString().replaceAll('"', '""')}"').join(','));
    }

    final bytes = utf8.encode(buffer.toString());

    try {
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Chọn nơi lưu tệp thống kê (CSV / Excel)',
        fileName: fileName,
        bytes: Uint8List.fromList(bytes),
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (savedUri != null) {
        final f = File.fromUri(savedUri);
        if (!await f.exists() || await f.length() == 0) {
          await f.writeAsBytes(bytes);
        }
        return f.path;
      }
    } catch (_) {}

    // Lưu dự phòng vào Downloads
    try {
      final userProfile = Platform.environment['USERPROFILE'] ?? 'C:\\Users\\Public';
      final downloadsDir = Directory('$userProfile\\Downloads');
      final targetDir = await downloadsDir.exists() ? downloadsDir.path : userProfile;
      final file = File('$targetDir\\$fileName');
      await file.writeAsBytes(bytes);
      return file.path;
    } catch (e) {
      debugPrint('[StatisticsService] Lỗi lưu file: $e');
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
