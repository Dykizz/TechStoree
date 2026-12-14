import 'package:intl/intl.dart';
import '../../../core/utils/json_parse_helper.dart';

/// Bộ định dạng tiền tệ chuẩn kèm ký hiệu đơn vị "đ" (ví dụ: "2.650.000.000 đ")
class NumberDisplayFormatter {
  static final NumberFormat _formatter = NumberFormat('#,###', 'vi_VN');

  static String format(num value) {
    if (value == 0) return '0 đ';
    final formatted = _formatter.format(value.round()).replaceAll(',', '.');
    return '$formatted đ';
  }
}

/// Phân loại dòng chỉ tiêu trong Ma trận Tài chính (Bảng a)
enum FinancialMetricType {
  revenue,
  cogs,
  grossProfit,
  importCost,
}

extension FinancialMetricTypeLabels on FinancialMetricType {
  String get displayName => switch (this) {
        FinancialMetricType.revenue => 'Doanh thu bán hàng',
        FinancialMetricType.cogs => 'Giá vốn hàng bán (COGS)',
        FinancialMetricType.grossProfit => 'Lợi nhuận gộp',
        FinancialMetricType.importCost => 'Chi phí nhập kho (PO)',
      };

  String get description => switch (this) {
        FinancialMetricType.revenue => 'Doanh thu đơn hàng hợp lệ (sau KM & Voucher)',
        FinancialMetricType.cogs => 'Giá vốn hàng bán snapshot lúc khách đặt đơn',
        FinancialMetricType.grossProfit => 'Lãi gộp kinh doanh (Doanh thu - COGS)',
        FinancialMetricType.importCost => 'Tổng tiền chi nhập kho từ phiếu PO COMPLETED',
      };
}

/// Dòng số liệu thống kê tài chính (Bảng a - Hoạt động kinh doanh)
class FinancialMatrixRow {
  final FinancialMetricType metricType;
  final double q1;
  final double q2;
  final double q3;
  final double q4;
  final List<double> periodValues;
  final bool isProfit;

  const FinancialMatrixRow({
    this.metricType = FinancialMetricType.revenue,
    required this.q1,
    required this.q2,
    required this.q3,
    required this.q4,
    this.periodValues = const [],
    this.isProfit = false,
  });

  String get metricName => metricType.displayName;
  double get total => periodValues.isNotEmpty
      ? periodValues.fold(0.0, (a, b) => a + b)
      : (q1 + q2 + q3 + q4);
}

/// Dòng số liệu thống kê doanh số nhân viên (Bảng b)
class StaffSalesMatrixRow {
  final String staffCode;
  final String staffName;
  final String? email;
  final double q1;
  final double q2;
  final double q3;
  final double q4;
  final List<double> periodValues;

  const StaffSalesMatrixRow({
    required this.staffCode,
    required this.staffName,
    this.email,
    required this.q1,
    required this.q2,
    required this.q3,
    required this.q4,
    this.periodValues = const [],
  });

  double get total => periodValues.isNotEmpty
      ? periodValues.fold(0.0, (a, b) => a + b)
      : (q1 + q2 + q3 + q4);
}

/// Dòng số liệu thống kê doanh số sản phẩm qua các năm (Bảng c)
class ProductSalesMatrixRow {
  final String productCode;
  final String sku;
  final String productName;
  final String categoryName;
  final String imageUrl;
  final double y2024;
  final double y2025;
  final double y2026;

  const ProductSalesMatrixRow({
    required this.productCode,
    this.sku = '',
    required this.productName,
    required this.categoryName,
    this.imageUrl = '',
    required this.y2024,
    required this.y2025,
    required this.y2026,
  });

  double get total => y2024 + y2025 + y2026;
}

/// Thẻ tóm lược chỉ số tài chính (KPI điều hành cho Tab 1)
class FinancialSummaryKpi {
  final double totalRevenue;
  final double cogs; // Giá vốn hàng bán (COGS)
  final double totalImportCost; // Chi phí nhập kho thực tế từ PO (Dòng tiền)
  final double grossProfit; // Lợi nhuận gộp = Doanh thu - COGS
  final double profitMargin; // % Biên lợi nhuận gộp
  final double? prevYearRevenue;
  final double? revenueGrowthRate; // % YoY
  final String peakQuarter; // 'Q1', 'Q2', 'Q3', 'Q4'
  final double peakQuarterRevenue;

