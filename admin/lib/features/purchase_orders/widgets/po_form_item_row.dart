import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_text_field.dart';
import '../models/purchase_order_form_models.dart';

/// Ảnh thu nhỏ của biến thể sản phẩm dùng trong tìm kiếm và dòng mặt hàng nhập kho.
class PoVariantThumbnail extends StatelessWidget {
  final String? imageUrl;

  const PoVariantThumbnail({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: 36,
      height: 36,
      color: Colors.black12,
      child: const Icon(Icons.devices, size: 16),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: imageUrl != null && imageUrl!.isNotEmpty
          ? Image.network(
              imageUrl!,
              width: 36,
              height: 36,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => placeholder,
            )
          : placeholder,
    );
  }
}

/// Một dòng nhập liệu biến thể sản phẩm trong form tạo/sửa phiếu nhập hàng.
class PoFormItemRow extends StatelessWidget {
  final int index;
  final POItemRowInput row;
  final int maxQuantity;
  final NumberFormat currencyFormat;
  final bool isDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color borderColor;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  const PoFormItemRow({
    super.key,
    required this.index,
    required this.row,
    required this.maxQuantity,
    required this.currencyFormat,
    required this.isDark,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderColor,
    required this.onChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isInactive = !row.selectedVariant.isActive;
    final hasPriceWarning = row.hasImportPriceWarning;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isInactive
              ? AppColors.danger.withValues(alpha: 0.65)
              : (hasPriceWarning
                  ? AppColors.warning.withValues(alpha: 0.7)
                  : borderColor),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth < 680
                ? _buildNarrowLayout(isInactive)
                : _buildWideLayout(isInactive),
          ),
          _buildPriceFeedback(hasPriceWarning),
        ],
      ),
    );
  }

  Widget _buildWideLayout(bool isInactive) {
    return Row(
      children: [
        _buildIndexText(),
        const SizedBox(width: 8),
        PoVariantThumbnail(imageUrl: row.selectedVariant.imageUrl),
        const SizedBox(width: 10),
        Expanded(flex: 4, child: _buildVariantInfo(isInactive)),
        const SizedBox(width: 8),
        _buildStockBadge(),
        const SizedBox(width: 10),
        Expanded(flex: 3, child: _buildPriceField()),
        const SizedBox(width: 10),
        _buildQtyStepper(),
        const SizedBox(width: 10),
        SizedBox(width: 110, child: _buildTotalColumn()),
        const SizedBox(width: 6),
        _buildDeleteButton(),
      ],
    );
  }

  Widget _buildNarrowLayout(bool isInactive) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildIndexText(),
            const SizedBox(width: 8),
            PoVariantThumbnail(imageUrl: row.selectedVariant.imageUrl),
            const SizedBox(width: 10),
            Expanded(child: _buildVariantInfo(isInactive)),
            const SizedBox(width: 8),
            _buildStockBadge(),
            const SizedBox(width: 4),
            _buildDeleteButton(),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(flex: 3, child: _buildPriceField()),
            const SizedBox(width: 8),
            _buildQtyStepper(),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: _buildTotalColumn()),
          ],
        ),
      ],
    );
  }

  Widget _buildIndexText() => Text(
        '#${index + 1}',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 11,
          color: textSecondary,
        ),
      );

  Widget _buildVariantInfo(bool isInactive) {
    final v = row.selectedVariant;
    final priceSummary = v.defaultPrice > 0
        ? 'Giá bán: ${currencyFormat.format(v.defaultPrice)}'
            '${v.costPrice > 0 ? ' • Giá vốn HT: ${currencyFormat.format(v.costPrice)}' : ''}'
            '${(v.lastImportPrice ?? 0) > 0 ? ' • Nhập gần nhất: ${currencyFormat.format(v.lastImportPrice!)}' : ''}'
        : 'Giá vốn HT: ${v.costPrice > 0 ? currencyFormat.format(v.costPrice) : 'Chưa có'}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                v.fullName,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isInactive) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.4),
                  ),
                ),
                child: const Text(
                  'Ngưng KD',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.danger,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Text(
          priceSummary,
          style: TextStyle(fontSize: 11, color: textSecondary),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildStockBadge() {
    return Container(
      width: 76,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Tồn hiện tại',
            style: TextStyle(fontSize: 9.5, color: textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            '${row.selectedVariant.stockQuantity}',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceField() {
    return AppTextField(
      controller: row.importPriceCtrl,
      labelText: 'Đơn giá nhập (*)',
      hintText: 'VD: 15,000,000',
      keyboardType: TextInputType.number,
      inputFormatters: [CurrencyInputFormatter()],
      suffixIcon: Container(
        padding: const EdgeInsets.only(right: 8),
        alignment: Alignment.centerRight,
        width: 20,
        child: Text(
          '₫',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: textSecondary,
          ),
        ),
      ),
      onChanged: (_) => onChanged(),
    );
  }

  Widget _buildQtyStepper() {
    final canIncrement = row.quantity < maxQuantity;
    return SizedBox(
      width: 110,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.remove_circle_outline, size: 18),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            onPressed: row.quantity > 1
                ? () {
                    row.quantityCtrl.text = (row.quantity - 1).toString();
                    onChanged();
                  }
                : null,
          ),
          Expanded(
            child: AppTextField(
              controller: row.quantityCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              labelText: 'SL',
              onChanged: (_) => onChanged(),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.add_circle_outline,
              size: 18,
              color: canIncrement ? AppColors.primary : null,
            ),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            onPressed: canIncrement
                ? () {
                    final nextQty = (row.quantity + 1).clamp(1, maxQuantity);
                    row.quantityCtrl.text = nextQty.toString();
                    onChanged();
                  }
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildTotalColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Thành tiền',
          style: TextStyle(fontSize: 9.5, color: textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          currencyFormat.format(row.totalPrice),
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12,
            color: AppColors.primary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.right,
        ),
      ],
    );
  }

  Widget _buildDeleteButton() {
    return IconButton(
      icon: const Icon(
        Icons.delete_outline_rounded,
        color: AppColors.danger,
        size: 18,
      ),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      tooltip: 'Xóa khỏi phiếu',
      onPressed: onRemove,
    );
  }

  Widget _buildPriceFeedback(bool hasPriceWarning) {
    if (hasPriceWarning) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 14,
              color: AppColors.warning,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Cảnh báo: Giá nhập đang ≥ giá bán hiện tại (${currencyFormat.format(row.selectedVariant.defaultPrice)}), hãy kiểm tra lại.',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? const Color(0xFFFBBF24)
                      : const Color(0xFFB45309),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final showProfitHint =
        row.importPrice > 0 && row.selectedVariant.defaultPrice > 0;
    if (!showProfitHint) return const SizedBox.shrink();

    final unitMargin = row.selectedVariant.defaultPrice - row.importPrice;
    final marginPercent = (unitMargin / row.selectedVariant.defaultPrice) * 100;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        'Biên lãi gộp dự kiến theo giá bán hiện tại: +${currencyFormat.format(unitMargin)}/sp (${marginPercent.toStringAsFixed(1)}%)',
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.success,
        ),
      ),
    );
  }
}
