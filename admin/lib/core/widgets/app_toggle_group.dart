import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Một lựa chọn trong [AppToggleGroup].
class AppToggleGroupItem<T> {
  final T value;
  final String label;
  final int? count;
  final Color? accentColor;
  final Key? key;

  const AppToggleGroupItem({
    required this.value,
    required this.label,
    this.count,
    this.accentColor,
    this.key,
  });
}

/// Component Toggle Group (Single Selection) theo Pill Style có viền (`rounded-full`).
///
/// - Chỉ cho phép chọn 1 mục tại một thời điểm.
/// - Không cho phép bỏ chọn toàn bộ: click lại mục đang active sẽ giữ nguyên trạng thái.
/// - Không có đường viền hay màu nền bao quanh toàn bộ group.
/// - Hỗ trợ [AppToggleGroupItem.accentColor] để đồng bộ màu nền, màu viền, chữ và badge
///   theo từng label (mặc định dùng [AppColors.primary]).
/// - Hỗ trợ hover, transition mượt, responsive ([Wrap]) và Dark Mode.
class AppToggleGroup<T> extends StatelessWidget {
  final T value;
  final List<AppToggleGroupItem<T>> items;
  final ValueChanged<T> onChanged;
  final bool isDark;
  final double spacing;
  final double runSpacing;
  final bool compact;

  const AppToggleGroup({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.isDark,
    this.spacing = 6,
    this.runSpacing = 6,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: spacing,
      runSpacing: runSpacing,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: items
          .map(
            (item) => _AppToggleGroupPill<T>(
              key: item.key,
              item: item,
              isSelected: item.value == value,
              isDark: isDark,
              compact: compact,
              onTap: () {
                // Single selection không cho phép bỏ chọn: click lại mục đang active giữ nguyên trạng thái
                if (item.value == value) return;
                onChanged(item.value);
              },
            ),
          )
          .toList(),
    );
  }
}

class _AppToggleGroupPill<T> extends StatefulWidget {
  final AppToggleGroupItem<T> item;
  final bool isSelected;
  final bool isDark;
  final bool compact;
  final VoidCallback onTap;

  const _AppToggleGroupPill({
    super.key,
    required this.item,
    required this.isSelected,
    required this.isDark,
    required this.compact,
    required this.onTap,
  });

  @override
  State<_AppToggleGroupPill<T>> createState() => _AppToggleGroupPillState<T>();
}

class _AppToggleGroupPillState<T> extends State<_AppToggleGroupPill<T>> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isSelected = widget.isSelected;
    final compact = widget.compact;
    final accent = widget.item.accentColor ?? AppColors.primary;

    // Màu nền đồng bộ với label (accentColor)
    final Color activeBg = accent.withValues(alpha: isDark ? 0.22 : 0.12);
    final Color hoverBg = accent.withValues(alpha: isDark ? 0.10 : 0.06);
    final Color backgroundColor = isSelected
        ? activeBg
        : (_isHovered ? hoverBg : Colors.transparent);

    // Màu chữ đồng bộ với label
    final Color activeTextColor = isDark
        ? (accent == AppColors.primary ? const Color(0xFF93C5FD) : Colors.white)
        : accent;
    final Color mutedTextColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final Color hoverTextColor =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final Color textColor = isSelected
        ? activeTextColor
        : (_isHovered ? hoverTextColor : mutedTextColor);

    // Màu badge số lượng đồng bộ với label
    final Color badgeBg = isSelected
        ? accent.withValues(alpha: isDark ? 0.32 : 0.16)
        : (isDark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFFE2E8F0).withValues(alpha: 0.65));
    final Color badgeTextColor = isSelected
        ? (isDark ? Colors.white : accent)
        : mutedTextColor;

    // Màu viền đồng bộ với label
    final Color borderColor = isSelected
        ? accent.withValues(alpha: isDark ? 0.60 : 0.50)
        : (_isHovered
            ? accent.withValues(alpha: isDark ? 0.35 : 0.30)
            : (isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder));

    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      label: widget.item.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            padding: compact
                ? const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5)
                : const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: borderColor,
                width: isSelected ? 1.2 : 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontSize: compact ? 12 : 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: textColor,
                    height: 1.2,
                  ),
                  child: Text(widget.item.label),
                ),
                if (widget.item.count != null) ...[
                  SizedBox(width: compact ? 5 : 7),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOutCubic,
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 6 : 7,
                      vertical: compact ? 1.5 : 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${widget.item.count}',
                      style: TextStyle(
                        fontSize: compact ? 10.5 : 11.5,
                        fontWeight: FontWeight.w600,
                        color: badgeTextColor,
                        height: 1.1,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
