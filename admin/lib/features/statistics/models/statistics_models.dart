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

/// Dòng số liệu thống kê tài chính (Bảng a - Hoạt động kinh doanh)
class FinancialMatrixRow {
  final FinancialMetricType metricType;
  final String metricName;
  final double q1;
  final double q2;
  final double q3;
  final double q4;
  final bool isProfit;

  const FinancialMatrixRow({
    this.metricType = FinancialMetricType.revenue,
    required this.metricName,
    required this.q1,
    required this.q2,
    required this.q3,
    required this.q4,
    this.isProfit = false,
  });

  double get total => q1 + q2 + q3 + q4;
}

/// Dòng số liệu thống kê doanh số nhân viên (Bảng b)
class StaffSalesMatrixRow {
  final String staffCode;
  final String staffName;
  final String roleTitle;
  final String? email;
  final double q1;
  final double q2;
  final double q3;
  final double q4;

  const StaffSalesMatrixRow({
    required this.staffCode,
    required this.staffName,
    required this.roleTitle,
    this.email,
    required this.q1,
    required this.q2,
    required this.q3,
    required this.q4,
  });

  double get total => q1 + q2 + q3 + q4;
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
  final double totalExpense; // Giá vốn hàng bán (COGS)
  final double totalImportCost; // Chi phí nhập kho thực tế từ PO (Dòng tiền)
  final double netProfit; // Lợi nhuận gộp = Doanh thu - COGS
  final double profitMargin; // % Biên lợi nhuận gộp
  final double? prevYearRevenue;
  final double? revenueGrowthRate; // % YoY
  final String peakQuarter; // 'Q1', 'Q2', 'Q3', 'Q4'
  final double peakQuarterRevenue;

  const FinancialSummaryKpi({
    required this.totalRevenue,
    required this.totalExpense,
    this.totalImportCost = 0.0,
    required this.netProfit,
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
  });

  double get total => q1 + q2 + q3 + q4;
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
    required this.sharePercentage,
  });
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

/// Dữ liệu tổng hợp đầy đủ từ Backend API (`GET /api/statistics/overview`)
class StatisticsOverviewData {
  final int year;
  final List<int> compareYears;
  final List<int> availableYears;
  final FinancialSummaryKpi financialKpi;
  final List<FinancialMatrixRow> financialRows;
  final List<StaffSalesMatrixRow> staffSales;
  final List<ProductQuarterlySalesMatrixRow> productQuarterlySales;
  final List<ProductSalesMatrixRow> productThreeYearSales;
  final List<CategorySalesMatrixRow> categorySales;

  const StatisticsOverviewData({
    required this.year,
    required this.compareYears,
    required this.availableYears,
    required this.financialKpi,
    required this.financialRows,
    required this.staffSales,
    required this.productQuarterlySales,
    required this.productThreeYearSales,
    required this.categorySales,
  });

  factory StatisticsOverviewData.empty({int? year}) {
    final y = year ?? DateTime.now().year;
    return StatisticsOverviewData(
      year: y,
      compareYears: [y - 2, y - 1, y],
      availableYears: [y, y - 1, y - 2],
      financialKpi: const FinancialSummaryKpi(
        totalRevenue: 0,
        totalExpense: 0,
        totalImportCost: 0,
        netProfit: 0,
        profitMargin: 0,
        peakQuarter: 'Q1',
        peakQuarterRevenue: 0,
      ),
      financialRows: const [],
      staffSales: const [],
      productQuarterlySales: const [],
      productThreeYearSales: const [],
      categorySales: const [],
    );
  }

  static FinancialMetricType _parseMetricType(String? raw) {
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

  factory StatisticsOverviewData.fromJson(Map<String, dynamic> json) {
    final currentYear = DateTime.now().year;
    final parsedYear = JsonParseHelper.parseInt(json['year'], currentYear);

    final compareYears = (json['compareYears'] is List)
        ? (json['compareYears'] as List)
            .map((e) => JsonParseHelper.parseInt(e))
            .where((y) => y > 0)
            .toList()
        : <int>[parsedYear - 2, parsedYear - 1, parsedYear];

    final availableYears = (json['availableYears'] is List)
        ? (json['availableYears'] as List)
            .map((e) => JsonParseHelper.parseInt(e))
            .where((y) => y > 0)
            .toList()
        : <int>[parsedYear, parsedYear - 1, parsedYear - 2];

    final kpiMap = json['financialKpi'] is Map<String, dynamic>
        ? json['financialKpi'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final kpi = FinancialSummaryKpi(
      totalRevenue: JsonParseHelper.parseDouble(kpiMap['totalRevenue']),
      totalExpense: JsonParseHelper.parseDouble(kpiMap['totalExpense']),
      totalImportCost: JsonParseHelper.parseDouble(kpiMap['totalImportCost']),
      netProfit: JsonParseHelper.parseDouble(kpiMap['netProfit']),
      profitMargin: JsonParseHelper.parseDouble(kpiMap['profitMargin']),
      prevYearRevenue: JsonParseHelper.parseNullableDouble(kpiMap['prevYearRevenue']),
      revenueGrowthRate: JsonParseHelper.parseNullableDouble(kpiMap['revenueGrowthRate']),
      peakQuarter: kpiMap['peakQuarter']?.toString() ?? 'Q1',
      peakQuarterRevenue: JsonParseHelper.parseDouble(kpiMap['peakQuarterRevenue']),
    );

    final financialRows = JsonParseHelper.parseJsonList(
      json['financialRows'],
      (m) => FinancialMatrixRow(
        metricType: _parseMetricType(m['metricType']?.toString()),
        metricName: m['metricName']?.toString() ?? '',
        q1: JsonParseHelper.parseDouble(m['q1']),
        q2: JsonParseHelper.parseDouble(m['q2']),
        q3: JsonParseHelper.parseDouble(m['q3']),
        q4: JsonParseHelper.parseDouble(m['q4']),
        isProfit: JsonParseHelper.parseBool(m['isProfit']),
      ),
    );

    final staffSales = JsonParseHelper.parseJsonList(
      json['staffSales'],
      (m) => StaffSalesMatrixRow(
        staffCode: m['staffCode']?.toString() ?? '',
        staffName: m['staffName']?.toString() ?? '',
        roleTitle: m['roleTitle']?.toString() ?? '',
        email: m['email']?.toString(),
        q1: JsonParseHelper.parseDouble(m['q1']),
        q2: JsonParseHelper.parseDouble(m['q2']),
        q3: JsonParseHelper.parseDouble(m['q3']),
        q4: JsonParseHelper.parseDouble(m['q4']),
      ),
    );

    final productQuarterlySales = JsonParseHelper.parseJsonList(
      json['productQuarterlySales'],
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
      ),
    );

    final productThreeYearSales = JsonParseHelper.parseJsonList(
      json['productThreeYearSales'],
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

    final categorySales = JsonParseHelper.parseJsonList(
      json['categorySales'],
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
        sharePercentage: JsonParseHelper.parseDouble(m['sharePercentage']),
      ),
    );

    return StatisticsOverviewData(
      year: parsedYear,
      compareYears: compareYears.length == 3 ? compareYears : [parsedYear - 2, parsedYear - 1, parsedYear],
      availableYears: availableYears.isNotEmpty ? availableYears : [parsedYear, parsedYear - 1, parsedYear - 2],
      financialKpi: kpi,
      financialRows: financialRows,
      staffSales: staffSales,
      productQuarterlySales: productQuarterlySales,
      productThreeYearSales: productThreeYearSales,
      categorySales: categorySales,
    );
  }
}