  const FinancialSummaryKpi({
    required this.totalRevenue,
    required this.cogs,
    this.totalImportCost = 0.0,
    required this.grossProfit,
    required this.profitMargin,
    this.prevYearRevenue,
    this.revenueGrowthRate,
    required this.peakQuarter,
    required this.peakQuarterRevenue,
  });
}

/// Dòng số liệu doanh số sản phẩm theo 4 Quý trong năm (Tab 3 - Chế độ Quý)
class ProductQuarterlySalesMatrixRow {
  final String productCode;
  final String sku;
  final String productName;
  final String categoryName;
  final String imageUrl;
  final double q1;
  final double q2;
  final double q3;
  final double q4;
  final List<double> periodValues;

  const ProductQuarterlySalesMatrixRow({
    required this.productCode,
    this.sku = '',
    required this.productName,
    required this.categoryName,
    this.imageUrl = '',
    required this.q1,
    required this.q2,
    required this.q3,
    required this.q4,
    this.periodValues = const [],
  });

  double get total => periodValues.isNotEmpty
      ? periodValues.fold(0.0, (a, b) => a + b)
      : (q1 + q2 + q3 + q4);
}

/// Dòng số liệu thống kê doanh số theo Loại sản phẩm (Tab 4 - Danh mục)
class CategorySalesMatrixRow {
  final int categoryId;
  final String categoryCode;
  final String categoryName;
  final int productCount;
  final double q1;
  final double q2;
  final double q3;
  final double q4;
  final double y2024;
  final double y2025;
  final double y2026;
  final double totalQuarterly;
  final double total3Years;
  final List<double> periodValues;
  final double sharePercentage; // % Đóng góp doanh thu

  const CategorySalesMatrixRow({
    required this.categoryId,
    required this.categoryCode,
    required this.categoryName,
    required this.productCount,
    required this.q1,
    required this.q2,
    required this.q3,
    required this.q4,
    required this.y2024,
    required this.y2025,
    required this.y2026,
    required this.totalQuarterly,
    required this.total3Years,
    this.periodValues = const [],
    required this.sharePercentage,
  });

  double get periodTotal => periodValues.isNotEmpty
      ? periodValues.fold(0.0, (a, b) => a + b)
      : totalQuarterly;
}

/// Một sản phẩm trong Top 5 bán chạy nhất theo từng quý (Tab 5 - Top 5 SP theo quý)
class TopQuarterlyProductItem {
  final int rank; // Thứ hạng bán chạy 1..5 (tính theo doanh số giảm dần)
  final String productCode;
  final String sku;
  final String productName;
  final String categoryName;
  final String imageUrl;
  final double revenue; // Doanh số bán được trong quý đang chọn

  const TopQuarterlyProductItem({
    required this.rank,
    required this.productCode,
    this.sku = '',
    required this.productName,
    required this.categoryName,
    this.imageUrl = '',
    required this.revenue,
  });
}

/// Dữ liệu danh sách năm thống kê từ `GET /api/statistics/years`
class AvailableYearsData {
  final List<int> availableYears;

  const AvailableYearsData({required this.availableYears});

  factory AvailableYearsData.fromJson(Map<String, dynamic> json) {
    final years = _parseIntList(json['availableYears']);
    return AvailableYearsData(availableYears: years);
  }
}

/// Dữ liệu thống kê tài chính từ `GET /api/statistics/financial`
class FinancialStatisticsData {
  final int year;
  final int fromYear;
  final int toYear;
  final String groupBy;
  final List<String> periodLabels;
  final FinancialSummaryKpi kpi;
  final List<FinancialMatrixRow> rows;

  const FinancialStatisticsData({
    required this.year,
    this.fromYear = 2026,
    this.toYear = 2026,
    this.groupBy = 'quarter',
    this.periodLabels = const ['Q1', 'Q2', 'Q3', 'Q4'],
    required this.kpi,
    required this.rows,
  });

