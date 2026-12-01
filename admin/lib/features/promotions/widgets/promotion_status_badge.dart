import 'package:flutter/material.dart';
import '../../../core/models/promotion.dart';
import '../../../core/widgets/status_badge.dart';

/// Badge trạng thái chương trình khuyến mãi (Tạm dừng / Đang diễn ra / Sắp diễn ra / Đã hết hạn).
class PromotionStatusBadge extends StatelessWidget {
  final Promotion promotion;

  const PromotionStatusBadge({super.key, required this.promotion});

  @override
  Widget build(BuildContext context) {
    if (!promotion.isActive) {
      return const StatusBadge(label: 'Tạm dừng', isWarning: true);
    }
    switch (promotion.status.toUpperCase()) {
      case 'ACTIVE':
        return const StatusBadge(label: 'Đang diễn ra', isSuccess: true);
      case 'UPCOMING':
        return const StatusBadge(label: 'Sắp diễn ra', isInfo: true);
      case 'EXPIRED':
        return const StatusBadge(label: 'Đã hết hạn', isDanger: true);
      default:
        return StatusBadge(label: promotion.status);
    }
  }
}

/// Badge loại giảm giá (Phần trăm / Tiền cố định).
class PromotionDiscountTypeBadge extends StatelessWidget {
  final String discountType;

  const PromotionDiscountTypeBadge({super.key, required this.discountType});

  @override
  Widget build(BuildContext context) {
    if (discountType == 'PERCENTAGE') {
      return const StatusBadge(label: 'Phần trăm', isInfo: true);
    }
    return const StatusBadge(label: 'Tiền cố định', isWarning: true);
  }
}
