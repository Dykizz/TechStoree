import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/utils/date_preset_helper.dart';
import '../../../core/widgets/advanced_filter_widgets.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_filter_search_field.dart';

/// Thanh công cụ phía trên bảng hóa đơn: Tìm kiếm, Chọn thời gian, Sắp xếp và nút mở Bộ lọc nâng cao (CollapsibleTrigger).
class InvoiceToolbar extends StatelessWidget {
  final TextEditingController searchCtrl;
  final String selectedDatePreset;
  final DateTimeRange? selectedDateRange;
  final String selectedSort;
  final bool isAdvancedFilterOpen;
  final int advancedFilterCount;
  final bool hasActiveFilters;

  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onSearchCleared;
  final ValueChanged<String> onDatePresetChanged;
  final ValueChanged<String> onSortChanged;
  final VoidCallback onToggleAdvancedFilter;
  final VoidCallback onResetFilters;

  const InvoiceToolbar({
    super.key,
    required this.searchCtrl,
    required this.selectedDatePreset,
    required this.selectedDateRange,
    required this.selectedSort,
    required this.isAdvancedFilterOpen,
    required this.advancedFilterCount,
    required this.hasActiveFilters,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
    required this.onSearchCleared,
    required this.onDatePresetChanged,
    required this.onSortChanged,
    required this.onToggleAdvancedFilter,
    required this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 760;

        final searchField = AppFilterSearchField(
          controller: searchCtrl,
          hintText: 'Tìm theo Mã HĐ, Đơn hàng, Tên khách hàng...',
          onChanged: onSearchChanged,
          onSubmitted: onSearchSubmitted,
          onCleared: onSearchCleared,
        );

        final dateSelect = SizedBox(
          width: 175,
          child: AppDropdown<String>(
            height: 40,
            groupLabel: 'Thời gian',
            value: selectedDatePreset,
            items: DatePresetHelper.buildDropdownItems(
              selectedDateRange: selectedDateRange,
              selectedDatePreset: selectedDatePreset,
            ),
            onChanged: (val) {
              if (val != null) {
                onDatePresetChanged(val);
              }
            },
          ),
        );

        final sortSelect = SizedBox(
          width: 195,
          child: AppDropdown<String>(
            height: 40,
            groupLabel: 'Sắp xếp',
            value: selectedSort,
            items: const [
              DropdownMenuItem(value: 'createdAt_desc', child: Text('Sắp xếp: Mới nhất')),
              DropdownMenuItem(value: 'createdAt_asc', child: Text('Sắp xếp: Cũ nhất')),
              DropdownMenuItem(value: 'totalAmount_desc', child: Text('Tổng tiền: Cao → Thấp')),
              DropdownMenuItem(value: 'totalAmount_asc', child: Text('Tổng tiền: Thấp → Cao')),
              DropdownMenuItem(value: 'invoiceCode_asc', child: Text('Mã HĐ: A → Z')),
            ],
            onChanged: (val) {
              if (val != null) {
                onSortChanged(val);
              }
            },
          ),
        );

        final filterTrigger = _InvoiceCollapsibleFilterTrigger(
          key: const ValueKey('invoice_advanced_filter_trigger'),
          isOpen: isAdvancedFilterOpen,
          activeCount: advancedFilterCount,
          onPressed: onToggleAdvancedFilter,
        );

        if (isCompact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              searchField,
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  dateSelect,
                  sortSelect,
                  filterTrigger,
                  if (hasActiveFilters)
                    FilterResetIconButton(onPressed: onResetFilters),
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: searchField),
            const SizedBox(width: 8),
            dateSelect,
            const SizedBox(width: 8),
            sortSelect,
            const SizedBox(width: 8),
            filterTrigger,
            if (hasActiveFilters) ...[
              const SizedBox(width: 8),
              FilterResetIconButton(onPressed: onResetFilters),
            ],
          ],
        );
      },
    );
  }
}

/// Nút Outline CollapsibleTrigger cho bộ lọc nâng cao hóa đơn:
/// - Variant outline đồng nhất chiều cao (40px), viền, font chữ và bo tròn với Select hiện tại.
/// - Hiển thị icon SlidersHorizontal (`Icons.tune_rounded`), nhãn "Bộ lọc", Badge đếm số nhóm điều kiện
///   và ChevronDown / ChevronUp xoay mượt khi đóng/mở.
class _InvoiceCollapsibleFilterTrigger extends StatefulWidget {
  final bool isOpen;
  final int activeCount;
  final VoidCallback onPressed;

  const _InvoiceCollapsibleFilterTrigger({
    super.key,
    required this.isOpen,
    required this.activeCount,
    required this.onPressed,
  });

  @override
  State<_InvoiceCollapsibleFilterTrigger> createState() =>
      _InvoiceCollapsibleFilterTriggerState();
}

class _InvoiceCollapsibleFilterTriggerState
    extends State<_InvoiceCollapsibleFilterTrigger> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final bgColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = widget.isOpen
        ? AppColors.primary.withValues(alpha: isDark ? 0.7 : 0.55)
        : (_isHovered
            ? (isDark
                ? AppColors.darkTextSecondary.withValues(alpha: 0.45)
                : AppColors.lightTextSecondary.withValues(alpha: 0.45))
            : (isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder));
    final hoverBg = isDark
        ? AppColors.darkCardBorder.withValues(alpha: 0.45)
        : AppColors.lightBackground;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Semantics(
      button: true,
      expanded: widget.isOpen,
      label: widget.activeCount > 0
          ? 'Bộ lọc nâng cao, ${widget.activeCount} nhóm điều kiện đang áp dụng'
          : 'Bộ lọc nâng cao',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          onTap: widget.onPressed,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: _isHovered ? hoverBg : bgColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: borderColor, width: 1.1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.tune_rounded,
                  size: 16,
                  color: widget.isOpen || widget.activeCount > 0
                      ? AppColors.primary
                      : textSecondary,
                ),
                const SizedBox(width: 7),
                Text(
                  'Bộ lọc',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: textPrimary,
                  ),
                ),
                if (widget.activeCount > 0) ...[
                  const SizedBox(width: 7),
                  Container(
                    key: const ValueKey('invoice_filter_active_badge'),
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(
                        alpha: isDark ? 0.24 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${widget.activeCount}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.darkTextPrimary : AppColors.primary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                AnimatedRotation(
                  turns: widget.isOpen ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
