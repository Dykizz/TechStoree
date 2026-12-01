import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/models/product.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/product_price_range.dart';

/// Thẻ hiển thị sản phẩm dạng lưới trên màn hình quản lý sản phẩm.
class AdminProductCard extends StatefulWidget {
  final Product product;
  final ApiService apiService;
  final String? token;
  final Color surfaceColor;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;
  final bool isDark;
  final VoidCallback onLoadProducts;
  final Function(Product) onShowDetail;
  final Function(Product) onEdit;
  final Function(Product) onManageVariants;
  final Function(Product) onDelete;

  const AdminProductCard({
    super.key,
    required this.product,
    required this.apiService,
    required this.token,
    required this.surfaceColor,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.isDark,
    required this.onLoadProducts,
    required this.onShowDetail,
    required this.onEdit,
    required this.onManageVariants,
    required this.onDelete,
  });

  @override
  State<AdminProductCard> createState() => _AdminProductCardState();
}

class _AdminProductCardState extends State<AdminProductCard> {
  bool _isHovered = false;
  bool _isToggling = false;

  Future<void> _handleToggleStatus(BuildContext context, Product p) async {
    if (_isToggling) return;
    setState(() => _isToggling = true);
    try {
      final res = await widget.apiService.toggleProductStatus(
        p.id,
        token: widget.token,
      );
      if (!context.mounted) return;
      if (res.success) {
        widget.onLoadProducts();
        AppToast.success(
          context,
          res.message.isNotEmpty ? res.message : 'Thao tác thành công!',
        );
      } else {
        AppToast.error(
          context,
          res.message.isNotEmpty ? res.message : 'Thao tác thất bại!',
        );
      }
    } catch (e) {
      if (context.mounted) AppToast.error(context, 'Lỗi cập nhật trạng thái: $e');
    } finally {
      if (mounted) setState(() => _isToggling = false);
    }
  }

