import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_text_field.dart';
import '../models/purchase_order_form_models.dart';
import 'po_form_item_row.dart';

/// Ô tìm kiếm biến thể sản phẩm kèm danh sách gợi ý để thêm vào phiếu nhập hàng.
class PoVariantSearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String searchQuery;
  final bool showDropdown;
  final List<PurchaseOrderVariantOption> matchingVariants;
  final Map<int, int> addedQuantitiesByVariantId;
  final NumberFormat currencyFormat;
  final bool isDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color borderColor;
  final VoidCallback onClear;
  final VoidCallback onCloseDropdown;
  final ValueChanged<PurchaseOrderVariantOption> onSelectVariant;

  const PoVariantSearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.searchQuery,
    required this.showDropdown,
    required this.matchingVariants,
    required this.addedQuantitiesByVariantId,
    required this.currencyFormat,
    required this.isDark,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderColor,
    required this.onClear,
    required this.onCloseDropdown,
    required this.onSelectVariant,
  });

  @override
  Widget build(BuildContext context) {
    return TapRegion(
      onTapOutside: (_) {
        if (showDropdown) onCloseDropdown();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tìm kiếm sản phẩm & biến thể để thêm vào phiếu nhập (*)',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          AppTextField(
            controller: controller,
            focusNode: focusNode,
            labelText: 'Tìm kiếm sản phẩm hoặc biến thể...',
            hintText:
                'Gõ tên sản phẩm, biến thể (ASUS, Sony, RAM, Màu...), mã ID...',
            prefixIcon: Icons.search_rounded,
            suffixIcon: searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 16),
                    onPressed: onClear,
                  )
                : null,
          ),
          if (showDropdown && searchQuery.isNotEmpty) _buildDropdownContainer(),
        ],
      ),
    );
  }

  Widget _buildDropdownContainer() {
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      constraints: const BoxConstraints(maxHeight: 230),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: matchingVariants.isEmpty
          ? _buildEmptySuggestions()
          : _buildSuggestionsList(),
    );
  }

  Widget _buildEmptySuggestions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 16, color: textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Không tìm thấy biến thể sản phẩm khớp với "$searchQuery"',
              style: TextStyle(
                fontSize: 12,
                color: textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionsList() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(7)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Gợi ý sản phẩm & biến thể (${matchingVariants.length}):',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                  color: textPrimary,
                ),
              ),
              InkWell(
                onTap: onCloseDropdown,
                child: Icon(Icons.close, size: 14, color: textSecondary),
              ),
            ],
          ),
        ),
        Flexible(
          child: Material(
            type: MaterialType.transparency,
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: matchingVariants.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                color: borderColor.withValues(alpha: 0.5),
              ),
              itemBuilder: (ctx, idx) =>
                  _buildSuggestionTile(matchingVariants[idx]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuggestionTile(PurchaseOrderVariantOption item) {
    final addedQty = addedQuantitiesByVariantId[item.variantId];

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      leading: PoVariantThumbnail(imageUrl: item.imageUrl),
      title: Text(
        item.fullName,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
      ),
      subtitle: Wrap(
        spacing: 8,
        children: [
          Text(
            'Giá bán: ${currencyFormat.format(item.defaultPrice)}',
            style: TextStyle(fontSize: 11, color: textSecondary),
          ),
          if (item.lastImportPrice != null && item.lastImportPrice! > 0)
            Text(
              '| Nhập gần nhất: ${currencyFormat.format(item.lastImportPrice!)}',
              style: TextStyle(fontSize: 11, color: textSecondary),
            )
          else if (item.costPrice > 0)
            Text(
              '| Giá vốn: ${currencyFormat.format(item.costPrice)}',
              style: TextStyle(fontSize: 11, color: textSecondary),
            ),
          Text(
            '| Tồn kho hiện tại: ${item.stockQuantity}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
      trailing: addedQty != null
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Chip(
                  label: Text(
                    'Đã thêm ($addedQty)',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.success,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  backgroundColor: AppColors.success.withValues(alpha: 0.12),
                  side: BorderSide.none,
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(
                    Icons.check_circle_rounded,
                    size: 13,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(
                    Icons.add_circle,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  tooltip: 'Thêm +1 số lượng',
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 26, minHeight: 26),
                  onPressed: () => onSelectVariant(item),
                ),
              ],
            )
          : ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                visualDensity: VisualDensity.compact,
                elevation: 0,
              ),
              icon: const Icon(Icons.add_rounded, size: 13),
              label:
                  const Text('Thêm vào phiếu', style: TextStyle(fontSize: 11)),
              onPressed: () => onSelectVariant(item),
            ),
      onTap: () => onSelectVariant(item),
    );
  }
}
