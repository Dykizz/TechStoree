import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../constants/app_tokens.dart';
import '../providers/theme_provider.dart';
import 'app_text_field.dart';
import 'app_toggle_group.dart';

/// Mô tả một mức giá chọn nhanh trong bộ lọc nâng cao
class AmountPresetOption {
  final String label;
  final double? min;
  final double? max;

  const AmountPresetOption(this.label, this.min, this.max);
}

/// Nút bật/tắt bảng lọc nâng cao dạng Pill Outline kèm badge đếm số điều kiện và chevron xoay mượt.
class FilterToggleButton extends StatefulWidget {
  final bool isOpen;
  final int activeCount;
  final VoidCallback onPressed;
  final String label;
  final double height;
  final Key? badgeKey;

  const FilterToggleButton({
    super.key,
    required this.isOpen,
    required this.activeCount,
    required this.onPressed,
    this.label = 'Bộ lọc',
    this.height = 40,
    this.badgeKey,
  });

  @override
  State<FilterToggleButton> createState() => _FilterToggleButtonState();
}

class _FilterToggleButtonState extends State<FilterToggleButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final bgColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final hoverBg = isDark
        ? AppColors.darkCardBorder.withValues(alpha: 0.45)
        : AppColors.lightBackground;
    final borderColor = widget.isOpen
        ? AppColors.primary.withValues(alpha: isDark ? 0.7 : 0.55)
        : (_isHovered
            ? (isDark
                ? AppColors.darkTextSecondary.withValues(alpha: 0.45)
                : AppColors.lightTextSecondary.withValues(alpha: 0.45))
            : (isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder));
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Semantics(
      button: true,
      expanded: widget.isOpen,
      label: widget.activeCount > 0
          ? '${widget.label}, ${widget.activeCount} điều kiện đang áp dụng'
          : widget.label,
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
            height: widget.height,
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
                  widget.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: textPrimary,
                  ),
                ),
                if (widget.activeCount > 0) ...[
                  const SizedBox(width: 7),
                  Container(
                    key: widget.badgeKey,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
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
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.primary,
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

/// Wrapper đóng/mở khung bộ lọc nâng cao với hiệu ứng chuyển động mượt mà (đồng bộ với trang Hóa đơn).
class CollapsibleFilterSection extends StatelessWidget {
  final bool isOpen;
  final EdgeInsetsGeometry openPadding;
  final Widget child;

  const CollapsibleFilterSection({
    super.key,
    required this.isOpen,
    this.openPadding = const EdgeInsets.only(top: 10),
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          opacity: isOpen ? 1.0 : 0.0,
          child: isOpen
              ? Padding(padding: openPadding, child: child)
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}

/// Nút icon đặt lại toàn bộ bộ lọc (chỉ hiển thị khi có bộ lọc đang hoạt động)
class FilterResetIconButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String tooltip;

  const FilterResetIconButton({
    super.key,
    required this.onPressed,
    this.tooltip = 'Đặt lại toàn bộ lọc',
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 40,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: const Icon(Icons.filter_alt_off_rounded, size: 18, color: AppColors.danger),
        style: IconButton.styleFrom(
          backgroundColor: AppColors.danger.withValues(alpha: 0.1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }
}

/// Khung chứa chuẩn thống nhất cho Panel lọc nâng cao trên toàn hệ thống
/// (gồm tiêu đề, badge đếm nhóm điều kiện, nút "Đặt lại bộ lọc" và nút thu gọn).
class AdvancedFilterContainer extends StatelessWidget {
  final int activeCount;
  final VoidCallback onClose;
  final VoidCallback? onReset;
  final bool canReset;
  final Key? resetButtonKey;
  final Widget child;
  final String title;

  const AdvancedFilterContainer({
    super.key,
    required this.activeCount,
    required this.onClose,
    this.onReset,
    this.canReset = false,
    this.resetButtonKey,
    required this.child,
    this.title = 'Bộ lọc nâng cao',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final borderColor = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final resetEnabled = onReset != null && (canReset || activeCount > 0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.tune_rounded, size: 16, color: textSecondary),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                  if (activeCount > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.10),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$activeCount nhóm điều kiện',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onReset != null) ...[
                    OutlinedButton.icon(
                      key: resetButtonKey,
                      onPressed: resetEnabled ? onReset : null,
                      icon: Icon(
                        Icons.restart_alt_rounded,
                        size: 15,
                        color: resetEnabled
                            ? textPrimary
                            : textSecondary.withValues(alpha: 0.45),
                      ),
                      label: Text(
                        'Đặt lại bộ lọc',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: resetEnabled
                              ? textPrimary
                              : textSecondary.withValues(alpha: 0.45),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        side: BorderSide(color: borderColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  IconButton(
                    tooltip: 'Thu gọn bộ lọc',
                    visualDensity: VisualDensity.compact,
                    onPressed: onClose,
                    icon: Icon(
                      Icons.keyboard_arrow_up_rounded,
                      size: 20,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: borderColor, height: 1),
          ),
          child,
        ],
      ),
    );
  }
}

/// Chip chọn điều kiện chuẩn dùng trong các panel lọc
class AppFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final double fontSize;

  const AppFilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.fontSize = 11.5,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final borderColor = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: padding,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected
                ? AppColors.primary.withValues(alpha: isDark ? 0.60 : 0.50)
                : borderColor,
            width: isSelected ? 1.2 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected
                ? (isDark ? const Color(0xFF93C5FD) : AppColors.primary)
                : textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Khối lọc theo khoảng tiền (Min - Max) kèm danh sách chip mức giá chọn nhanh
class AmountRangeFilterSection extends StatelessWidget {
  final String title;
  final TextEditingController minAmountCtrl;
  final TextEditingController maxAmountCtrl;
  final double? minAmount;
  final double? maxAmount;
  final VoidCallback onAmountChanged;
  final VoidCallback onAmountSubmitted;
  final void Function(double? min, double? max) onPricePresetSelected;
  final List<AmountPresetOption> presets;

  static const List<AmountPresetOption> defaultPresets = [
    AmountPresetOption('Tất cả giá', null, null),
    AmountPresetOption('< 1 triệu', null, 1000000),
    AmountPresetOption('1tr - 5tr', 1000000, 5000000),
    AmountPresetOption('5tr - 20tr', 5000000, 20000000),
    AmountPresetOption('> 20 triệu', 20000000, null),
  ];

  const AmountRangeFilterSection({
    super.key,
    required this.title,
    required this.minAmountCtrl,
    required this.maxAmountCtrl,
    required this.minAmount,
    required this.maxAmount,
    required this.onAmountChanged,
    required this.onAmountSubmitted,
    required this.onPricePresetSelected,
    this.presets = defaultPresets,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final borderColor = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final inputBg = isDark ? AppColors.darkBackground : AppColors.lightCard;
    final activePresetIndex = presets.indexWhere(
      (preset) => minAmount == preset.min && maxAmount == preset.max,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: textPrimary),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildAmountInput(
                controller: minAmountCtrl,
                hintText: 'Từ giá (VNĐ)',
                inputBg: inputBg,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                borderColor: borderColor,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text('–', style: TextStyle(color: textSecondary, fontWeight: FontWeight.w600)),
            ),
            Expanded(
              child: _buildAmountInput(
                controller: maxAmountCtrl,
                hintText: 'Đến giá (VNĐ)',
                inputBg: inputBg,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                borderColor: borderColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AppToggleGroup<int>(
          value: activePresetIndex,
          isDark: isDark,
          compact: true,
          items: [
            for (int i = 0; i < presets.length; i++)
              AppToggleGroupItem<int>(
                value: i,
                label: presets[i].label,
              ),
          ],
          onChanged: (idx) {
            final preset = presets[idx];
            onPricePresetSelected(preset.min, preset.max);
          },
        ),
      ],
    );
  }

  Widget _buildAmountInput({
    required TextEditingController controller,
    required String hintText,
    required Color inputBg,
    required Color textPrimary,
    required Color textSecondary,
    required Color borderColor,
  }) {
    return SizedBox(
      height: 40,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [CurrencyInputFormatter()],
        style: TextStyle(fontSize: 13, color: textPrimary),
        onChanged: (_) => onAmountChanged(),
        onSubmitted: (_) => onAmountSubmitted(),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: inputBg,
          hintText: hintText,
          hintStyle: TextStyle(fontSize: 12.5, color: textSecondary),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            borderSide: BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            borderSide: BorderSide(color: borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
          ),
        ),
      ),
    );
  }
}

/// Dòng hiển thị khoảng ngày đang áp dụng kèm nút xóa nhanh
class SelectedDateRangeTag extends StatelessWidget {
  final DateTimeRange dateRange;
  final VoidCallback onClear;

  const SelectedDateRangeTag({
    super.key,
    required this.dateRange,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Row(
      children: [
        const Icon(Icons.event_available_rounded, size: 14, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(
          'Thời gian: ${dateFormat.format(dateRange.start)} - ${dateFormat.format(dateRange.end)}',
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: textPrimary),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: onClear,
          child: const Icon(Icons.close_rounded, size: 14, color: AppColors.danger),
        ),
      ],
    );
  }
}

