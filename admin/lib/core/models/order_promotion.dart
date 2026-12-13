import 'package:intl/intl.dart';
import '../utils/json_parse_helper.dart';

/// Khuyến mãi cấp hóa đơn (bảng `order_promotions`, thuộc 1 `PromotionCampaign`).
class OrderPromotion {
  final int orderPromotionId;
  final int campaignId;
  final String campaignCode;
  final String campaignName;
  final String promotionCode;
  final String name;
  final String description;
  final double minOrderValue;
  final double? maxDiscountAmount;
  final String discountType; // 'PERCENTAGE' or 'FIXED_AMOUNT'
  final double discountValue;
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;
  final DateTime createdAt;
  final String status; // 'UPCOMING', 'ACTIVE', 'EXPIRED'
  final int usedCount;

  OrderPromotion({
    required this.orderPromotionId,
    required this.campaignId,
    String? campaignCode,
    this.campaignName = '',
    String? promotionCode,
    required this.name,
    this.description = '',
    this.minOrderValue = 0.0,
    this.maxDiscountAmount,
    required this.discountType,
    required this.discountValue,
    DateTime? startDate,
    DateTime? endDate,
    this.isActive = true,
    DateTime? createdAt,
    this.status = 'ACTIVE',
    this.usedCount = 0,
  })  : campaignCode = (campaignCode != null && campaignCode.trim().isNotEmpty)
            ? campaignCode.trim()
            : 'CT${campaignId.toString().padLeft(4, '0')}',
        promotionCode = (promotionCode != null && promotionCode.trim().isNotEmpty)
            ? promotionCode.trim()
            : 'HD${orderPromotionId.toString().padLeft(4, '0')}',
        startDate = startDate ?? DateTime.now(),
        endDate = endDate ?? DateTime.now().add(const Duration(days: 7)),
        createdAt = createdAt ?? DateTime.now();

  bool get isPercentage => discountType == 'PERCENTAGE';
  bool get isFixedAmount => discountType == 'FIXED_AMOUNT';

  String formattedDiscountValue(NumberFormat currencyFormat) {
    if (isPercentage) {
      final valStr = discountValue == discountValue.roundToDouble()
          ? discountValue.toInt().toString()
          : discountValue.toString();
      return '$valStr%';
    }
    return currencyFormat.format(discountValue);
  }

  factory OrderPromotion.fromJson(Map<String, dynamic> json) {
    final id = JsonParseHelper.parseInt(
      json['orderPromotionId'] ?? json['promotionId'] ?? json['id'],
    );
    final campId = JsonParseHelper.parseInt(json['campaignId']);
    final rawCode = (json['promotionCode'] ?? json['code'] ?? '').toString().trim();
    final rawCampCode = (json['campaignCode'] ?? '').toString().trim();

    return OrderPromotion(
      orderPromotionId: id,
      campaignId: campId,
      campaignCode: rawCampCode.isNotEmpty ? rawCampCode : null,
      campaignName: (json['campaignName'] ?? '').toString(),
      promotionCode: rawCode.isNotEmpty ? rawCode : null,
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      minOrderValue: JsonParseHelper.parseDouble(json['minOrderValue']),
      maxDiscountAmount: JsonParseHelper.parseNullableDouble(json['maxDiscountAmount']),
      discountType: (json['discountType'] ?? 'PERCENTAGE').toString(),
      discountValue: JsonParseHelper.parseDouble(json['discountValue']),
      startDate: JsonParseHelper.parseDate(json['startDate']),
      endDate: JsonParseHelper.parseDate(
        json['endDate'],
        fallback: DateTime.now().add(const Duration(days: 7)),
      ),
      isActive: JsonParseHelper.parseBool(json['isActive'], fallback: true),
      createdAt: JsonParseHelper.parseDate(json['createdAt']),
      status: _parseStatus(json['status']),
      usedCount: JsonParseHelper.parseInt(json['usedCount']),
    );
  }

  static String _parseStatus(dynamic raw) {
    if (raw is int) {
      switch (raw) {
        case 0:
          return 'UPCOMING';
        case 2:
          return 'EXPIRED';
        default:
          return 'ACTIVE';
      }
    }
    final str = (raw ?? 'ACTIVE').toString().trim().toUpperCase();
    return str.isEmpty ? 'ACTIVE' : str;
  }

  OrderPromotion copyWith({
    int? orderPromotionId,
    int? campaignId,
    String? campaignCode,
    String? campaignName,
    String? promotionCode,
    String? name,
    String? description,
    double? minOrderValue,
    double? maxDiscountAmount,
    String? discountType,
    double? discountValue,
    DateTime? startDate,
    DateTime? endDate,
    bool? isActive,
    DateTime? createdAt,
    String? status,
    int? usedCount,
  }) {
    return OrderPromotion(
      orderPromotionId: orderPromotionId ?? this.orderPromotionId,
      campaignId: campaignId ?? this.campaignId,
      campaignCode: campaignCode ?? this.campaignCode,
      campaignName: campaignName ?? this.campaignName,
      promotionCode: promotionCode ?? this.promotionCode,
      name: name ?? this.name,
      description: description ?? this.description,
      minOrderValue: minOrderValue ?? this.minOrderValue,
      maxDiscountAmount: maxDiscountAmount ?? this.maxDiscountAmount,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      usedCount: usedCount ?? this.usedCount,
    );
  }

  Map<String, dynamic> toUpsertJson() {
    return {
      'campaignId': campaignId,
      'name': name.trim(),
      'description': description.trim().isEmpty ? null : description.trim(),
      'minOrderValue': minOrderValue,
      if (isPercentage && maxDiscountAmount != null)
        'maxDiscountAmount': maxDiscountAmount,
      'discountType': discountType,
      'discountValue': discountValue,
      'isActive': isActive,
    };
  }
}
