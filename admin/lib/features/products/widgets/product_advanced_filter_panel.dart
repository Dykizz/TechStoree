import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/utils/amount_helper.dart';
import '../../../core/widgets/app_text_field.dart';

/// Bảng bộ lọc nâng cao cho danh sách sản phẩm (Khoảng giá & Khuyến mãi).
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
  final VoidCallback onApply;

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
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 12),
          Divider(color: borderColor, height: 1),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: _buildPriceRangeColumn()),
              const SizedBox(width: 24),
              Expanded(flex: 5, child: _buildPromotionColumn()),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: borderColor, height: 1),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: Listenable.merge([minPriceCtrl, maxPriceCtrl]),
            builder: (context, _) => _buildFooter(isInvalidRange: _isRangeInvalid),
          ),
        ],
      ),
    );
  }

  bool get _isRangeInvalid {
    final parsedMin = AmountHelper.parseAmount(minPriceCtrl.text);
    final parsedMax = AmountHelper.parseAmount(maxPriceCtrl.text);
    return parsedMin != null && parsedMax != null && parsedMin > parsedMax;
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(
                Icons.tune_rounded,
                size: 15,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Bộ lọc sản phẩm',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: textPrimary,
              ),
            ),
            if (activeFilterCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$activeFilterCount điều kiện đang áp dụng',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
        InkWell(
          onTap: onClose,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(Icons.close_rounded, size: 18, color: textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _buildPriceRangeColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Khoảng giá sản phẩm (VNĐ)',
          style: TextStyle(
            fontSize: 12,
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
                        'Từ giá ₫',
                        isInvalid: invalid,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        '—',
                        style: TextStyle(
                          color: textSecondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _buildPriceInput(
                        maxPriceCtrl,
                        'Đến giá ₫',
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
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _buildFilterChip(
              label: 'Tất cả giá',
              isSelected: minPrice == null && maxPrice == null,
              onTap: () => onApplyPricePreset(null, null),
            ),
            _buildFilterChip(
              label: '< 2 triệu',
              isSelected: minPrice == null && maxPrice == 2000000,
              onTap: () => onApplyPricePreset(null, 2000000),
            ),
            _buildFilterChip(
              label: '2tr - 5tr',
              isSelected: minPrice == 2000000 && maxPrice == 5000000,
              onTap: () => onApplyPricePreset(2000000, 5000000),
            ),
            _buildFilterChip(
              label: '5tr - 10tr',
              isSelected: minPrice == 5000000 && maxPrice == 10000000,
              onTap: () => onApplyPricePreset(5000000, 10000000),
            ),
            _buildFilterChip(
              label: '> 10 triệu',
              isSelected: minPrice == 10000000 && maxPrice == null,
              onTap: () => onApplyPricePreset(10000000, null),
            ),
          ],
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
    return SizedBox(
      height: 38,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [CurrencyInputFormatter()],
        style: TextStyle(fontSize: 12.5, color: textPrimary),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(fontSize: 12, color: textSecondary),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: activeBorderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: activeBorderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(
              color: isInvalid ? AppColors.danger : AppColors.primary,
              width: 1.5,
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
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _buildFilterChip(
              label: 'Tất cả',
              isSelected: selectedPromotionFilter == 'ALL',
              onTap: () => onPromotionChanged('ALL'),
            ),
            _buildFilterChip(
              label: 'Đang có khuyến mãi',
              isSelected: selectedPromotionFilter == 'PROMOTION',
              onTap: () => onPromotionChanged('PROMOTION'),
            ),
            _buildFilterChip(
              label: 'Không có khuyến mãi',
              isSelected: selectedPromotionFilter == 'NO_PROMOTION',
              onTap: () => onPromotionChanged('NO_PROMOTION'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.15)
              : (isDark ? AppColors.darkBackground : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isSelected ? AppColors.primary : borderColor,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? AppColors.primary : textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildFooter({bool isInvalidRange = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: onReset,
          child: Text(
            'Xóa điều kiện lọc',
            style: TextStyle(color: textSecondary, fontSize: 12),
          ),
        ),
        const SizedBox(width: 10),
        ElevatedButton.icon(
          onPressed: isInvalidRange ? null : onApply,
          icon: const Icon(Icons.check_rounded, size: 16),
          label: const Text(
            'Áp dụng bộ lọc',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
      ],
    );
  }
}
