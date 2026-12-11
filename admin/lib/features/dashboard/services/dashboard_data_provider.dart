import '../../../core/models/order.dart';
import '../../../core/models/purchase_order.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/api_service.dart';
import '../models/dashboard_data.dart';

class DashboardDataResult {
  final DashboardTimePeriod period;
  final DashboardMetricKpi revenue;
  final DashboardMetricKpi grossProfit;
  final double grossMargin;
  final double cogs;
  final DashboardMetricKpi ordersCount;
  final DashboardMetricKpi importCost;
  final DashboardMetricKpi aov;
  final DashboardMetricKpi newCustomers;
  final DashboardMetricKpi lowStockVariants;

  final List<RevenueTrendPoint> trendPoints;
  final List<StatusDistributionItem> orderStatusList;
  final List<StatusDistributionItem> paymentStatusList;
  final List<TopProductItem> topProducts;
  final List<CategoryMetricItem> categoryMetrics;
  final List<VariantInventoryAlert> variantAlerts;
  final SurveyOverviewMetric surveyMetric;
  final PromotionVoucherOverviewMetric promoVoucherMetric;
  final CustomerReviewOverviewMetric? reviewMetric;
  final List<Order> recentOrders;
  final List<PurchaseOrder> recentPurchaseOrders;

  final bool isDatasetPaginated;
  final String? paginationWarningMessage;

  DashboardDataResult({
    required this.period,
    required this.revenue,
    DashboardMetricKpi? grossProfit,
    this.grossMargin = 0.0,
    this.cogs = 0.0,
    required this.ordersCount,
    required this.importCost,
    required this.aov,
    required this.newCustomers,
    required this.lowStockVariants,
    required this.trendPoints,
    required this.orderStatusList,
    required this.paymentStatusList,
    required this.topProducts,
    required this.categoryMetrics,
    required this.variantAlerts,
    required this.surveyMetric,
    required this.promoVoucherMetric,
    this.reviewMetric,
    required this.recentOrders,
    required this.recentPurchaseOrders,
    this.isDatasetPaginated = false,
    this.paginationWarningMessage,
  }) : grossProfit = grossProfit ?? DashboardMetricKpi.calculate(0, 0);
}

class DashboardDataProvider {
  final ApiService apiService;

  DashboardDataProvider({required this.apiService});

  /// Lấy toàn bộ số liệu tổng quan Dashboard từ 1 endpoint duy nhất của Backend.
  Future<DashboardDataResult> fetchDashboardData({
    required DashboardTimePeriod period,
    required String? token,
    required AuthProvider authProvider,
  }) {
    return apiService.getDashboardOverview(period: period, token: token);
  }
}
