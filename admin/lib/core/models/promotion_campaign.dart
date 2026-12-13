import '../utils/json_parse_helper.dart';
import 'order_promotion.dart';
import 'promotion.dart';
import 'voucher.dart';

/// Đợt khuyến mãi cấp cha (Main) gom nhóm khuyến mãi sản phẩm, hóa đơn và voucher.
class PromotionCampaign {
  final int campaignId;
  final String campaignCode;
  final String name;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;
  final DateTime createdAt;
  final String status; // 'UPCOMING', 'ACTIVE', 'EXPIRED'
  final int productPromotionCount;
  final int orderPromotionCount;
  final int voucherCount;

  final List<Promotion> productPromotions;
  final List<OrderPromotion> orderPromotions;
  final List<Voucher> vouchers;

  PromotionCampaign({
    required this.campaignId,
    String? campaignCode,
    required this.name,
    this.description = '',
    required this.startDate,
    required this.endDate,
    this.isActive = true,
    required this.createdAt,
    this.status = 'ACTIVE',
    this.productPromotionCount = 0,
    this.orderPromotionCount = 0,
    this.voucherCount = 0,
    List<Promotion>? productPromotions,
    List<OrderPromotion>? orderPromotions,
    List<Voucher>? vouchers,
  })  : campaignCode = (campaignCode != null && campaignCode.trim().isNotEmpty)
            ? campaignCode.trim()
            : 'CT${campaignId.toString().padLeft(4, '0')}',
        productPromotions = productPromotions ?? const [],
        orderPromotions = orderPromotions ?? const [],
        vouchers = vouchers ?? const [];

  int get totalChildCount =>
      productPromotionCount + orderPromotionCount + voucherCount;

  factory PromotionCampaign.fromJson(Map<String, dynamic> json) {
    final parsedProducts = JsonParseHelper.parseJsonList(
      json['productPromotions'],
      Promotion.fromJson,
    );
    final parsedOrders = JsonParseHelper.parseJsonList(
      json['orderPromotions'],
      OrderPromotion.fromJson,
    );
    final parsedVouchers = JsonParseHelper.parseJsonList(
      json['vouchers'],
      Voucher.fromJson,
    );

    final id = JsonParseHelper.parseInt(json['campaignId'] ?? json['id']);
    final rawCode = (json['campaignCode'] ?? '').toString().trim();

    return PromotionCampaign(
      campaignId: id,
      campaignCode: rawCode.isNotEmpty ? rawCode : null,
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      startDate: JsonParseHelper.parseDate(json['startDate']),
      endDate: JsonParseHelper.parseDate(
        json['endDate'],
        fallback: DateTime.now().add(const Duration(days: 30)),
      ),
      isActive: JsonParseHelper.parseBool(json['isActive'], fallback: true),
      createdAt: JsonParseHelper.parseDate(json['createdAt']),
      status: _parseStatus(json['status']),
      productPromotionCount: JsonParseHelper.parseInt(
        json['productPromotionCount'],
        parsedProducts.length,
      ),
      orderPromotionCount: JsonParseHelper.parseInt(
        json['orderPromotionCount'],
        parsedOrders.length,
      ),
      voucherCount: JsonParseHelper.parseInt(
        json['voucherCount'],
        parsedVouchers.length,
      ),
      productPromotions: parsedProducts,
      orderPromotions: parsedOrders,
      vouchers: parsedVouchers,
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

  PromotionCampaign copyWith({
    int? campaignId,
    String? campaignCode,
    String? name,
    String? description,
    DateTime? startDate,
    DateTime? endDate,
    bool? isActive,
    DateTime? createdAt,
    String? status,
    int? productPromotionCount,
    int? orderPromotionCount,
    int? voucherCount,
    List<Promotion>? productPromotions,
    List<OrderPromotion>? orderPromotions,
    List<Voucher>? vouchers,
  }) {
    return PromotionCampaign(
      campaignId: campaignId ?? this.campaignId,
      campaignCode: campaignCode ?? this.campaignCode,
      name: name ?? this.name,
      description: description ?? this.description,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      productPromotionCount: productPromotionCount ?? this.productPromotionCount,
      orderPromotionCount: orderPromotionCount ?? this.orderPromotionCount,
      voucherCount: voucherCount ?? this.voucherCount,
      productPromotions: productPromotions ?? this.productPromotions,
      orderPromotions: orderPromotions ?? this.orderPromotions,
      vouchers: vouchers ?? this.vouchers,
    );
  }

  Map<String, dynamic> toUpsertJson() {
    return {
      'name': name.trim(),
      'description': description.trim().isEmpty ? null : description.trim(),
      'startDate': startDate.toUtc().toIso8601String(),
      'endDate': endDate.toUtc().toIso8601String(),
      'isActive': isActive,
    };
  }
}
