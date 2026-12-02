import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/utils/amount_helper.dart';
import '../../../core/widgets/advanced_filter_widgets.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toggle_group.dart';

/// Bảng bộ lọc nâng cao thống nhất cho danh sách sản phẩm (tự lọc tức thì + 1 nút "Đặt lại bộ lọc").
class ProductAdvancedFilterPanel extends StatelessWidget {
  final bool isDark;
  final Color cardBg;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;
  final int activeFilterCount;
  final TextEditingController minPriceCtrl;
  final TextEditingController maxPriceCtrl;
  final double? minPrice;
  final double? maxPrice;
  final String selectedPromotionFilter;
  final VoidCallback onClose;
  final void Function(double? min, double? max) onApplyPricePreset;
  final ValueChanged<String> onPromotionChanged;
  final VoidCallback onReset;
  final VoidCallback onPriceInputChanged;

  const ProductAdvancedFilterPanel({
    super.key,
    required this.isDark,
    required this.cardBg,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.activeFilterCount,
    required this.minPriceCtrl,
    required this.maxPriceCtrl,
    required this.minPrice,
    required this.maxPrice,
    required this.selectedPromotionFilter,
    required this.onClose,
    required this.onApplyPricePreset,
    required this.onPromotionChanged,
    required this.onReset,
    required this.onPriceInputChanged,
  });

  static const List<AmountPresetOption> _pricePresets = [
    AmountPresetOption('Tất cả giá', null, null),
    AmountPresetOption('< 2 triệu', null, 2000000),
    AmountPresetOption('2tr – 5tr', 2000000, 5000000),
    AmountPresetOption('5tr – 10tr', 5000000, 10000000),
    AmountPresetOption('> 10 triệu', 10000000, null),
  ];

  bool get _isRangeInvalid {
    final parsedMin = AmountHelper.parseAmount(minPriceCtrl.text);
    final parsedMax = AmountHelper.parseAmount(maxPriceCtrl.text);
    return parsedMin != null && parsedMax != null && parsedMin > parsedMax;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([minPriceCtrl, maxPriceCtrl]),
      builder: (context, _) {
        return AdvancedFilterContainer(
          title: 'Bộ lọc nâng cao',
          activeCount: activeFilterCount,
          canReset: activeFilterCount > 0 ||
              minPriceCtrl.text.trim().isNotEmpty ||
              maxPriceCtrl.text.trim().isNotEmpty,
          resetButtonKey: const ValueKey('product_filter_reset_btn'),
          onReset: onReset,
          onClose: onClose,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 720;
              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: _buildPriceRangeColumn()),
                    const SizedBox(width: 24),
                    Expanded(flex: 5, child: _buildPromotionColumn()),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPriceRangeColumn(),
                  const SizedBox(height: 16),
                  _buildPromotionColumn(),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildPriceRangeColumn() {
    final activePresetIndex = _pricePresets.indexWhere(
      (preset) => minPrice == preset.min && maxPrice == preset.max,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Khoảng giá sản phẩm (VNĐ)',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        AnimatedBuilder(
          animation: Listenable.merge([minPriceCtrl, maxPriceCtrl]),
          builder: (context, _) {
            final invalid = _isRangeInvalid;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildPriceInput(
                        minPriceCtrl,
                        'Từ giá (VNĐ)',
                        isInvalid: invalid,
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
                      child: _buildPriceInput(
                        maxPriceCtrl,
                        'Đến giá (VNĐ)',
                        isInvalid: invalid,
                      ),
                    ),
                  ],
                ),
                if (invalid) ...[
                  const SizedBox(height: 6),
                  const Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 14,
                        color: AppColors.danger,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Giá từ không được lớn hơn giá đến',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        AppToggleGroup<int>(
          value: activePresetIndex,
          isDark: isDark,
          compact: true,
          items: [
            for (int i = 0; i < _pricePresets.length; i++)
              AppToggleGroupItem<int>(
                value: i,
                label: _pricePresets[i].label,
              ),
          ],
          onChanged: (idx) {
            final preset = _pricePresets[idx];
            onApplyPricePreset(preset.min, preset.max);
          },
        ),
      ],
    );
  }

  Widget _buildPriceInput(
    TextEditingController controller,
    String hint, {
    bool isInvalid = false,
  }) {
    final activeBorderColor = isInvalid ? AppColors.danger : borderColor;
    final inputBg = isDark ? AppColors.darkBackground : AppColors.lightCard;
    return SizedBox(
      height: 40,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [CurrencyInputFormatter()],
        style: TextStyle(fontSize: 13, color: textPrimary),
        onChanged: (_) => onPriceInputChanged(),
        onSubmitted: (_) => onPriceInputChanged(),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: inputBg,
          hintText: hint,
          hintStyle: TextStyle(fontSize: 12.5, color: textSecondary),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            borderSide: BorderSide(color: activeBorderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            borderSide: BorderSide(color: activeBorderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            borderSide: BorderSide(
              color: isInvalid ? AppColors.danger : AppColors.primary,
              width: 1.4,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPromotionColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Chương trình khuyến mãi',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        AppToggleGroup<String>(
          value: selectedPromotionFilter,
          isDark: isDark,
          compact: true,
          items: [
            const AppToggleGroupItem<String>(
              key: ValueKey('product_promo_filter_ALL'),
              value: 'ALL',
              label: 'Tất cả',
              accentColor: AppColors.primary,
            ),
            const AppToggleGroupItem<String>(
              key: ValueKey('product_promo_filter_PROMOTION'),
              value: 'PROMOTION',
              label: 'Đang khuyến mãi',
              accentColor: AppColors.danger,
            ),
            AppToggleGroupItem<String>(
              key: const ValueKey('product_promo_filter_NO_PROMOTION'),
              value: 'NO_PROMOTION',
              label: 'Không khuyến mãi',
              accentColor:
                  isDark ? AppColors.darkTextSecondary : AppColors.secondary,
            ),
          ],
          onChanged: onPromotionChanged,
        ),
      ],
    );
  }
}
