import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

/// Ảnh thu nhỏ sản phẩm/biến thể dùng trong danh sách mặt hàng phiếu nhập.
class PurchaseOrderItemThumbnail extends StatelessWidget {
  final String? imageUrl;
  final bool isDark;
  final Color borderColor;
  final double size;

  const PurchaseOrderItemThumbnail({
    super.key,
    required this.imageUrl,
    required this.isDark,
    required this.borderColor,
    this.size = 38,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl?.trim();
    final hasImage = trimmed != null && trimmed.isNotEmpty;
    final fallbackIcon = Icon(
      Icons.devices_other_rounded,
      size: size * 0.45,
      color: AppColors.primary,
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasImage
          ? Image.network(
              trimmed,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(child: fallbackIcon),
            )
          : Center(child: fallbackIcon),
    );
  }
}
