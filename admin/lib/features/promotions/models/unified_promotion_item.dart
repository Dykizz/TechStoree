import 'package:intl/intl.dart';
import '../../../core/models/order_promotion.dart';
import '../../../core/models/promotion.dart';
import '../../../core/models/voucher.dart';

enum PromotionHubFilter { all, product, order, voucher }

enum PromotionHubKind { product, order, voucher }

/// Model thống nhất cho 3 bảng con (Khuyến mãi sản phẩm, Khuyến mãi hóa đơn, Voucher)
/// hiển thị trong Subform chi tiết của một Đợt khuyến mãi cha.
class UnifiedPromotionItem {
  final PromotionHubKind kind;
  final int id;
  final int campaignId;
  final String campaignCode;
  final String campaignName;
  final String title;
  final String? code;
  final String discountType; // 'PERCENTAGE' | 'FIXED_AMOUNT'
  final double discountValue;
  final double? minOrderValue;
  final double? maxDiscountAmount;
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;
  final String status; // 'ACTIVE' | 'UPCOMING' | 'EXPIRED'
  final DateTime createdAt;
  final Promotion? promotion;
  final OrderPromotion? orderPromotion;
  final Voucher? voucher;

  const UnifiedPromotionItem({
    required this.kind,
    required this.id,
    this.campaignId = 0,
    this.campaignCode = '',
    this.campaignName = '',
    required this.title,
    this.code,
    required this.discountType,
    required this.discountValue,
    this.minOrderValue,
    this.maxDiscountAmount,
    required this.startDate,
    required this.endDate,
    required this.isActive,
    required this.status,
    required this.createdAt,
    this.promotion,
    this.orderPromotion,
    this.voucher,
  });

  String get uniqueKey => '${kind.name}_$id';

  bool get isProduct => kind == PromotionHubKind.product;
  bool get isOrder => kind == PromotionHubKind.order;
  bool get isVoucher => kind == PromotionHubKind.voucher;

  /// Nhãn loại ngắn gọn hiển thị trong bảng con
  String get kindLabel => isOrder ? 'Hóa đơn' : (isProduct ? 'Sản phẩm' : 'Voucher');

  /// Trạng thái hiển thị thực tế (kết hợp isActive và status thời gian từ đợt cha)
  String get effectiveStatus {
    if (!isActive) return 'INACTIVE';
    return status.toUpperCase();
  }

  String get statusLabel {
    switch (effectiveStatus) {
      case 'ACTIVE':
        return 'Đang diễn ra';
      case 'UPCOMING':
        return 'Sắp diễn ra';
      case 'EXPIRED':
        return 'Đã kết thúc';
      case 'INACTIVE':
      default:
        return 'Tạm dừng';
    }
  }

  String formattedDiscount(NumberFormat currencyFormat) {
    if (discountType.toUpperCase() == 'PERCENTAGE') {
      final pct = discountValue % 1 == 0
          ? discountValue.toInt().toString()
          : discountValue.toStringAsFixed(1);
      return '-$pct%';
    }
    return '-${currencyFormat.format(discountValue)}';
  }

  factory UnifiedPromotionItem.fromPromotion(Promotion p) {
    return UnifiedPromotionItem(
      kind: PromotionHubKind.product,
      id: p.promotionId,
      campaignId: p.campaignId,
      campaignCode: p.campaignCode,
      campaignName: p.campaignName,
      title: p.name,
      code: p.displayCode,
      discountType: p.discountType,
      discountValue: p.discountValue,
      startDate: p.startDate,
      endDate: p.endDate,
      isActive: p.isActive,
      status: p.status,
      createdAt: p.createdAt,
      promotion: p,
    );
  }

  factory UnifiedPromotionItem.fromOrderPromotion(OrderPromotion op) {
    return UnifiedPromotionItem(
      kind: PromotionHubKind.order,
      id: op.orderPromotionId,
      campaignId: op.campaignId,
      campaignCode: op.campaignCode,
      campaignName: op.campaignName,
      title: op.name,
      code: op.promotionCode,
      discountType: op.discountType,
      discountValue: op.discountValue,
      minOrderValue: op.minOrderValue,
      maxDiscountAmount: op.maxDiscountAmount,
      startDate: op.startDate,
      endDate: op.endDate,
      isActive: op.isActive,
      status: op.status,
      createdAt: op.createdAt,
      orderPromotion: op,
    );
  }

  factory UnifiedPromotionItem.fromVoucher(Voucher v) {
    return UnifiedPromotionItem(
      kind: PromotionHubKind.voucher,
      id: v.voucherId,
      campaignId: v.campaignId,
      campaignCode: v.campaignCode,
      campaignName: v.campaignName,
      title: v.title.isNotEmpty ? v.title : v.code,
      code: v.code,
      discountType: v.discountType,
      discountValue: v.discountValue,
      minOrderValue: v.minOrderValue,
      maxDiscountAmount: v.maxDiscountAmount,
      startDate: v.startDate,
      endDate: v.endDate,
      isActive: v.isActive,
      status: v.status,
      createdAt: v.createdAt,
      voucher: v,
    );
  }

  /// Tạo bản sao cập nhật trạng thái [isActive] tại chỗ mà không làm mất vị trí dòng trên bảng.
  UnifiedPromotionItem copyWithIsActive(bool nextIsActive) {
    if (isProduct && promotion != null) {
      return UnifiedPromotionItem.fromPromotion(
        promotion!.copyWith(isActive: nextIsActive),
      );
    }
    if (isOrder && orderPromotion != null) {
      return UnifiedPromotionItem.fromOrderPromotion(
        orderPromotion!.copyWith(isActive: nextIsActive),
      );
    }
    if (isVoucher && voucher != null) {
      final v = voucher!;
      return UnifiedPromotionItem.fromVoucher(
        Voucher(
          voucherId: v.voucherId,
          campaignId: v.campaignId,
          campaignCode: v.campaignCode,
          campaignName: v.campaignName,
          code: v.code,
          title: v.title,
          description: v.description,
          discountType: v.discountType,
          discountValue: v.discountValue,
          minOrderValue: v.minOrderValue,
          maxDiscountAmount: v.maxDiscountAmount,
          usageLimit: v.usageLimit,
          usedCount: v.usedCount,
          limitPerUser: v.limitPerUser,
          startDate: v.startDate,
          endDate: v.endDate,
          isActive: nextIsActive,
          isPublic: v.isPublic,
          createdAt: v.createdAt,
          status: v.status,
          totalClaimedCount: v.totalClaimedCount,
        ),
      );
    }
    return UnifiedPromotionItem(
      kind: kind,
      id: id,
      campaignId: campaignId,
      campaignCode: campaignCode,
      campaignName: campaignName,
      title: title,
      code: code,
      discountType: discountType,
      discountValue: discountValue,
      minOrderValue: minOrderValue,
      maxDiscountAmount: maxDiscountAmount,
      startDate: startDate,
      endDate: endDate,
      isActive: nextIsActive,
      status: status,
      createdAt: createdAt,
      promotion: promotion,
      orderPromotion: orderPromotion,
      voucher: voucher,
    );
  }
}
