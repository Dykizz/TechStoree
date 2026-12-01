import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';

class PromotionBadge extends StatelessWidget {
  static final _discountNumberFormat = NumberFormat('#,###', 'vi_VN');

  final ProductPromotionSummary? productPromotion;
  final VariantPromotionSummary? variantPromotion;
  final bool isVariant;
  final bool compact;

  const PromotionBadge({
    super.key,
    this.productPromotion,
    this.variantPromotion,
    this.isVariant = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasPromo = isVariant
        ? (variantPromotion != null && variantPromotion!.hasPromotion)
        : (productPromotion != null && productPromotion!.hasPromotion);

    if (!hasPromo) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          compact ? 'Không KM' : 'Không có KM',
          style: const TextStyle(color: Colors.grey, fontSize: 10.5, fontWeight: FontWeight.w500),
        ),
      );
    }

    final String name = isVariant
        ? (variantPromotion?.promotionName ?? 'Khuyến mãi')
        : (productPromotion?.promotionName ?? 'Khuyến mãi');

    final String? type = isVariant ? variantPromotion?.discountType : productPromotion?.discountType;
    final double? val = isVariant ? variantPromotion?.discountValue : productPromotion?.discountValue;

    String discountLabel = '';
    if (val != null && val > 0) {
      discountLabel = (type == 'PERCENTAGE')
          ? '-${val.toInt()}%'
          : '-${_discountNumberFormat.format(val.toInt())}₫';
    }

    final String fullLabel;
    if (discountLabel.isEmpty || _nameContainsDiscount(name, val)) {
      fullLabel = name;
    } else {
      fullLabel = '$name ($discountLabel)';
    }

    final String displayLabel = compact && discountLabel.isNotEmpty
        ? discountLabel
        : fullLabel;

    final badge = Container(
      constraints: compact ? const BoxConstraints(maxWidth: 130) : null,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_offer_rounded, size: 12, color: Color(0xFFDC2626)),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              displayLabel,
              style: const TextStyle(
                color: Color(0xFFDC2626),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    if (compact) {
      return Tooltip(
        message: fullLabel,
        child: badge,
      );
    }
    return badge;
  }

  static bool _nameContainsDiscount(String name, double? val) {
    if (val == null || val <= 0) return false;
    final intVal = val.toInt().toString();
    final formattedVal = _discountNumberFormat.format(val.toInt());
    return name.contains(intVal) || name.contains(formattedVal);
  }
}
