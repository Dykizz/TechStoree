import 'package:flutter/material.dart';
import 'app_select.dart';

/// Dropdown chuẩn của ứng dụng Admin — ủy quyền sang [AppSelect] (Pill trigger + Popover menu)
/// và giữ 100% tương thích ngược với chữ ký `DropdownMenuItem<T>` hiện có trên toàn hệ thống.
class AppDropdown<T> extends StatelessWidget {
  final T? value;
  final String? labelText;
  final String? groupLabel;
  final String? placeholder;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final double? height;
  final bool isPill;

  const AppDropdown({
    super.key,
    required this.value,
    this.labelText,
    this.groupLabel,
    this.placeholder,
    required this.items,
    required this.onChanged,
    this.height,
    this.isPill = true,
  });

  @override
  Widget build(BuildContext context) {
    final hasMatch = items.any((item) => item.value == value);
    final effectiveValue = hasMatch ? value : null;

    final options = items.map((item) {
      final child = item.child;
      final label = child is Text ? (child.data ?? '') : '';
      return AppSelectOption<T?>(
        value: item.value,
        label: label,
        child: child is Text ? null : child,
        enabled: item.enabled,
      );
    }).toList();

    return AppSelect<T?>(
      value: effectiveValue,
      options: options,
      groupLabel: groupLabel ?? labelText,
      placeholder: placeholder ?? labelText,
      height: height ?? 40.0,
      isPill: isPill,
      onChanged: onChanged,
    );
  }
}
