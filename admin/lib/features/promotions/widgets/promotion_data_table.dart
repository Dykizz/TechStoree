import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/promotion.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/app_pagination.dart';
import '../../../core/widgets/data_table_container.dart';
import '../../../core/widgets/scrollable_table_wrapper.dart';
import 'promotion_status_badge.dart';

/// Bảng danh sách chương trình khuyến mãi (Master table) hỗ trợ chọn dòng để xem subform chi tiết bên phải.
class PromotionDataTable extends StatelessWidget {
  static final _currencyFormat = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: '₫',
    decimalDigits: 0,
  );
  static final _shortDateFormat = DateFormat('dd/MM/yyyy');

  final List<Promotion> paginatedPromotions;
  final int? selectedPromoId;
  final int totalItems;
  final int safePage;
  final int totalPages;
  final int itemsPerPage;
  final bool canUpdate;
  final bool canDelete;
  final Set<int> togglingPromoIds;
  final ValueChanged<Promotion> onRowTap;
  final ValueChanged<Promotion> onEdit;
  final ValueChanged<Promotion> onToggleActive;
  final ValueChanged<Promotion> onDelete;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onItemsPerPageChanged;

  const PromotionDataTable({
    super.key,
    required this.paginatedPromotions,
    required this.selectedPromoId,
    required this.totalItems,
    required this.safePage,
    required this.totalPages,
    required this.itemsPerPage,
    required this.canUpdate,
    required this.canDelete,
    required this.togglingPromoIds,
    required this.onRowTap,
    required this.onEdit,
    required this.onToggleActive,
    required this.onDelete,
    required this.onPageChanged,
    required this.onItemsPerPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return DataTableContainer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScrollableTableWrapper(
            child: DataTable(
              showCheckboxColumn: false,
              headingRowHeight: 40,
              dataRowMinHeight: 50,
              dataRowMaxHeight: 58,
              columnSpacing: 16,
              horizontalMargin: 14,
              headingRowColor: WidgetStateProperty.all(
                isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
              ),
              columns: [
                DataColumn(
                  label: Text(
                    'Tên chương trình',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                      fontSize: 12,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Mức giảm',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                      fontSize: 12,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Trạng thái',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (canUpdate || canDelete)
                  DataColumn(
                    label: Text(
                      'Thao tác',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
              rows: paginatedPromotions.map((promo) {
                final isSelected = selectedPromoId == promo.promotionId;
                final isToggling = togglingPromoIds.contains(promo.promotionId);
                final variantCountLabel = '${promo.variantCount} biến thể';

                return DataRow(
                  selected: false,
                  onSelectChanged: (_) => onRowTap(promo),
                  color: WidgetStateProperty.resolveWith<Color?>((states) {
                    if (isSelected) {
                      return isDark
                          ? AppColors.primary.withValues(alpha: 0.16)
                          : const Color(0xFFEFF6FF);
                    }
                    if (states.contains(WidgetState.pressed)) {
                      return isDark
                          ? AppColors.primary.withValues(alpha: 0.22)
                          : const Color(0xFFDBEAFE);
                    }
                    if (states.contains(WidgetState.hovered)) {
                      return isDark
                          ? const Color(0xFF1E293B).withValues(alpha: 0.6)
                          : const Color(0xFFF8FAFC);
                    }
                    return null;
                  }),
                  cells: [
                    // 1. Tên chương trình + vạch dọc active indicator + mô tả / số biến thể
                    DataCell(
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 280),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 3.5,
                              height: 22,
                              margin: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    promo.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? AppColors.primary
                                          : textPrimary,
                                      fontSize: 12.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    promo.description.isNotEmpty
                                        ? '$variantCountLabel · ${promo.description}'
                                        : variantCountLabel,
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: 11,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // 2. Mức giảm + khoảng thời gian áp dụng rút gọn
                    DataCell(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '-${promo.formattedDiscountValue(_currencyFormat)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.success,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_shortDateFormat.format(promo.startDate)} - ${_shortDateFormat.format(promo.endDate)}',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 3. Trạng thái
                    DataCell(PromotionStatusBadge(promotion: promo)),
                    // 4. Thao tác
                    if (canUpdate || canDelete)
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (canUpdate) ...[
                              Tooltip(
                                message: 'Chỉnh sửa chương trình',
                                child: IconButton(
                                  icon: Icon(
                                    Icons.edit_outlined,
                                    size: 16,
                                    color: textSecondary,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 28,
                                    minHeight: 28,
                                  ),
                                  onPressed: () => onEdit(promo),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Tooltip(
                                message: promo.isActive
                                    ? 'Tạm dừng khuyến mãi (Gạt để tắt)'
                                    : 'Kích hoạt khuyến mãi (Gạt để bật)',
                                child: Transform.scale(
                                  scale: 0.7,
                                  child: Switch(
                                    value: promo.isActive,
                                    activeThumbColor: AppColors.primary,
                                    onChanged: isToggling
                                        ? null
                                        : (_) => onToggleActive(promo),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                            ],
                            if (canDelete)
                              Tooltip(
                                message: 'Xóa khuyến mãi',
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 16,
                                    color: AppColors.danger,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 28,
                                    minHeight: 28,
                                  ),
                                  onPressed: () => onDelete(promo),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
          if (totalItems > 0)
            AppPagination(
              currentPage: safePage,
              totalPages: totalPages,
              totalItems: totalItems,
              itemsPerPage: itemsPerPage,
              onPageChanged: onPageChanged,
              onItemsPerPageChanged: onItemsPerPageChanged,
            ),
        ],
      ),
    );
  }
}