  factory FinancialStatisticsData.empty({int? year}) {
    final y = year ?? DateTime.now().year;
    return FinancialStatisticsData(
      year: y,
      fromYear: y,
      toYear: y,
      groupBy: 'quarter',
      periodLabels: const ['Q1', 'Q2', 'Q3', 'Q4'],
      kpi: const FinancialSummaryKpi(
        totalRevenue: 0,
        cogs: 0,
        totalImportCost: 0,
        grossProfit: 0,
        profitMargin: 0,
        peakQuarter: 'Q1',
        peakQuarterRevenue: 0,
      ),
      rows: const [],
    );
  }

  factory FinancialStatisticsData.fromJson(Map<String, dynamic> json) {
    final parsedYear = JsonParseHelper.parseInt(json['year'], DateTime.now().year);
    final kpiMap = json['kpi'] is Map<String, dynamic>
        ? json['kpi'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final labels = _parseStringList(json['periodLabels']);

    return FinancialStatisticsData(
      year: parsedYear,
      fromYear: JsonParseHelper.parseInt(json['fromYear'], parsedYear),
      toYear: JsonParseHelper.parseInt(json['toYear'], parsedYear),
      groupBy: json['groupBy']?.toString() ?? 'quarter',
      periodLabels: labels.isNotEmpty ? labels : const ['Q1', 'Q2', 'Q3', 'Q4'],
      kpi: _parseFinancialKpi(kpiMap),
      rows: _parseFinancialRows(json['rows']),
    );
  }
}

/// Dữ liệu thống kê doanh số nhân viên từ `GET /api/statistics/staff-sales`
class StaffSalesStatisticsData {
  final int year;
  final int fromYear;
  final int toYear;
  final String groupBy;
  final List<String> periodLabels;
  final List<StaffSalesMatrixRow> rows;

  const StaffSalesStatisticsData({
    required this.year,
    this.fromYear = 2026,
    this.toYear = 2026,
    this.groupBy = 'quarter',
    this.periodLabels = const ['Q1', 'Q2', 'Q3', 'Q4'],
    required this.rows,
  });

  factory StaffSalesStatisticsData.fromJson(Map<String, dynamic> json) {
    final parsedYear = JsonParseHelper.parseInt(json['year'], DateTime.now().year);
    final labels = _parseStringList(json['periodLabels']);
    return StaffSalesStatisticsData(
      year: parsedYear,
      fromYear: JsonParseHelper.parseInt(json['fromYear'], parsedYear),
      toYear: JsonParseHelper.parseInt(json['toYear'], parsedYear),
      groupBy: json['groupBy']?.toString() ?? 'quarter',
      periodLabels: labels.isNotEmpty ? labels : const ['Q1', 'Q2', 'Q3', 'Q4'],
      rows: _parseStaffRows(json['rows']),
    );
  }
}

/// Dữ liệu thống kê doanh số sản phẩm từ `GET /api/statistics/products`
class ProductStatisticsData {
  final int year;
  final int fromYear;
  final int toYear;
  final String groupBy;
  final List<String> periodLabels;
  final List<String> availableCategories;
  final List<int> compareYears;
  final List<ProductQuarterlySalesMatrixRow> quarterlySales;
  final List<ProductSalesMatrixRow> threeYearSales;

  const ProductStatisticsData({
    required this.year,
    this.fromYear = 2026,
    this.toYear = 2026,
    this.groupBy = 'quarter',
    this.periodLabels = const ['Q1', 'Q2', 'Q3', 'Q4'],
    this.availableCategories = const [],
    required this.compareYears,
    required this.quarterlySales,
    required this.threeYearSales,
  });

