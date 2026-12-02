import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/advanced_filter_widgets.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toggle_group.dart';

/// Khung bộ lọc nâng cao (CollapsibleContent) cho màn hình Quản lý hóa đơn:
/// - Mở rộng mượt mà xuống ngay bên dưới thanh công cụ với AnimatedSize + AnimatedOpacity.
/// - Giữ nguyên điều kiện lọc khi đóng/mở khung.
/// - Khoảng giá hóa đơn (Input Min–Max) + Khoảng giá nhanh (`AppToggleGroup` Single Selection).
/// - Phương thức thanh toán (`AppToggleGroup` Single Selection).
/// - Badge đếm số nhóm điều kiện đang áp dụng + nút "Đặt lại bộ lọc".
class InvoiceFilterPanel extends StatelessWidget {
  final bool isOpen;
  final TextEditingController minAmountCtrl;
  final TextEditingController maxAmountCtrl;
  final double? minAmount;
  final double? maxAmount;
  final String selectedPaymentMethod;
  final DateTimeRange? selectedDateRange;
  final int advancedFilterCount;
  final bool hasActiveFilters;

  final VoidCallback onClose;
  final VoidCallback onResetFilters;
  final VoidCallback onAmountChanged;
  final VoidCallback onAmountSubmitted;
  final void Function(double? min, double? max) onPricePresetSelected;
  final ValueChanged<String> onPaymentMethodSelected;
  final VoidCallback onClearDateRange;

  const InvoiceFilterPanel({
    super.key,
    required this.isOpen,
    required this.minAmountCtrl,
    required this.maxAmountCtrl,
    required this.minAmount,
    required this.maxAmount,
    required this.selectedPaymentMethod,
    required this.selectedDateRange,
    required this.advancedFilterCount,
    required this.hasActiveFilters,
    required this.onClose,
    required this.onResetFilters,
    required this.onAmountChanged,
    required this.onAmountSubmitted,
    required this.onPricePresetSelected,
    required this.onPaymentMethodSelected,
    required this.onClearDateRange,
  });

  static const List<({String key, String label, double? min, double? max})>
      _pricePresets = [
    (key: 'ALL', label: 'Tất cả giá', min: null, max: null),
    (key: 'UNDER_1M', label: '< 1 triệu', min: null, max: 1000000),
    (key: '1M_5M', label: '1tr – 5tr', min: 1000000, max: 5000000),
    (key: '5M_20M', label: '5tr – 20tr', min: 5000000, max: 20000000),
    (key: 'OVER_20M', label: '> 20 triệu', min: 20000000, max: null),
  ];

  static const List<({String value, String label})> _paymentMethods = [
    (value: 'ALL', label: 'Tất cả'),
    (value: 'COD', label: 'COD (Tiền mặt)'),
    (value: 'BANK_TRANSFER', label: 'Chuyển khoản NH'),
  ];

  String get _activePricePresetKey {
    for (final preset in _pricePresets) {
      if (minAmount == preset.min && maxAmount == preset.max) {
        return preset.key;
      }
    }
    return '';
  }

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
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Container(
                    key: const ValueKey('invoice_advanced_filter_panel'),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                      border: Border.all(color: borderColor),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.22 : 0.04,
                          ),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header khung bộ lọc
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  size: 16,
                                  color: textSecondary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Bộ lọc nâng cao',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                ),
                                if (advancedFilterCount > 0) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(
                                        alpha: isDark ? 0.22 : 0.10,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '$advancedFilterCount nhóm điều kiện',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? AppColors.darkTextPrimary
                                            : AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                OutlinedButton.icon(
                                  key: const ValueKey('invoice_filter_reset_btn'),
                                  onPressed:
                                      hasActiveFilters ? onResetFilters : null,
                                  icon: Icon(
                                    Icons.restart_alt_rounded,
                                    size: 15,
                                    color: hasActiveFilters
                                        ? textPrimary
                                        : textSecondary.withValues(alpha: 0.45),
                                  ),
                                  label: Text(
                                    'Đặt lại bộ lọc',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      color: hasActiveFilters
                                          ? textPrimary
                                          : textSecondary.withValues(alpha: 0.45),
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 34),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    side: BorderSide(color: borderColor),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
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
                          child: Divider(height: 1, color: borderColor),
                        ),

                        // Nội dung bộ lọc (Responsive 2 cột -> 1 cột)
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth >= 720;
                            final priceSection = _buildPriceSection(
                              isDark: isDark,
                              borderColor: borderColor,
                              textPrimary: textPrimary,
                              textSecondary: textSecondary,
                            );
                            final paymentSection = _buildPaymentSection(
                              isDark: isDark,
                              textPrimary: textPrimary,
                            );

                            if (isWide) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 6, child: priceSection),
                                  const SizedBox(width: 24),
                                  Expanded(flex: 5, child: paymentSection),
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
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
  }

  Widget _buildPriceSection({
    required bool isDark,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final inputBg = isDark ? AppColors.darkBackground : AppColors.lightCard;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Khoảng giá hóa đơn (VNĐ)',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildAmountInput(
                key: const ValueKey('invoice_min_amount_input'),
                controller: minAmountCtrl,
                hintText: 'Từ giá (VNĐ)',
                inputBg: inputBg,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                '–',
                style: TextStyle(
                  color: textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: _buildAmountInput(
                key: const ValueKey('invoice_max_amount_input'),
                controller: maxAmountCtrl,
                hintText: 'Đến giá (VNĐ)',
                inputBg: inputBg,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AppToggleGroup<String>(
          key: const ValueKey('invoice_price_preset_toggle_group'),
          value: _activePricePresetKey,
          isDark: isDark,
          compact: true,
          items: _pricePresets
              .map(
                (preset) => AppToggleGroupItem<String>(
                  key: ValueKey('invoice_price_preset_${preset.key}'),
                  value: preset.key,
                  label: preset.label,
                ),
              )
              .toList(),
          onChanged: (key) {
            final preset = _pricePresets.firstWhere((p) => p.key == key);
            onPricePresetSelected(preset.min, preset.max);
          },
        ),
      ],
    );
  }

  Widget _buildPaymentSection({
    required bool isDark,
    required Color textPrimary,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
          key: const ValueKey('invoice_payment_method_toggle_group'),
          value: selectedPaymentMethod,
          isDark: isDark,
          compact: true,
          items: _paymentMethods
              .map(
                (method) => AppToggleGroupItem<String>(
                  key: ValueKey('invoice_payment_${method.value}'),
                  value: method.value,
                  label: method.label,
                ),
              )
              .toList(),
          onChanged: onPaymentMethodSelected,
        ),
        if (selectedDateRange != null) ...[
          const SizedBox(height: 12),
          SelectedDateRangeTag(
            dateRange: selectedDateRange!,
            onClear: onClearDateRange,
          ),
        ],
      ],
    );
  }

  Widget _buildAmountInput({
    required Key key,
    required TextEditingController controller,
    required String hintText,
    required Color inputBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return SizedBox(
      height: 40,
      child: TextField(
        key: key,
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
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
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
