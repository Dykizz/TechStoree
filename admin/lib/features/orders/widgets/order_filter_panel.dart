import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/advanced_filter_widgets.dart';
import '../../../core/widgets/app_toggle_group.dart';

/// Panel lọc nâng cao thống nhất cho màn hình Quản lý đơn hàng (tự lọc tức thì + 1 nút "Đặt lại bộ lọc").
class OrderFilterPanel extends StatelessWidget {
  final TextEditingController minAmountCtrl;
  final TextEditingController maxAmountCtrl;
  final double? minAmount;
  final double? maxAmount;
  final String selectedPaymentStatus;
  final String selectedPaymentMethod;
  final DateTimeRange? selectedDateRange;
  final String selectedDatePreset;
  final int advancedFilterCount;
  final bool hasActiveFilters;

  final VoidCallback onClose;
  final VoidCallback onResetFilters;
  final VoidCallback onAmountChanged;
  final VoidCallback onAmountSubmitted;
  final void Function(double? min, double? max) onPricePresetSelected;
  final ValueChanged<String> onPaymentStatusSelected;
  final ValueChanged<String> onPaymentMethodSelected;
  final VoidCallback onClearDateRange;

  const OrderFilterPanel({
    super.key,
    required this.minAmountCtrl,
    required this.maxAmountCtrl,
    required this.minAmount,
    required this.maxAmount,
    required this.selectedPaymentStatus,
    required this.selectedPaymentMethod,
    required this.selectedDateRange,
    required this.selectedDatePreset,
    required this.advancedFilterCount,
    this.hasActiveFilters = false,
    required this.onClose,
    required this.onResetFilters,
    required this.onAmountChanged,
    required this.onAmountSubmitted,
    required this.onPricePresetSelected,
    required this.onPaymentStatusSelected,
    required this.onPaymentMethodSelected,
    required this.onClearDateRange,
  });

  static const List<Map<String, String>> _paymentStatuses = [
    {'label': 'Tất cả', 'value': 'ALL'},
    {'label': 'PENDING - Chờ TT', 'value': 'PENDING'},
    {'label': 'PAID - Đã thanh toán', 'value': 'PAID'},
    {'label': 'FAILED - Thất bại', 'value': 'FAILED'},
    {'label': 'REFUNDED - Hoàn tiền', 'value': 'REFUNDED'},
  ];

  static const List<Map<String, String>> _paymentMethods = [
    {'label': 'Tất cả', 'value': 'ALL'},
    {'label': 'COD (Khi nhận hàng)', 'value': 'COD'},
    {'label': 'Chuyển khoản NH', 'value': 'BANK_TRANSFER'},
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    final priceSection = AmountRangeFilterSection(
      title: 'Khoảng tiền đơn hàng (VNĐ)',
      minAmountCtrl: minAmountCtrl,
      maxAmountCtrl: maxAmountCtrl,
      minAmount: minAmount,
      maxAmount: maxAmount,
      onAmountChanged: onAmountChanged,
      onAmountSubmitted: onAmountSubmitted,
      onPricePresetSelected: onPricePresetSelected,
    );

    final paymentSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Trạng thái thanh toán',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        AppToggleGroup<String>(
          value: selectedPaymentStatus,
          isDark: isDark,
          compact: true,
          items: _paymentStatuses.map((item) {
            final value = item['value']!;
            final accent = switch (value) {
              'PENDING' => AppColors.warning,
              'PAID' => AppColors.success,
              'FAILED' => AppColors.danger,
              'REFUNDED' => AppColors.secondary,
              _ => AppColors.primary,
            };
            return AppToggleGroupItem<String>(
              value: value,
              label: item['label']!,
              accentColor: accent,
            );
          }).toList(),
          onChanged: onPaymentStatusSelected,
        ),
        const SizedBox(height: 12),
        Text(
          'Phương thức thanh toán',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        AppToggleGroup<String>(
          value: selectedPaymentMethod,
          isDark: isDark,
          compact: true,
          items: _paymentMethods.map((item) {
            return AppToggleGroupItem<String>(
              value: item['value']!,
              label: item['label']!,
              accentColor: AppColors.primary,
            );
          }).toList(),
          onChanged: onPaymentMethodSelected,
        ),
        if (selectedDateRange != null && selectedDatePreset == 'CUSTOM') ...[
          const SizedBox(height: 12),
          SelectedDateRangeTag(
            dateRange: selectedDateRange!,
            onClear: onClearDateRange,
          ),
        ],
      ],
    );

    return AdvancedFilterContainer(
      title: 'Bộ lọc nâng cao',
      activeCount: advancedFilterCount,
      canReset: hasActiveFilters,
      onReset: onResetFilters,
      onClose: onClose,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 720) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: priceSection),
                const SizedBox(width: 24),
                Expanded(flex: 6, child: paymentSection),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              priceSection,
              const SizedBox(height: 16),
              paymentSection,
            ],
          );
        },
      ),
    );
  }
}
