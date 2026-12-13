import 'package:intl/intl.dart';
import '../utils/json_parse_helper.dart';

class Voucher {
  final int voucherId;
  final int campaignId;
  final String campaignCode;
  final String campaignName;
  final String code;
  final String title;
  final String? description;
  final String discountType; // 'PERCENTAGE' or 'FIXED_AMOUNT'
  final double discountValue;
  final double minOrderValue;
  final double? maxDiscountAmount;
  final int? usageLimit;
  final int usedCount;
  final int limitPerUser;
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;
  final bool isPublic;
  final DateTime createdAt;
  final String status; // 'UPCOMING', 'ACTIVE', 'EXPIRED'
  final int totalClaimedCount;

  Voucher({
    required this.voucherId,
    this.campaignId = 0,
    String? campaignCode,
    this.campaignName = '',
    required this.code,
    required this.title,
    this.description,
    required this.discountType,
    required this.discountValue,
    this.minOrderValue = 0,
    this.maxDiscountAmount,
    this.usageLimit,
    this.usedCount = 0,
    this.limitPerUser = 1,
    DateTime? startDate,
    DateTime? endDate,
    this.isActive = true,
    this.isPublic = true,
    DateTime? createdAt,
    this.status = 'ACTIVE',
    this.totalClaimedCount = 0,
  })  : campaignCode = (campaignCode != null && campaignCode.trim().isNotEmpty)
            ? campaignCode.trim()
            : 'CT${campaignId.toString().padLeft(4, '0')}',
        startDate = startDate ?? DateTime.now(),
        endDate = endDate ?? DateTime.now().add(const Duration(days: 7)),
        createdAt = createdAt ?? DateTime.now();

  bool get isPercentage => discountType == 'PERCENTAGE';
  bool get isFixedAmount => discountType == 'FIXED_AMOUNT';

  String formattedDiscountValue(NumberFormat currencyFormat) {
    if (isPercentage) {
      return '${discountValue.toInt()}%';
    }
    return currencyFormat.format(discountValue);
  }

  factory Voucher.fromJson(Map<String, dynamic> json) {
    final campId = JsonParseHelper.parseInt(json['campaignId']);
    final rawCampCode = (json['campaignCode'] ?? '').toString().trim();

    return Voucher(
      voucherId: JsonParseHelper.parseInt(json['voucherId'] ?? json['id']),
      campaignId: campId,
      campaignCode: rawCampCode.isNotEmpty ? rawCampCode : null,
      campaignName: (json['campaignName'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: json['description']?.toString(),
      discountType: (json['discountType'] ?? 'PERCENTAGE').toString(),
      discountValue: JsonParseHelper.parseDouble(json['discountValue']),
      minOrderValue: JsonParseHelper.parseDouble(json['minOrderValue']),
      maxDiscountAmount: JsonParseHelper.parseNullableDouble(json['maxDiscountAmount']),
      usageLimit: JsonParseHelper.parseNullableInt(json['usageLimit']),
      usedCount: JsonParseHelper.parseInt(json['usedCount']),
      limitPerUser: JsonParseHelper.parseInt(json['limitPerUser'], 1),
      startDate: JsonParseHelper.parseDate(json['startDate']),
      endDate: JsonParseHelper.parseDate(
        json['endDate'],
        fallback: DateTime.now().add(const Duration(days: 7)),
      ),
      isActive: JsonParseHelper.parseBool(json['isActive'], fallback: true),
      isPublic: JsonParseHelper.parseBool(json['isPublic'], fallback: true),
      createdAt: JsonParseHelper.parseDate(json['createdAt']),
      status: _parseStatus(json['status']),
      totalClaimedCount: JsonParseHelper.parseInt(json['totalClaimedCount']),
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

  Map<String, dynamic> toUpsertJson() {
    return {
      'campaignId': campaignId,
      'code': code.toUpperCase().trim(),
      'title': title.trim(),
      'description': description?.trim().isEmpty == true ? null : description?.trim(),
      'discountType': discountType,
      'discountValue': discountValue,
      'minOrderValue': minOrderValue,
      'maxDiscountAmount': isPercentage ? maxDiscountAmount : null,
      'usageLimit': usageLimit,
      'limitPerUser': limitPerUser,
      'isActive': isActive,
      'isPublic': isPublic,
    };
  }
}
