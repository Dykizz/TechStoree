import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/models/promotion.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/unified_promotion_item.dart';

/// Subform xem nhanh bên phải cho màn hình Khuyến mãi thống nhất (Main-Subform).
class UnifiedPromotionQuickViewPanel extends StatelessWidget {
  static final _currencyFormat = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: '₫',
    decimalDigits: 0,
  );
  static final _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');

  final UnifiedPromotionItem item;
  final bool isLoadingDetail;
  final String? detailError;
  final bool isTogglingActive;
  final VoidCallback? onRetryDetail;
  final VoidCallback onClose;
  final VoidCallback onViewFullDetail;
  final VoidCallback? onEdit;
  final VoidCallback? onToggleActive;
  final VoidCallback? onDelete;

  const UnifiedPromotionQuickViewPanel({
    super.key,
    required this.item,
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
    final description =
        (item.promotion?.description ?? item.voucher?.description ?? '').trim();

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
            context: context,
            isDark: isDark,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummaryCard(
                    context: context,
                    isDark: isDark,
                    subCardBg: subCardBg,
                    borderColor: borderColor,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _buildDescriptionCard(
                      description: description,
                      subCardBg: subCardBg,
                      borderColor: borderColor,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (item.isProduct)
                    _buildVariantsSection(
                      isDark: isDark,
                      subCardBg: subCardBg,
                      borderColor: borderColor,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    )
                  else if (item.isOrder)
                    _buildOrderUsageSection(
                      subCardBg: subCardBg,
                      borderColor: borderColor,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    )
                  else
                    _buildVoucherQuotaSection(
                      isDark: isDark,
                      subCardBg: subCardBg,
                      borderColor: borderColor,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                ],
              ),
            ),
          ),
          _buildFooterActions(isDark: isDark, borderColor: borderColor),
        ],
      ),
    );
  }

  Widget _buildHeader({
    required BuildContext context,
    required bool isDark,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final accent = item.isOrder
        ? const Color(0xFF059669)
        : (item.isProduct ? AppColors.primary : const Color(0xFF7C3AED));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.14 : 0.05),
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusMd),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              item.isOrder
                  ? Icons.receipt_long_rounded
                  : (item.isProduct
                      ? Icons.local_offer_rounded
                      : Icons.confirmation_number_rounded),
              color: accent,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.isVoucher && item.code != null ? item.code! : item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusBadge(
                      label: item.kindLabel,
                      color: item.isOrder
                          ? (isDark
                              ? const Color(0xFF34D399)
                              : const Color(0xFF059669))
                          : item.isProduct
                              ? (isDark
                                  ? const Color(0xFF93C5FD)
                                  : AppColors.primary)
                              : (isDark
                                  ? const Color(0xFFC4B5FD)
                                  : const Color(0xFF7C3AED)),
                      backgroundColor: item.isOrder
                          ? (isDark
                              ? const Color(0xFF059669).withValues(alpha: 0.20)
                              : const Color(0xFFECFDF5))
                          : item.isProduct
                              ? (isDark
                                  ? AppColors.primary.withValues(alpha: 0.20)
                                  : AppColors.infoBg)
                              : (isDark
                                  ? const Color(0xFF7C3AED).withValues(alpha: 0.22)
                                  : const Color(0xFFF5F3FF)),
                    ),
                    _buildStatusBadge(isDark, textSecondary),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Đóng xem nhanh (ESC)',
            onPressed: onClose,
            icon: Icon(Icons.close_rounded, size: 19, color: textSecondary),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required BuildContext context,
    required bool isDark,
    required Color subCardBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: subCardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if ((item.code ?? '').isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.isVoucher ? item.title : item.code!,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: item.code!));
                    AppToast.success(context, 'Đã sao chép mã ${item.code}');
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.copy_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Chép mã',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          _infoRow(
            'Mức giảm',
            item.formattedDiscount(_currencyFormat),
            textPrimary,
            textSecondary,
            valueColor: AppColors.primary,
          ),
          if (item.isProduct) ...[
            const SizedBox(height: 8),
            _infoRow(
              'Đã sử dụng',
              '${item.promotion?.usedCount ?? 0} đơn hàng',
              textPrimary,
              textSecondary,
            ),
          ],
          if ((item.minOrderValue ?? 0) > 0) ...[
            const SizedBox(height: 8),
            _infoRow(
              'Đơn tối thiểu',
              _currencyFormat.format(item.minOrderValue),
              textPrimary,
              textSecondary,
            ),
          ],
          if ((item.maxDiscountAmount ?? 0) > 0) ...[
            const SizedBox(height: 8),
            _infoRow(
              'Giảm tối đa',
              _currencyFormat.format(item.maxDiscountAmount),
              textPrimary,
              textSecondary,
            ),
          ],
          const SizedBox(height: 8),
          _infoRow(
            'Bắt đầu',
            _dateTimeFormat.format(item.startDate),
            textPrimary,
            textSecondary,
          ),
          const SizedBox(height: 8),
          _infoRow(
            'Kết thúc',
            _dateTimeFormat.format(item.endDate),
            textPrimary,
            textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionCard({
    required String description,
    required Color subCardBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: subCardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mô tả',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(fontSize: 12.5, color: textPrimary, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildVariantsSection({
    required bool isDark,
    required Color subCardBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final promo = item.promotion;
    final variants = promo?.variants ?? const <PromotionVariantItem>[];
    final effectiveCount =
        variants.isNotEmpty ? variants.length : (promo?.variantCount ?? 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Biến thể áp dụng ($effectiveCount)',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            if (isLoadingDetail) ...[
              const SizedBox(width: 8),
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        if (detailError != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 18,
                  color: AppColors.danger,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    detailError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.danger,
                    ),
                  ),
                ),
                if (onRetryDetail != null)
                  TextButton(
                    onPressed: onRetryDetail,
                    child: const Text('Thử lại'),
                  ),
              ],
            ),
          )
        else if (variants.isEmpty && !isLoadingDetail)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: subCardBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor.withValues(alpha: 0.7)),
            ),
            child: Text(
              'Chưa có biến thể sản phẩm nào được gán.',
              style: TextStyle(fontSize: 12.5, color: textSecondary),
            ),
          )
        else
          ...variants.take(8).map(
                (v) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: subCardBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: borderColor.withValues(alpha: 0.65),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              v.productName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${v.variantName} • Tồn: ${v.stockQuantity}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _currencyFormat.format(v.promotionalPrice),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          if (v.promotionalPrice < v.originalPrice)
                            Text(
                              _currencyFormat.format(v.originalPrice),
                              style: TextStyle(
                                fontSize: 11,
                                color: textSecondary,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
        if (variants.length > 8)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Và ${variants.length - 8} biến thể khác — bấm "Chi tiết" để xem đầy đủ.',
              style: TextStyle(
                fontSize: 11.5,
                fontStyle: FontStyle.italic,
                color: textSecondary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildOrderUsageSection({
    required Color subCardBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final usedCount = item.promotion?.usedCount ?? 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: subCardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Áp dụng khuyến mãi hóa đơn',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          _infoRow('Đã sử dụng', '$usedCount đơn hàng', textPrimary, textSecondary),
          const SizedBox(height: 8),
          _infoRow(
            'Cơ chế',
            'Tự động áp dụng khi đủ điều kiện',
            textPrimary,
            textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherQuotaSection({
    required bool isDark,
    required Color subCardBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final voucher = item.voucher;
    if (voucher == null) return const SizedBox.shrink();

    final quotaText = voucher.usageLimit != null
        ? '${voucher.usedCount} / ${voucher.usageLimit} lượt'
        : '${voucher.usedCount} lượt (Không giới hạn)';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: subCardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hạn mức & phân phối Voucher',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          _infoRow('Đã sử dụng', quotaText, textPrimary, textSecondary),
          const SizedBox(height: 8),
          _infoRow(
            'Giới hạn mỗi khách',
            '${voucher.limitPerUser} lần',
            textPrimary,
            textSecondary,
          ),
          const SizedBox(height: 8),
          _infoRow(
            'Hiển thị công khai',
            voucher.isPublic ? 'Công khai trên sàn' : 'Voucher riêng tư / ẩn',
            textPrimary,
            textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildFooterActions({
    required bool isDark,
    required Color borderColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        border: Border(top: BorderSide(color: borderColor, width: 1)),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppTokens.radiusMd),
        ),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          if (onToggleActive != null)
            AppButton(
              label: item.isActive ? 'Tạm dừng' : 'Kích hoạt',
              icon: item.isActive
                  ? Icons.pause_circle_outline_rounded
                  : Icons.play_circle_outline_rounded,
              variant: AppButtonVariant.secondary,
              isLoading: isTogglingActive,
              onPressed: onToggleActive,
            ),
          if (onEdit != null)
            AppButton(
              label: 'Chỉnh sửa',
              icon: Icons.edit_outlined,
              variant: AppButtonVariant.primary,
              onPressed: onEdit,
            ),
          AppButton(
            label: 'Chi tiết',
            icon: Icons.open_in_new_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: onViewFullDetail,
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Xóa chương trình',
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(bool isDark, Color textSecondary) {
    switch (item.effectiveStatus) {
      case 'ACTIVE':
        return StatusBadge(
          label: item.statusLabel,
          isSuccess: !isDark,
          color: isDark ? const Color(0xFF4ADE80) : null,
          backgroundColor:
              isDark ? AppColors.success.withValues(alpha: 0.22) : null,
          showDot: true,
        );
      case 'UPCOMING':
        return StatusBadge(
          label: item.statusLabel,
          isInfo: !isDark,
          color: isDark ? const Color(0xFF93C5FD) : null,
          backgroundColor:
              isDark ? AppColors.info.withValues(alpha: 0.22) : null,
          showDot: true,
        );
      case 'INACTIVE':
        return StatusBadge(
          label: item.statusLabel,
          isWarning: !isDark,
          color: isDark ? const Color(0xFFFBBF24) : null,
          backgroundColor:
              isDark ? AppColors.warning.withValues(alpha: 0.22) : null,
          showDot: true,
        );
      case 'EXPIRED':
      default:
        return StatusBadge(
          label: item.statusLabel,
          color: textSecondary,
          backgroundColor: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
          showDot: true,
        );
    }
  }

  Widget _infoRow(
    String label,
    String value,
    Color textPrimary,
    Color textSecondary, {
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12.5, color: textSecondary),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: valueColor ?? textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Khung giữ chỗ bên phải khi chưa chọn khuyến mãi / voucher nào.
class UnifiedPromotionQuickViewPlaceholder extends StatelessWidget {
  const UnifiedPromotionQuickViewPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor =
        isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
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
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.local_offer_outlined,
                  size: 28,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Chọn chương trình để xem nhanh',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Nhấn vào một dòng khuyến mãi hoặc voucher ở bảng bên trái để xem chi tiết biến thể, hạn mức và thao tác nhanh.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
