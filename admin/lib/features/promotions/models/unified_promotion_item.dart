import 'package:intl/intl.dart';
import '../../../core/models/promotion.dart';
import '../../../core/models/voucher.dart';

enum PromotionHubFilter { all, product, order, voucher }

enum PromotionHubKind { product, order, voucher }

/// Model thống nhất biểu diễn 1 dòng trên bảng Chương trình khuyến mãi
/// (gói chung cả Promotion giảm theo sản phẩm và Voucher giảm theo đơn hàng).
class UnifiedPromotionItem {
  final PromotionHubKind kind;
  final int id;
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
  final Voucher? voucher;

  const UnifiedPromotionItem({
    required this.kind,
    required this.id,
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
    this.voucher,
  });

  String get uniqueKey => '${kind.name}_$id';

  bool get isProduct => kind == PromotionHubKind.product;
  bool get isOrder => kind == PromotionHubKind.order;
  bool get isVoucher => kind == PromotionHubKind.voucher;
  bool get isPromotionRecord => isProduct || isOrder;

  /// Nhãn loại ngắn gọn hiển thị trong bảng
  String get kindLabel => isOrder ? 'Hóa đơn' : (isProduct ? 'Sản phẩm' : 'Voucher');

  /// Trạng thái hiển thị thực tế (kết hợp isActive và status thời gian)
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
      kind: p.isOrderScope ? PromotionHubKind.order : PromotionHubKind.product,
      id: p.promotionId,
      title: p.name,
      code: null,
      discountType: p.discountType,
      discountValue: p.discountValue,
      minOrderValue: p.isOrderScope ? p.minOrderValue : null,
      maxDiscountAmount: p.isOrderScope ? p.maxDiscountAmount : null,
      startDate: p.startDate,
      endDate: p.endDate,
      isActive: p.isActive,
      status: p.status,
      createdAt: p.createdAt,
      promotion: p,
    );
  }

  factory UnifiedPromotionItem.fromVoucher(Voucher v) {
    return UnifiedPromotionItem(
      kind: PromotionHubKind.voucher,
      id: v.voucherId,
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
    if (isPromotionRecord && promotion != null) {
      final p = promotion!;
      return UnifiedPromotionItem.fromPromotion(
        Promotion(
          promotionId: p.promotionId,
          name: p.name,
          description: p.description,
          scope: p.scope,
          minOrderValue: p.minOrderValue,
          maxDiscountAmount: p.maxDiscountAmount,
          discountType: p.discountType,
          discountValue: p.discountValue,
          startDate: p.startDate,
          endDate: p.endDate,
          isActive: nextIsActive,
          createdAt: p.createdAt,
          status: p.status,
          variantCount: p.variantCount,
          variants: p.variants,
          variantIds: p.variantIds,
        ),
      );
    }
    if (isVoucher && voucher != null) {
      final v = voucher!;
      return UnifiedPromotionItem.fromVoucher(
        Voucher(
          voucherId: v.voucherId,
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
      voucher: voucher,
    );
  }
}