  factory ProductStatisticsData.fromJson(Map<String, dynamic> json) {
    final parsedYear = JsonParseHelper.parseInt(json['year'], DateTime.now().year);
    final compareYears = _parseIntList(json['compareYears']);
    final labels = _parseStringList(json['periodLabels']);
    final categories = _parseStringList(json['availableCategories']);

    return ProductStatisticsData(
      year: parsedYear,
      fromYear: JsonParseHelper.parseInt(json['fromYear'], parsedYear),
      toYear: JsonParseHelper.parseInt(json['toYear'], parsedYear),
      groupBy: json['groupBy']?.toString() ?? 'quarter',
      periodLabels: labels.isNotEmpty ? labels : const ['Q1', 'Q2', 'Q3', 'Q4'],
      availableCategories: categories,
      compareYears: compareYears.length == 3
          ? compareYears
          : [parsedYear - 2, parsedYear - 1, parsedYear],
      quarterlySales: _parseProductQuarterlyRows(json['quarterlySales']),
      threeYearSales: _parseProductThreeYearRows(json['threeYearSales']),
    );
  }
}

/// Dữ liệu thống kê doanh số danh mục từ `GET /api/statistics/categories`
class CategorySalesStatisticsData {
  final int year;
  final int fromYear;
  final int toYear;
  final String groupBy;
  final List<String> periodLabels;
  final List<int> compareYears;
  final List<CategorySalesMatrixRow> rows;

  const CategorySalesStatisticsData({
    required this.year,
    this.fromYear = 2026,
    this.toYear = 2026,
    this.groupBy = 'quarter',
    this.periodLabels = const ['Q1', 'Q2', 'Q3', 'Q4'],
    required this.compareYears,
    required this.rows,
  });

