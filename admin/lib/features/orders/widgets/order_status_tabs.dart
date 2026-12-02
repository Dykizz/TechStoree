import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/constants/order_status.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/app_toggle_group.dart';

/// Thanh Toggle Group lọc trạng thái đơn hàng kèm bộ đếm số lượng theo thời gian thực
class OrderStatusTabs extends StatelessWidget {
  final List<Map<String, String>> tabs;
  final String selectedStatus;
  final Map<String, int> statusCounts;
  final ValueChanged<String> onStatusSelected;

  const OrderStatusTabs({
    super.key,
    required this.tabs,
    required this.selectedStatus,
    required this.statusCounts,
    required this.onStatusSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space12),
      child: AppToggleGroup<String>(
        value: selectedStatus,
        isDark: isDark,
        items: tabs.map((tab) {
          final key = tab['key']!;
          final label = tab['label']!;
          return AppToggleGroupItem<String>(
            value: key,
            label: label,
            count: statusCounts[key] ?? 0,
            accentColor: OrderStatusCatalog.accentColorOf(key),
          );
        }).toList(),
        onChanged: onStatusSelected,
      ),
    );
  }
}
