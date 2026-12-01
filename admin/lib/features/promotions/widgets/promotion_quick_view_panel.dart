import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/models/promotion.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/app_button.dart';
import 'promotion_status_badge.dart';

/// Khung xem nhanh (Subform) thông tin chương trình khuyến mãi và danh sách biến thể áp dụng.
class PromotionQuickViewPanel extends StatelessWidget {
  static final _currencyFormat = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: '₫',
    decimalDigits: 0,
  );
  static final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  final Promotion promotion;
  final List<PromotionVariantItem> variants;
  final bool isLoadingDetail;
  final String? detailError;
  final bool isTogglingActive;
  final VoidCallback? onRetryDetail;
  final VoidCallback onClose;
  final VoidCallback onViewFullDetail;
  final VoidCallback? onEdit;
  final VoidCallback? onToggleActive;
  final VoidCallback? onDelete;

  const PromotionQuickViewPanel({
    super.key,
    required this.promotion,
    required this.variants,
    this.isLoadingDetail = false,
    this.detailError,
    this.isTogglingActive = false,
    this.onRetryDetail,
    required this.onClose,
    required this.onViewFullDetail,
    this.onEdit,
    this.onToggleActive,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final bgCard = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor =
        isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final subCardBg = isDark
        ? const Color(0xFF1E293B).withValues(alpha: 0.6)
        : const Color(0xFFF8FAFC);

    final displayVariants =
        variants.isNotEmpty ? variants : promotion.variants;
    final effectiveCount = displayVariants.isNotEmpty
        ? displayVariants.length
        : promotion.variantCount;

    return Container(
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
            blurRadius: 16,
            offset: const Offset(-2, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(
            isDark: isDark,
            borderColor: borderColor,
            textSecondary: textSecondary,
            variantCount: effectiveCount,
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(14),
              children: [
                _buildVariantsSection(
                  displayVariants: displayVariants,
                  variantCount: effectiveCount,
                  isDark: isDark,
                  subCardBg: subCardBg,
                  borderColor: borderColor,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                const SizedBox(height: 12),
                _buildDiscountSummary(
                  variantCount: effectiveCount,
                  subCardBg: subCardBg,
                  borderColor: borderColor,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                const SizedBox(height: 12),
                _buildCampaignInfoSection(
                  subCardBg: subCardBg,
                  borderColor: borderColor,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
              ],
            ),
          ),
          _buildFooter(isDark, borderColor),
        ],
      ),
    );
  }

  Widget _buildHeader({
    required bool isDark,
    required Color borderColor,
    required Color textSecondary,
    required int variantCount,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
        color: isDark
            ? const Color(0xFF1E293B).withValues(alpha: 0.4)
            : const Color(0xFFF1F5F9).withValues(alpha: 0.6),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.local_offer_rounded,
              color: AppColors.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        promotion.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: AppColors.primary,
                          letterSpacing: 0.1,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    PromotionStatusBadge(promotion: promotion),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '#KM-${promotion.promotionId} · $variantCount biến thể áp dụng',
                  style: TextStyle(
                    fontSize: 11,
                    color: textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Tooltip(
            message: 'Đóng xem nhanh (ESC)',
            child: IconButton(
              icon: const Icon(Icons.close_rounded, size: 18),
              color: textSecondary,
              splashRadius: 16,
              padding: const EdgeInsets.all(6),
              constraints: const BoxConstraints(),
              onPressed: onClose,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVariantsSection({
    required List<PromotionVariantItem> displayVariants,
    required int variantCount,
    required bool isDark,
    required Color subCardBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.format_list_bulleted_rounded,
              size: 14,
              color: AppColors.primary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'BIẾN THỂ ÁP DỤNG ($variantCount)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (isLoadingDetail)
          _buildVariantsLoadingState(subCardBg, borderColor)
        else if (detailError != null)
          _buildVariantsErrorState(subCardBg)
        else if (displayVariants.isEmpty)
          _buildVariantsEmptyState(subCardBg, borderColor, textSecondary)
        else
          _buildVariantsList(
            displayVariants: displayVariants,
            isDark: isDark,
            subCardBg: subCardBg,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
      ],
    );
  }

  Widget _buildVariantsLoadingState(Color subCardBg, Color borderColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: subCardBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Đang tải danh sách biến thể áp dụng...',
            style: TextStyle(fontSize: 11.5, color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildVariantsErrorState(Color subCardBg) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: subCardBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: AppColors.danger.withValues(alpha: 0.35),
          width: 0.8,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: AppColors.danger,
          ),
          const SizedBox(height: 6),
          Text(
            detailError!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, color: AppColors.danger),
          ),
          if (onRetryDetail != null) ...[
            const SizedBox(height: 8),
            AppButton(
              label: 'Thử lại',
              icon: Icons.refresh_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: onRetryDetail,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVariantsEmptyState(
    Color subCardBg,
    Color borderColor,
    Color textSecondary,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: subCardBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Text(
        'Chương trình chưa áp dụng cho biến thể sản phẩm nào',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          color: textSecondary,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }

  Widget _buildVariantsList({
    required List<PromotionVariantItem> displayVariants,
    required bool isDark,
    required Color subCardBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: subCardBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: displayVariants.length,
        separatorBuilder: (_, _) => Divider(height: 1, color: borderColor),
        itemBuilder: (context, index) {
          final item = displayVariants[index];
          final hasDiscount = item.promotionalPrice < item.originalPrice;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildVariantThumbnail(
                  imageUrl: item.imageUrl,
                  isDark: isDark,
                  borderColor: borderColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.fullName,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            _currencyFormat.format(item.originalPrice),
                            style: TextStyle(
                              fontSize: 11,
                              color: textSecondary,
                              decoration: hasDiscount
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 12,
                            color: textSecondary,
                          ),
                          Text(
                            _currencyFormat.format(item.promotionalPrice),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildVariantThumbnail({
    required String? imageUrl,
    required bool isDark,
    required Color borderColor,
  }) {
    final hasImage = imageUrl != null && imageUrl.trim().isNotEmpty;
    return Container(
      width: 36,
      height: 36,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: hasImage
          ? Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(
                Icons.devices_other_rounded,
                size: 17,
                color: AppColors.primary,
              ),
            )
          : const Icon(
              Icons.devices_other_rounded,
              size: 17,
              color: AppColors.primary,
            ),
    );
  }

  Widget _buildDiscountSummary({
    required int variantCount,
    required Color subCardBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: subCardBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Mức giảm áp dụng',
                style: TextStyle(
                  fontSize: 11.5,
                  color: textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '-${promotion.formattedDiscountValue(_currencyFormat)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Hình thức giảm',
                style: TextStyle(fontSize: 11.5, color: textSecondary),
              ),
              PromotionDiscountTypeBadge(discountType: promotion.discountType),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Phạm vi áp dụng',
                style: TextStyle(fontSize: 11.5, color: textSecondary),
              ),
              Text(
                '$variantCount biến thể sản phẩm',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
            ],
          ),
          if (onToggleActive != null) ...[
            Divider(height: 16, color: borderColor),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  promotion.isActive ? 'Đang kích hoạt' : 'Đang tạm dừng',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: promotion.isActive
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                ),
                Transform.scale(
                  scale: 0.78,
                  alignment: Alignment.centerRight,
                  child: Switch(
                    value: promotion.isActive,
                    activeThumbColor: AppColors.primary,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: isTogglingActive ? null : (_) => onToggleActive!(),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCampaignInfoSection({
    required Color subCardBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 14,
              color: AppColors.primary,
            ),
            const SizedBox(width: 6),
            Text(
              'THÔNG TIN CHƯƠNG TRÌNH',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: textPrimary,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: subCardBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: borderColor, width: 0.8),
          ),
          child: Column(
            children: [
              _buildInfoRow(
                icon: Icons.play_circle_outline_rounded,
                label: 'Bắt đầu',
                value: _dateFormat.format(promotion.startDate),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              const SizedBox(height: 6),
              _buildInfoRow(
                icon: Icons.stop_circle_outlined,
                label: 'Kết thúc',
                value: _dateFormat.format(promotion.endDate),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              const SizedBox(height: 6),
              _buildInfoRow(
                icon: Icons.calendar_today_outlined,
                label: 'Ngày tạo',
                value: _dateFormat.format(promotion.createdAt),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              if (promotion.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                _buildInfoRow(
                  icon: Icons.notes_rounded,
                  label: 'Thể lệ / Mô tả',
                  value: promotion.description,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(bool isDark, Color borderColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: borderColor, width: 1)),
        color: isDark
            ? const Color(0xFF1E293B).withValues(alpha: 0.4)
            : const Color(0xFFF1F5F9).withValues(alpha: 0.6),
      ),
      child: Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Xem đầy đủ',
              icon: Icons.open_in_new_rounded,
              variant: AppButtonVariant.primary,
              onPressed: onViewFullDetail,
            ),
          ),
          if (onEdit != null) ...[
            const SizedBox(width: 8),
            AppButton(
              label: 'Sửa',
              icon: Icons.edit_outlined,
              variant: AppButtonVariant.outline,
              onPressed: onEdit,
            ),
          ],
          if (onDelete != null) ...[
            const SizedBox(width: 6),
            Tooltip(
              message: 'Xóa khuyến mãi',
              child: InkWell(
                onTap: onDelete,
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  height: 34,
                  width: 34,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.4),
                    ),
                    color: AppColors.danger.withValues(alpha: 0.08),
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    size: 16,
                    color: AppColors.danger,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: textSecondary),
        const SizedBox(width: 6),
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Khung giữ chỗ bên phải khi người dùng chưa chọn chương trình khuyến mãi nào để xem nhanh.
class PromotionQuickViewPlaceholder extends StatelessWidget {
  const PromotionQuickViewPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor =
        isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
            blurRadius: 16,
            offset: const Offset(-2, 4),
          ),
        ],
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: (isDark ? Colors.white : AppColors.primary)
                      .withValues(alpha: 0.06),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.local_offer_outlined,
                  size: 38,
                  color: textSecondary.withValues(alpha: 0.45),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Chưa chọn khuyến mãi',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Nhấp vào một chương trình khuyến mãi trong danh sách\nđể xem nhanh biến thể áp dụng và chi tiết tại đây',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: textSecondary.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