  factory CategorySalesStatisticsData.fromJson(Map<String, dynamic> json) {
    final parsedYear = JsonParseHelper.parseInt(json['year'], DateTime.now().year);
    final compareYears = _parseIntList(json['compareYears']);
    final labels = _parseStringList(json['periodLabels']);

    return CategorySalesStatisticsData(
      year: parsedYear,
      fromYear: JsonParseHelper.parseInt(json['fromYear'], parsedYear),
      toYear: JsonParseHelper.parseInt(json['toYear'], parsedYear),
      groupBy: json['groupBy']?.toString() ?? 'quarter',
      periodLabels: labels.isNotEmpty ? labels : const ['Q1', 'Q2', 'Q3', 'Q4'],
      compareYears: compareYears.length == 3
          ? compareYears
          : [parsedYear - 2, parsedYear - 1, parsedYear],
      rows: _parseCategoryRows(json['rows']),
    );
  }
}

List<int> _parseIntList(dynamic raw) {
  if (raw is! List) return const [];
  return raw.map((e) => JsonParseHelper.parseInt(e)).where((y) => y > 0).toList();
}

List<String> _parseStringList(dynamic raw) {
  if (raw is! List) return const [];
  return raw.map((e) => e.toString()).toList();
}

List<double> _parseDoubleList(dynamic raw) {
  if (raw is! List) return const [];
  return raw.map((e) => JsonParseHelper.parseDouble(e)).toList();
}

FinancialMetricType _parseMetricType(String? raw) {
  switch ((raw ?? '').trim()) {
    case 'cogs':
      return FinancialMetricType.cogs;
    case 'grossProfit':
      return FinancialMetricType.grossProfit;
    case 'importCost':
      return FinancialMetricType.importCost;
    case 'revenue':
    default:
      return FinancialMetricType.revenue;
  }
}

FinancialSummaryKpi _parseFinancialKpi(Map<String, dynamic> kpiMap) {
  return FinancialSummaryKpi(
    totalRevenue: JsonParseHelper.parseDouble(kpiMap['totalRevenue']),
    cogs: JsonParseHelper.parseDouble(kpiMap['cogs'] ?? kpiMap['totalExpense']),
    totalImportCost: JsonParseHelper.parseDouble(kpiMap['totalImportCost']),
    grossProfit: JsonParseHelper.parseDouble(kpiMap['grossProfit'] ?? kpiMap['netProfit']),
    profitMargin: JsonParseHelper.parseDouble(kpiMap['profitMargin']),
    prevYearRevenue: JsonParseHelper.parseNullableDouble(kpiMap['prevYearRevenue']),
    revenueGrowthRate: JsonParseHelper.parseNullableDouble(kpiMap['revenueGrowthRate']),
    peakQuarter: kpiMap['peakQuarter']?.toString() ?? 'Q1',
    peakQuarterRevenue: JsonParseHelper.parseDouble(kpiMap['peakQuarterRevenue']),
  );
}

List<FinancialMatrixRow> _parseFinancialRows(dynamic raw) {
  return JsonParseHelper.parseJsonList(
    raw,
    (m) => FinancialMatrixRow(
      metricType: _parseMetricType(m['metricType']?.toString()),
      q1: JsonParseHelper.parseDouble(m['q1']),
      q2: JsonParseHelper.parseDouble(m['q2']),
      q3: JsonParseHelper.parseDouble(m['q3']),
      q4: JsonParseHelper.parseDouble(m['q4']),
      periodValues: _parseDoubleList(m['periodValues']),
      isProfit: JsonParseHelper.parseBool(m['isProfit']),
    ),
  );
}

List<StaffSalesMatrixRow> _parseStaffRows(dynamic raw) {
  return JsonParseHelper.parseJsonList(
    raw,
    (m) => StaffSalesMatrixRow(
      staffCode: m['staffCode']?.toString() ?? '',
      staffName: m['staffName']?.toString() ?? '',
      email: m['email']?.toString(),
      q1: JsonParseHelper.parseDouble(m['q1']),
      q2: JsonParseHelper.parseDouble(m['q2']),
      q3: JsonParseHelper.parseDouble(m['q3']),
      q4: JsonParseHelper.parseDouble(m['q4']),
      periodValues: _parseDoubleList(m['periodValues']),
    ),
  );
}

List<ProductQuarterlySalesMatrixRow> _parseProductQuarterlyRows(dynamic raw) {
  return JsonParseHelper.parseJsonList(
    raw,
    (m) => ProductQuarterlySalesMatrixRow(
      productCode: m['productCode']?.toString() ?? '',
      sku: m['sku']?.toString() ?? '',
      productName: m['productName']?.toString() ?? '',
      categoryName: m['categoryName']?.toString() ?? '',
      imageUrl: m['imageUrl']?.toString() ?? '',
      q1: JsonParseHelper.parseDouble(m['q1']),
      q2: JsonParseHelper.parseDouble(m['q2']),
      q3: JsonParseHelper.parseDouble(m['q3']),
      q4: JsonParseHelper.parseDouble(m['q4']),
      periodValues: _parseDoubleList(m['periodValues']),
    ),
  );
}

List<ProductSalesMatrixRow> _parseProductThreeYearRows(dynamic raw) {
  return JsonParseHelper.parseJsonList(
    raw,
    (m) => ProductSalesMatrixRow(
      productCode: m['productCode']?.toString() ?? '',
      sku: m['sku']?.toString() ?? '',
      productName: m['productName']?.toString() ?? '',
      categoryName: m['categoryName']?.toString() ?? '',
      imageUrl: m['imageUrl']?.toString() ?? '',
      y2024: JsonParseHelper.parseDouble(m['y1']),
      y2025: JsonParseHelper.parseDouble(m['y2']),
      y2026: JsonParseHelper.parseDouble(m['y3']),
    ),
  );
}

List<CategorySalesMatrixRow> _parseCategoryRows(dynamic raw) {
  return JsonParseHelper.parseJsonList(
    raw,
    (m) => CategorySalesMatrixRow(
      categoryId: JsonParseHelper.parseInt(m['categoryId']),
      categoryCode: m['categoryCode']?.toString() ?? '',
      categoryName: m['categoryName']?.toString() ?? '',
      productCount: JsonParseHelper.parseInt(m['productCount']),
      q1: JsonParseHelper.parseDouble(m['q1']),
      q2: JsonParseHelper.parseDouble(m['q2']),
      q3: JsonParseHelper.parseDouble(m['q3']),
      q4: JsonParseHelper.parseDouble(m['q4']),
      y2024: JsonParseHelper.parseDouble(m['y1']),
      y2025: JsonParseHelper.parseDouble(m['y2']),
      y2026: JsonParseHelper.parseDouble(m['y3']),
      totalQuarterly: JsonParseHelper.parseDouble(m['totalQuarterly']),
      total3Years: JsonParseHelper.parseDouble(m['total3Years']),
      periodValues: _parseDoubleList(m['periodValues']),
      sharePercentage: JsonParseHelper.parseDouble(m['sharePercentage']),
    ),
  );
}
