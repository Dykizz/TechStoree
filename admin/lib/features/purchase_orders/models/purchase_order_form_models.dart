import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Mô tả tùy chọn biến thể sản phẩm hiển thị trong danh sách gợi ý chọn hàng nhập kho.
class PurchaseOrderVariantOption {
  final int variantId;
  final int productId;
  final String productName;
  final String variantName;
  final String fullName;
  final double defaultPrice;
  final double costPrice;
  final double? lastImportPrice;
  final int stockQuantity;
  final String? imageUrl;
  final bool isActive;

  const PurchaseOrderVariantOption({
    required this.variantId,
    required this.productId,
    required this.productName,
    required this.variantName,
    required this.fullName,
    required this.defaultPrice,
    this.costPrice = 0,
    this.lastImportPrice,
    required this.stockQuantity,
    this.imageUrl,
    this.isActive = true,
  });

  /// Ưu tiên đơn giá nhập gần nhất, kế đến giá vốn hiện tại; không lấy giá bán niêm yết.
  double? get suggestedImportPrice {
    if (lastImportPrice != null && lastImportPrice! > 0) {
      return lastImportPrice;
    }
    if (costPrice > 0) {
      return costPrice;
    }
    return null;
  }
}

/// Trạng thái nhập liệu của một dòng biến thể trong form phiếu nhập hàng.
class POItemRowInput {
  final PurchaseOrderVariantOption selectedVariant;
  final TextEditingController importPriceCtrl;
  final TextEditingController quantityCtrl;

  POItemRowInput({
    required this.selectedVariant,
    double? importPrice,
    int quantity = 1,
  })  : importPriceCtrl = TextEditingController(
          text: (importPrice != null && importPrice > 0)
              ? NumberFormat('#,###', 'en_US').format(importPrice.toInt())
              : '',
        ),
        quantityCtrl = TextEditingController(
          text: quantity > 0 ? quantity.toString() : '1',
        );

  double get importPrice {
    final clean =
        importPriceCtrl.text.replaceAll(',', '').replaceAll('.', '').trim();
    return double.tryParse(clean) ?? 0;
  }

  /// Trả về `0` khi ô số lượng trống hoặc không hợp lệ để không âm thầm lưu thành `1`.
  int get quantity {
    final clean =
        quantityCtrl.text.replaceAll(',', '').replaceAll('.', '').trim();
    if (clean.isEmpty) return 0;
    return int.tryParse(clean) ?? 0;
  }

  double get totalPrice => importPrice * quantity;

  bool get hasImportPriceWarning =>
      selectedVariant.defaultPrice > 0 &&
      importPrice > 0 &&
      importPrice >= selectedVariant.defaultPrice;

  void dispose() {
    importPriceCtrl.dispose();
    quantityCtrl.dispose();
  }
}