  Color _resolveStockColor(Product p) {
    if (p.isOutOfStock) return const Color(0xFFDC2626);
    if (p.isCriticalStock) return const Color(0xFFEA580C);
    if (p.isLowStock) {
      return widget.isDark ? const Color(0xFFFACC15) : const Color(0xFFB45309);
    }
    return const Color(0xFF16A34A);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final stockColor = _resolveStockColor(p);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _isHovered ? -3 : 0, 0),
        decoration: BoxDecoration(
          color: widget.surfaceColor,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(
            color: _isHovered
                ? AppColors.primary.withValues(alpha: 0.5)
                : widget.borderColor,
            width: _isHovered ? 1.4 : 1.0,
          ),
          boxShadow: _isHovered
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: widget.isDark ? 0.3 : 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: widget.isDark ? 0.2 : 0.03),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImageHeader(p, stockColor),
            _buildInfoBody(p, stockColor),
            _buildActionsBar(context, p, authProvider),
          ],
        ),
      ),
    );
  }

  Widget _buildImageHeader(Product p, Color stockColor) {
    return GestureDetector(
      onTap: () => widget.onShowDetail(p),
      behavior: HitTestBehavior.opaque,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppTokens.radiusMd - 1),
            ),
            child: Container(
              color:
                  widget.isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
              child: AspectRatio(
                aspectRatio: 1.50,
                child: AnimatedScale(
                  scale: _isHovered ? 1.05 : 1.0,
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  child: ColorFiltered(
                    colorFilter: !p.isActive
                        ? const ColorFilter.mode(
                            Colors.grey,
                            BlendMode.saturation,
                          )
                        : const ColorFilter.mode(
                            Colors.transparent,
                            BlendMode.multiply,
                          ),
                    child: Image.network(
                      p.imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Container(
                        color: AppColors.primary.withValues(alpha: 0.04),
                        child: Center(
                          child: Icon(
                            Icons.devices_other_rounded,
                            size: 38,
                            color: widget.textSecondary.withValues(alpha: 0.35),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (p.hasPromotion && p.promotion != null && p.promotion!.hasPromotion)
            Positioned(
              top: 6,
              right: 6,
              child: Tooltip(
                message: p.promotion!.promotionName,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626),
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFDC2626).withValues(alpha: 0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        size: 10.5,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        p.promotion!.discountType == 'PERCENTAGE' &&
                                p.promotion!.discountValue != null
                            ? '-${p.promotion!.discountValue!.toInt()}%'
                            : 'KM',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (!p.isActive)
            Positioned(
              top: 6,
              left: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF475569).withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.pause_circle_outline,
                      size: 9.5,
                      color: Colors.white,
                    ),
                    SizedBox(width: 2.5),
                    Text(
                      'Ngừng bán',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            bottom: 5,
            right: 5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: (widget.isDark ? const Color(0xFF0F172A) : Colors.white)
                    .withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: stockColor.withValues(alpha: 0.35),
                  width: 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: stockColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 3.5),
                  Text(
                    'Kho: ${p.totalStock}',
                    style: TextStyle(
                      color: stockColor,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBody(Product p, Color stockColor) {
    return Expanded(
      child: InkWell(
        onTap: () => widget.onEdit(p),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p.category.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Tooltip(
                message: p.name,
                waitDuration: const Duration(milliseconds: 300),
                child: Text(
                  p.name,
                  style: TextStyle(
                    color: widget.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                    height: 1.25,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 4),
              ProductPriceRange(product: p, compact: true),
              const SizedBox(height: 4),
              _buildVariantStockPill(p),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'SKU: ${p.sku}',
                        style: TextStyle(
                          color: widget.textSecondary,
                          fontSize: 10.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      p.stockStatusLabel,
                      style: TextStyle(
                        color: stockColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVariantStockPill(Product p) {
    if (p.variants.isEmpty) return const SizedBox.shrink();

    final outVariants = p.variants.where((v) => v.stockQuantity == 0).toList();
    if (outVariants.isNotEmpty) {
      return Tooltip(
        message:
            'Biến thể hết hàng:\n${outVariants.map((v) => '• ${v.variantName} (0)').join('\n')}',
        child: InkWell(
          onTap: () => widget.onManageVariants(p),
          borderRadius: BorderRadius.circular(4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: widget.isDark
                  ? const Color(0xFF450A0A)
                  : const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: const Color(0xFFDC2626).withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 10,
                  color: Color(0xFFDC2626),
                ),
                const SizedBox(width: 3),
                Text(
                  '${outVariants.length} biến thể hết',
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFDC2626),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final lowVariants = p.variants
        .where((v) => v.stockQuantity > 0 && v.stockQuantity <= 10)
        .toList();
    if (lowVariants.isNotEmpty) {
      return Tooltip(
        message:
            'Biến thể sắp hết:\n${lowVariants.map((v) => '• ${v.variantName} (${v.stockQuantity})').join('\n')}',
        child: InkWell(
          onTap: () => widget.onManageVariants(p),
          borderRadius: BorderRadius.circular(4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: widget.isDark
                  ? const Color(0xFF431407)
                  : const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: const Color(0xFFEA580C).withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.report_problem_outlined,
                  size: 10,
                  color: Color(0xFFEA580C),
                ),
                const SizedBox(width: 3),
                Text(
                  '${lowVariants.length} biến thể sắp hết',
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFEA580C),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return InkWell(
      onTap: () => widget.onManageVariants(p),
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.layers_outlined,
              size: 10,
              color: AppColors.primary,
            ),
            const SizedBox(width: 3),
            Text(
              '${p.variants.length} biến thể',
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionsBar(
    BuildContext context,
    Product p,
    AuthProvider authProvider,
  ) {
    final canUpdate = authProvider.can('Products.Update');
    final canDelete = authProvider.can('Products.Delete');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color:
            widget.isDark ? AppColors.darkBackground : AppColors.lightBackground,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppTokens.radiusMd - 1),
        ),
        border: Border(top: BorderSide(color: widget.borderColor)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => widget.onEdit(p),
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    canUpdate ? Icons.edit_outlined : Icons.visibility_outlined,
                    size: 13,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    canUpdate ? 'Chỉnh sửa' : 'Chi tiết',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          if (canUpdate)
            Tooltip(
              message: p.isActive
                  ? 'Đang kinh doanh (Gạt để tắt)'
                  : 'Đã ngừng kinh doanh (Gạt để bật)',
              child: Transform.scale(
                scale: 0.68,
                child: Switch(
                  value: p.isActive,
                  onChanged: _isToggling
                      ? null
                      : (_) => _handleToggleStatus(context, p),
                ),
              ),
            ),
          if (canDelete)
            IconButton(
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 15,
                color: AppColors.danger,
              ),
              tooltip: 'Xóa sản phẩm',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
              onPressed: () => widget.onDelete(p),
            ),
        ],
      ),
    );
  }
}
