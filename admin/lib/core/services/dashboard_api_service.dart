import 'dart:convert';
import 'package:flutter/material.dart';
import '../../features/dashboard/models/dashboard_data.dart';
import '../../features/dashboard/services/dashboard_data_provider.dart';
import '../constants/app_colors.dart';
import '../models/order.dart';
import '../models/purchase_order.dart';
import '../models/survey.dart';
import '../models/voucher.dart';
import '../utils/json_parse_helper.dart';
import 'base_api_service.dart';

/// Service gọi API tổng quan Dashboard trực tiếp từ Backend PostgreSQL.
mixin DashboardApiService on BaseApiService {
  Future<DashboardDataResult> getDashboardOverview({
    required DashboardTimePeriod period,
    String? token,
  }) async {
    final uri = Uri.parse('$baseUrl/dashboard/overview').replace(
      queryParameters: {
        'startDate': period.startDate.toIso8601String(),
        'endDate': period.endDate.toIso8601String(),
        'prevStartDate': period.prevStartDate.toIso8601String(),
        'prevEndDate': period.prevEndDate.toIso8601String(),
      },
    );

    final response = await httpGet(uri, token: token);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Không thể tải dữ liệu Dashboard (HTTP ${response.statusCode}).');
    }

    final decoded = json.decode(utf8.decode(response.bodyBytes));
    final data = decoded is Map<String, dynamic> ? decoded['data'] : null;
    if (data is! Map<String, dynamic>) {
      throw Exception('Dữ liệu Dashboard trả về từ máy chủ không hợp lệ.');
    }

    return _parseDashboardOverview(data, period);
  }

  DashboardDataResult _parseDashboardOverview(
    Map<String, dynamic> json,
    DashboardTimePeriod period,
  ) {
    final surveyMap = json['surveyMetric'] is Map<String, dynamic>
        ? json['surveyMetric'] as Map<String, dynamic>
        : <String, dynamic>{};
    final promoMap = json['promoVoucherMetric'] is Map<String, dynamic>
        ? json['promoVoucherMetric'] as Map<String, dynamic>
        : <String, dynamic>{};

    return DashboardDataResult(
      period: period,
      revenue: _parseKpi(json['revenue']),
      grossProfit: _parseKpi(json['grossProfit']),
      grossMargin: JsonParseHelper.parseDouble(json['grossMargin']),
      cogs: JsonParseHelper.parseDouble(json['cogs']),
      ordersCount: _parseKpi(json['ordersCount']),
      importCost: _parseKpi(json['importCost']),
      aov: _parseKpi(json['aov']),
      newCustomers: _parseKpi(json['newCustomers']),
      lowStockVariants: _parseKpi(json['lowStockVariants']),
      trendPoints: _parseList(json['trendPoints'], (m) {
        return RevenueTrendPoint(
          dateKey: DateTime.tryParse(m['dateKey']?.toString() ?? '') ?? DateTime.now(),
          displayLabel: m['displayLabel']?.toString() ?? '',
          fullDateLabel: m['fullDateLabel']?.toString() ?? '',
          revenue: JsonParseHelper.parseDouble(m['revenue']),
          importCost: JsonParseHelper.parseDouble(m['importCost']),
          orderCount: JsonParseHelper.parseInt(m['orderCount']),
        );
      }),
      orderStatusList: _parseList(json['orderStatusList'], (m) {
        final code = m['statusCode']?.toString() ?? '';
        return StatusDistributionItem(
          statusCode: code,
          displayName: m['displayName']?.toString() ?? code,
          count: JsonParseHelper.parseInt(m['count']),
          percentage: JsonParseHelper.parseDouble(m['percentage']),
          color: _orderStatusColor(code),
        );
      }),
      paymentStatusList: _parseList(json['paymentStatusList'], (m) {
        final code = m['statusCode']?.toString() ?? '';
        return StatusDistributionItem(
          statusCode: code,
          displayName: m['displayName']?.toString() ?? code,
          count: JsonParseHelper.parseInt(m['count']),
          percentage: JsonParseHelper.parseDouble(m['percentage']),
          color: _paymentStatusColor(code),
        );
      }),
      topProducts: _parseList(json['topProducts'], (m) {
        return TopProductItem(
          variantId: JsonParseHelper.parseInt(m['variantId']),
          productId: JsonParseHelper.parseInt(m['productId']),
          productName: m['productName']?.toString() ?? '',
          variantName: m['variantName']?.toString() ?? '',
          imageUrl: m['imageUrl']?.toString(),
          quantitySold: JsonParseHelper.parseInt(m['quantitySold']),
          revenue: JsonParseHelper.parseDouble(m['revenue']),
        );
      }),
      categoryMetrics: _parseList(json['categoryMetrics'], (m) {
        return CategoryMetricItem(
          categoryId: JsonParseHelper.parseInt(m['categoryId']),
          categoryName: m['categoryName']?.toString() ?? '',
          revenue: JsonParseHelper.parseDouble(m['revenue']),
          quantitySold: JsonParseHelper.parseInt(m['quantitySold']),
          productCount: JsonParseHelper.parseInt(m['productCount']),
          percentage: JsonParseHelper.parseDouble(m['percentage']),
        );
      }),
      variantAlerts: _parseList(json['variantAlerts'], (m) {
        return VariantInventoryAlert(
          productId: JsonParseHelper.parseInt(m['productId']),
          variantId: JsonParseHelper.parseInt(m['variantId']),
          productName: m['productName']?.toString() ?? '',
          variantName: m['variantName']?.toString() ?? '',
          imageUrl: m['imageUrl']?.toString(),
          stockQuantity: JsonParseHelper.parseInt(m['stockQuantity']),
          statusLabel: m['statusLabel']?.toString() ?? '',
          isOutOfStock: m['isOutOfStock'] == true,
        );
      }),
      surveyMetric: SurveyOverviewMetric(
        activeSurveysCount: JsonParseHelper.parseInt(surveyMap['activeSurveysCount']),
        totalAssigned: JsonParseHelper.parseInt(surveyMap['totalAssigned']),
        totalCompleted: JsonParseHelper.parseInt(surveyMap['totalCompleted']),
        averageResponseRate: JsonParseHelper.parseDouble(surveyMap['averageResponseRate']),
        activeSurveys: _parseList(surveyMap['activeSurveys'], SurveyAdminList.fromJson),
      ),
      promoVoucherMetric: PromotionVoucherOverviewMetric(
        activePromotionsCount: JsonParseHelper.parseInt(promoMap['activePromotionsCount']),
        activeVouchersCount: JsonParseHelper.parseInt(promoMap['activeVouchersCount']),
        totalVouchersUsed: JsonParseHelper.parseInt(promoMap['totalVouchersUsed']),
        totalVouchersLimit: JsonParseHelper.parseInt(promoMap['totalVouchersLimit']),
        voucherUsageRate: JsonParseHelper.parseDouble(promoMap['voucherUsageRate']),
        topVouchers: _parseList(promoMap['topVouchers'], Voucher.fromJson),
      ),
      reviewMetric: json['reviewMetric'] is Map<String, dynamic>
          ? CustomerReviewOverviewMetric.fromJson(json['reviewMetric'] as Map<String, dynamic>)
          : CustomerReviewOverviewMetric.empty(),
      recentOrders: _parseList(json['recentOrders'], Order.fromJson),
      recentPurchaseOrders: _parseList(json['recentPurchaseOrders'], PurchaseOrder.fromJson),
    );
  }

  DashboardMetricKpi _parseKpi(dynamic raw) {
    if (raw is! Map<String, dynamic>) {
      return DashboardMetricKpi.calculate(0, 0);
    }
    return DashboardMetricKpi(
      current: JsonParseHelper.parseDouble(raw['current']),
      previous: JsonParseHelper.parseDouble(raw['previous']),
      percentageChange: JsonParseHelper.parseNullableDouble(raw['percentageChange']),
      isPositiveTrend: raw['isPositiveTrend'] != false,
    );
  }

  List<T> _parseList<T>(dynamic raw, T Function(Map<String, dynamic>) mapper) {
    if (raw is! List) return [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(mapper)
        .toList();
  }

  Color _orderStatusColor(String code) => switch (code.toUpperCase()) {
        'PENDING' => AppColors.warning,
        'CONFIRMED' => AppColors.info,
        'SHIPPING' => AppColors.primary,
        'DELIVERED' => AppColors.success,
        'CANCELLED' => AppColors.danger,
        _ => AppColors.info,
      };

  Color _paymentStatusColor(String code) => switch (code.toUpperCase()) {
        'PAID' => AppColors.success,
        'PENDING' => AppColors.warning,
        'FAILED' => AppColors.danger,
        'REFUNDED' => Colors.purple,
        _ => AppColors.info,
      };
}
