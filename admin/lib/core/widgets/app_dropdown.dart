import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../providers/theme_provider.dart';

class AppDropdown<T> extends StatelessWidget {
  final T? value;
  final String? labelText;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final double? height;

  const AppDropdown({
    super.key,
    required this.value,
    this.labelText,
    required this.items,
    required this.onChanged,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final backgroundColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final effectiveValue = items.any((item) => item.value == value) ? value : null;
    if (height != null && labelText == null) {
      return Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: borderColor),
        ),
        child: DropdownButtonFormField<T>(
          key: ValueKey(value),
          isExpanded: true,
          initialValue: effectiveValue,
          dropdownColor: backgroundColor,
          icon: Icon(Icons.arrow_drop_down, size: 20, color: textSecondary),
          style: TextStyle(color: textPrimary, fontSize: 13),
          decoration: const InputDecoration(
            isDense: true,
            isCollapsed: true,
            contentPadding: EdgeInsets.zero,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
          items: items,
          onChanged: onChanged,
        ),
      );
    }

    final boxHeight = height ?? 44.0;
    return SizedBox(
      height: boxHeight,
      child: DropdownButtonFormField<T>(
        key: ValueKey(value),
        isExpanded: true,
        initialValue: effectiveValue,
        dropdownColor: backgroundColor,
        icon: Icon(Icons.arrow_drop_down, size: 20, color: textSecondary),
        style: TextStyle(color: textPrimary, fontSize: 13),
        decoration: InputDecoration(
          isDense: true,
          labelText: labelText,
          labelStyle: TextStyle(color: textSecondary, fontSize: 13),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          filled: true,
          fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFFFFFFF),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: borderColor)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: borderColor)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: AppColors.primary)),
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }
}
