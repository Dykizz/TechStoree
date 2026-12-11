import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/models/supplier.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/status_badge.dart';

/// Khung xem nhanh thông tin nhà cung cấp (Adaptive Master-Detail Panel).
class SupplierQuickViewPanel extends StatelessWidget {
  final Supplier supplier;
  final VoidCallback onClose;
  final VoidCallback onViewFullDetail;
  final VoidCallback? onEdit;
  final VoidCallback? onToggleActive;
  final VoidCallback? onDelete;

  const SupplierQuickViewPanel({
    super.key,
    required this.supplier,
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
          _buildHeader(isDark, borderColor, textPrimary, textSecondary),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(16),
              children: [
                _buildInfoCard(
                  subCardBg: subCardBg,
                  borderColor: borderColor,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                if (supplier.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildDescriptionCard(
                    subCardBg: subCardBg,
                    borderColor: borderColor,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                  ),
                ],
              ],
            ),
          ),
          _buildFooter(isDark, borderColor),
        ],
      ),
    );
  }

  Widget _buildHeader(
    bool isDark,
    Color borderColor,
    Color textPrimary,
    Color textSecondary,
  ) {
    final isActive = supplier.isActive;
    const accent = AppColors.primary;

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
            child: const Icon(
              Icons.domain_rounded,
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
                  supplier.name,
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
                      label: supplier.code,
                      isInfo: !isDark,
                      color: isDark ? const Color(0xFF93C5FD) : null,
                      backgroundColor:
                          isDark ? AppColors.info.withValues(alpha: 0.22) : null,
                    ),
                    StatusBadge(
                      label: isActive ? 'Đang hợp tác' : 'Ngừng hợp tác',
                      isSuccess: isActive && !isDark,
                      isWarning: !isActive && !isDark,
                      color: isActive
                          ? (isDark ? const Color(0xFF4ADE80) : null)
                          : (isDark ? const Color(0xFFFBBF24) : null),
                      backgroundColor: isActive
                          ? (isDark
                              ? AppColors.success.withValues(alpha: 0.22)
                              : null)
                          : (isDark
                              ? AppColors.warning.withValues(alpha: 0.22)
                              : null),
                      showDot: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Đóng (Esc)',
            onPressed: onClose,
            icon: Icon(Icons.close_rounded, size: 18, color: textSecondary),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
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
          _infoRow(
            Icons.phone_outlined,
            'Số điện thoại',
            supplier.phone.isNotEmpty ? supplier.phone : 'Chưa cập nhật',
            textPrimary,
            textSecondary,
          ),
          const SizedBox(height: 10),
          _infoRow(
            Icons.email_outlined,
            'Email',
            supplier.email.isNotEmpty ? supplier.email : 'Chưa cập nhật',
            textPrimary,
            textSecondary,
          ),
          const SizedBox(height: 10),
          _infoRow(
            Icons.location_on_outlined,
            'Địa chỉ',
            supplier.address.isNotEmpty ? supplier.address : 'Chưa cập nhật',
            textPrimary,
            textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionCard({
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
          Text(
            'Mô tả / Ghi chú',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            supplier.description,
            style: TextStyle(
              fontSize: 12.5,
              color: textPrimary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(
    IconData icon,
    String label,
    String value,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: textSecondary),
        const SizedBox(width: 8),
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: TextStyle(fontSize: 12, color: textSecondary),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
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
          if (onToggleActive != null) ...[
            AppButton(
              label: supplier.isActive ? 'Tạm dừng' : 'Tiếp tục',
              icon: supplier.isActive
                  ? Icons.pause_circle_outline_rounded
                  : Icons.play_circle_outline_rounded,
              variant: AppButtonVariant.outline,
              onPressed: onToggleActive,
            ),
            const SizedBox(width: 6),
          ],
          if (onEdit != null) ...[
            Expanded(
              child: AppButton(
                label: 'Chỉnh sửa',
                icon: Icons.edit_outlined,
                variant: AppButtonVariant.primary,
                onPressed: onEdit,
              ),
            ),
            const SizedBox(width: 6),
          ],
          AppButton(
            label: 'Chi tiết',
            icon: Icons.open_in_new_rounded,
            variant: AppButtonVariant.outline,
            onPressed: onViewFullDetail,
          ),
          if (onDelete != null) ...[
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Xóa nhà cung cấp',
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: AppColors.danger,
              ),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ],
      ),
    );
  }
}

/// Placeholder hiển thị bên phải khi chưa chọn nhà cung cấp nào.
class SupplierQuickViewPlaceholder extends StatelessWidget {
  const SupplierQuickViewPlaceholder({super.key});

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
                  Icons.domain_outlined,
                  size: 28,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Chọn nhà cung cấp để xem nhanh',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Nhấn vào một dòng nhà cung cấp ở bảng bên trái để xem thông tin liên hệ, địa chỉ và thao tác nhanh.',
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
