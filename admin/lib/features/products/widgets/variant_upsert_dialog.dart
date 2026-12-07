import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/models/product.dart';
import '../../../core/models/promotion.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';

/// Hộp thoại thêm mới hoặc chỉnh sửa một biến thể sản phẩm.
class VariantUpsertDialog extends StatefulWidget {
  final Product product;
  final ProductVariant? existingVariant;
  final List<Promotion> availablePromos;
  final int initialPromoId;
  final ApiService apiService;
  final String? token;
  final VoidCallback onSaved;
  final VoidCallback? onCreatePoRequested;

  const VariantUpsertDialog({
    super.key,
    required this.product,
    this.existingVariant,
    required this.availablePromos,
    required this.initialPromoId,
    required this.apiService,
    required this.token,
    required this.onSaved,
    this.onCreatePoRequested,
  });

  @override
  State<VariantUpsertDialog> createState() => _VariantUpsertDialogState();
}

class _VariantUpsertDialogState extends State<VariantUpsertDialog> {
  static final _currencyFormat = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: '₫',
    decimalDigits: 0,
  );
  static const List<String> _standardPresets = [
    'Màu sắc',
    'Dung lượng',
    'RAM',
    'Ổ cứng SSD',
    'Màn hình',
    'Switch',
    'Kết nối',
  ];

  late final TextEditingController _priceCtrl;
  late final TextEditingController _imageCtrl;
  late final TextEditingController _newAttrCtrl;
  late final List<String> _attributeNames;
  final Map<String, TextEditingController> _attrControllers = {};

  late int _selectedPromoId;
  late bool _isActive;
  bool _isUploadingImage = false;
  bool _isSaving = false;

  bool get _isEditing => widget.existingVariant != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingVariant;
    _selectedPromoId = widget.initialPromoId;
    _isActive = existing?.isActive ?? true;

    _priceCtrl = TextEditingController(
      text: existing != null
          ? NumberFormat('#,###', 'en_US').format(existing.price.toInt())
          : '',
    );
    _imageCtrl = TextEditingController(text: existing?.imageUrl ?? '');
    _newAttrCtrl = TextEditingController();

    _attributeNames = _resolveAttributeNames(existing);
    for (final name in _attributeNames) {
      final initialVal = (existing != null && existing.attributes.containsKey(name))
          ? existing.attributes[name]!
          : '';
      _attrControllers[name] = TextEditingController(text: initialVal);
    }
  }

  List<String> _resolveAttributeNames(ProductVariant? existing) {
    final attrSet = <String>{
      ...widget.product.variantAttributes,
      if (existing != null) ...existing.attributes.keys,
    };
    if (attrSet.isEmpty) {
      for (final v in widget.product.variants) {
        attrSet.addAll(v.attributes.keys);
      }
    }
    if (attrSet.isEmpty) {
      attrSet.addAll(['Màu sắc', 'Dung lượng']);
    }
    return attrSet.toList();
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _imageCtrl.dispose();
    _newAttrCtrl.dispose();
    for (final ctrl in _attrControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Promotion? get _selectedPromo {
    if (_selectedPromoId <= 0) return null;
    for (final p in widget.availablePromos) {
      if (p.promotionId == _selectedPromoId) return p;
    }
    return null;
  }

  double get _currentPrice {
    final raw = _priceCtrl.text.replaceAll(RegExp(r'[^\d]'), '');
    return double.tryParse(raw) ?? 0.0;
  }

  (double discountAmt, double promoPrice) _computePromoPricing(
    Promotion? promo,
    double price,
  ) {
    if (promo == null || price <= 0) return (0.0, price);
    final rawDiscount = promo.isPercentage
        ? (price * (promo.discountValue / 100)).roundToDouble()
        : promo.discountValue;
    final discountAmt = rawDiscount.clamp(0.0, price);
    return (discountAmt, math.max(0.0, price - discountAmt));
  }

  void _addAttribute(String rawName) {
    final name = rawName.trim();
    if (name.isEmpty ||
        _attributeNames.any((n) => n.toLowerCase() == name.toLowerCase())) {
      return;
    }
    setState(() {
      _attributeNames.add(name);
      _attrControllers[name] = TextEditingController();
      _newAttrCtrl.clear();
    });
  }

  void _removeAttribute(String name) {
    if (_attributeNames.length <= 1) return;
    setState(() {
      _attributeNames.remove(name);
      _attrControllers[name]?.dispose();
      _attrControllers.remove(name);
    });
  }

  Future<void> _pickAndUploadImage() async {
    if (_isUploadingImage) return;
    try {
      final file = await FilePicker.pickFile(type: FileType.image);
      if (file == null || !mounted) return;

      setState(() => _isUploadingImage = true);
      final bytes = await file.readAsBytes();
      final result = await CloudinaryService.uploadImage(
        bytes: bytes,
        fileName: file.name,
        backendBaseUrl: widget.apiService.baseUrl,
        token: widget.token,
        folder: CloudinaryService.variantsFolder,
      );
      if (!mounted) return;
      if (result.isSuccess) {
        setState(() => _imageCtrl.text = result.url!);
        AppToast.success(context, 'Đã tải ảnh biến thể thành công!');
      } else {
        AppToast.error(
          context,
          result.errorMessage ?? 'Không thể tải ảnh biến thể.',
        );
      }
    } catch (e) {
      if (mounted) AppToast.error(context, 'Lỗi tải ảnh: $e');
    } finally {
      if (mounted && _isUploadingImage) {
        setState(() => _isUploadingImage = false);
      }
    }
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;

    final priceVal = _currentPrice;
    if (priceVal <= 0) {
      AppToast.warning(context, 'Vui lòng nhập giá bán hợp lệ cho biến thể!');
      return;
    }

    final finalAttrs = <String, String>{};
    for (final attr in _attributeNames) {
      final val = _attrControllers[attr]?.text.trim() ?? '';
      if (val.isEmpty) {
        AppToast.warning(context, 'Vui lòng nhập thông số "$attr"!');
        return;
      }
      finalAttrs[attr] = val;
    }

    final currentSig = ProductVariant.attributeSignature(finalAttrs);
    for (final v in widget.product.variants) {
      if (_isEditing && v.variantId == widget.existingVariant!.variantId) {
        continue;
      }
      final otherAttrs = <String, String>{
        for (final attr in _attributeNames) attr: v.attributes[attr] ?? '',
      };
      if (currentSig == ProductVariant.attributeSignature(otherAttrs)) {
        AppToast.warning(
          context,
          'Bộ thông số này đã trùng với một biến thể khác của sản phẩm!',
        );
        return;
      }
    }

    final productToSave = _buildProductPayload(priceVal, finalAttrs);
    setState(() => _isSaving = true);

    try {
      final res = await widget.apiService.updateProduct(
        productToSave,
        token: widget.token,
      );

      if (res.success && _selectedPromoId != widget.initialPromoId) {
        await _syncVariantPromotion(currentSig);
      }

      if (!mounted) return;
      setState(() => _isSaving = false);

      if (res.success) {
        Navigator.pop(context);
        AppToast.success(
          context,
          res.message.isNotEmpty ? res.message : 'Thao tác thành công!',
        );
        widget.onSaved();
      } else {
        AppToast.error(
          context,
          res.message.isNotEmpty ? res.message : 'Thao tác thất bại!',
        );
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, 'Lỗi lưu biến thể: $e');
      }
    } finally {
      if (mounted && _isSaving) {
        setState(() => _isSaving = false);
      }
    }
  }

  Product _buildProductPayload(
    double priceVal,
    Map<String, String> finalAttrs,
  ) {
    final existing = widget.existingVariant;
    final selectedPromo = _selectedPromo;
    final (discountAmt, promoPrice) =
        _computePromoPricing(selectedPromo, priceVal);

    VariantPromotionSummary? variantPromoSummary;
    if (selectedPromo != null && _selectedPromoId > 0) {
      variantPromoSummary = VariantPromotionSummary(
        hasPromotion: true,
        promotionId: selectedPromo.promotionId,
        promotionName: selectedPromo.name,
        discountType: selectedPromo.discountType,
        discountValue: selectedPromo.discountValue,
        promotionalPrice: promoPrice,
        discountAmount: discountAmt,
      );
    }

    final newVariant = ProductVariant(
      variantId: existing?.variantId,
      productId: int.tryParse(widget.product.id),
      productName: widget.product.name,
      variantNameAttr: finalAttrs.values.join(' - '),
      price: priceVal,
      costPrice: existing?.costPrice ?? 0,
      lastImportPrice: existing?.lastImportPrice,
      stockQuantity: existing?.stockQuantity ?? 0,
      imageUrl: _imageCtrl.text.trim().isNotEmpty ? _imageCtrl.text.trim() : null,
      attributes: finalAttrs,
      promotion: variantPromoSummary,
      hasPromotion: variantPromoSummary != null,
      isActive: _isActive,
    );

    final updatedList = List<ProductVariant>.from(widget.product.variants);
    if (_isEditing) {
      final idx =
          updatedList.indexWhere((v) => v.variantId == existing!.variantId);
      if (idx >= 0) {
        updatedList[idx] = newVariant;
      } else {
        updatedList.add(newVariant);
      }
    } else {
      updatedList.add(newVariant);
    }

    // Đảm bảo tất cả biến thể cùng sản phẩm đều đồng bộ đúng bộ thuộc tính _attributeNames
    final cleanedVariants = updatedList.map((v) {
      final attrs = <String, String>{};
      for (final attr in _attributeNames) {
        final rawVal = v.attributes[attr]?.trim() ?? '';
        attrs[attr] = rawVal.isNotEmpty ? rawVal : 'Tiêu chuẩn';
      }
      return ProductVariant(
        variantId: v.variantId,
        productId: v.productId,
        productName: v.productName,
        variantNameAttr: v.variantNameAttr,
        price: v.price,
        costPrice: v.costPrice,
        lastImportPrice: v.lastImportPrice,
        stockQuantity: v.stockQuantity,
        imageUrl: v.imageUrl,
        attributes: attrs,
        promotion: v.promotion,
        isActive: v.isActive,
        createdAt: v.createdAt,
      );
    }).toList();

    final allPrices = cleanedVariants.map((v) => v.price).toList();
    final newMinPrice =
        allPrices.isNotEmpty ? allPrices.reduce(math.min) : 0.0;
    final newMaxPrice =
        allPrices.isNotEmpty ? allPrices.reduce(math.max) : 0.0;

    return Product(
      id: widget.product.id,
      name: widget.product.name,
      sku: widget.product.sku,
      category: widget.product.category,
      categoryId: widget.product.categoryId,
      price: newMinPrice,
      minPrice: newMinPrice,
      maxPrice: newMaxPrice,
      totalStock: widget.product.totalStock,
      stock: widget.product.stock,
      status: widget.product.status,
      isActive: widget.product.isActive,
      imageUrl: widget.product.imageUrl,
      description: widget.product.description,
      promotion: widget.product.promotion,
      hasPromotion: widget.product.hasPromotion,
      createdAt: widget.product.createdAt,
      variantAttributes: _attributeNames.isNotEmpty
          ? _attributeNames
          : widget.product.variantAttributes,
      variants: cleanedVariants,
    );
  }

  Future<void> _syncVariantPromotion(String currentSig) async {
    int? resolvedVarId = widget.existingVariant?.variantId;
    if (resolvedVarId == null || resolvedVarId <= 0) {
      final freshProduct = await widget.apiService.getProductById(
        widget.product.id,
        token: widget.token,
      );
      if (freshProduct != null) {
        for (final v in freshProduct.variants) {
          final otherAttrs = <String, String>{
            for (final attr in _attributeNames) attr: v.attributes[attr] ?? '',
          };
          if (ProductVariant.attributeSignature(otherAttrs) == currentSig) {
            resolvedVarId = v.variantId;
            break;
          }
        }
      }
    }

    if (resolvedVarId == null || resolvedVarId <= 0) return;

    if (widget.initialPromoId > 0) {
      try {
        final oldPromo = await widget.apiService.getPromotionById(
          widget.initialPromoId,
          token: widget.token,
        );
        if (oldPromo != null && oldPromo.variantIds.contains(resolvedVarId)) {
          final updatedIds = List<int>.from(oldPromo.variantIds)
            ..remove(resolvedVarId);
          await widget.apiService.updatePromotion(
            widget.initialPromoId,
            oldPromo.copyWith(variantIds: updatedIds),
            token: widget.token,
          );
        }
      } catch (e) {
        debugPrint('Lỗi gỡ biến thể khỏi khuyến mãi cũ: $e');
      }
    }

    if (_selectedPromoId > 0) {
      try {
        final newPromo = await widget.apiService.getPromotionById(
          _selectedPromoId,
          token: widget.token,
        );
        if (newPromo != null && !newPromo.variantIds.contains(resolvedVarId)) {
          final updatedIds = Set<int>.from(newPromo.variantIds)
            ..add(resolvedVarId);
          await widget.apiService.updatePromotion(
            _selectedPromoId,
            newPromo.copyWith(variantIds: updatedIds.toList()),
            token: widget.token,
          );
        }
      } catch (e) {
        debugPrint('Lỗi thêm biến thể vào khuyến mãi mới: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final bgSubtle = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
    final borderColor =
        isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final surfaceColor = isDark ? AppColors.darkCard : AppColors.lightCard;

    final liveAttributes = _attrControllers.values
        .map((c) => c.text.trim())
        .where((s) => s.isNotEmpty)
        .join(' • ');
    final liveTitle =
        liveAttributes.isNotEmpty ? liveAttributes : 'Chưa nhập thông số';

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 16, 16, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      actionsPadding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      title: _buildDialogTitle(textPrimary, textSecondary),
      content: SizedBox(
        width: 660,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildErpInventoryBanner(),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildVariantCardHeader(
                      liveTitle,
                      textPrimary,
                      textSecondary,
                    ),
                    const SizedBox(height: 12),
                    _buildAttributeDefinitionBox(
                      bgSubtle: bgSubtle,
                      borderColor: borderColor,
                      surfaceColor: surfaceColor,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                    const SizedBox(height: 14),
                    _buildAttributeInputsAndPriceRow(
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                    _buildCostWarningIfNeeded(),
                    const SizedBox(height: 12),
                    _buildVariantImageSection(
                      isDark: isDark,
                      bgSubtle: bgSubtle,
                      borderColor: borderColor,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                    const SizedBox(height: 14),
                    _buildPromotionSection(
                      bgSubtle: bgSubtle,
                      borderColor: borderColor,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        AppButton(
          label: 'Hủy bỏ',
          variant: AppButtonVariant.secondary,
          onPressed: _isSaving ? null : () => Navigator.pop(context),
        ),
        AppButton(
          label: _isEditing ? 'Lưu biến thể' : 'Tạo biến thể',
          variant: AppButtonVariant.primary,
          isLoading: _isSaving,
          onPressed: _isSaving ? null : _handleSave,
        ),
      ],
    );
  }

  Widget _buildDialogTitle(Color textPrimary, Color textSecondary) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            _isEditing
                ? Icons.edit_note_rounded
                : Icons.add_circle_outline_rounded,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEditing
                    ? 'Chỉnh sửa biến thể'
                    : 'Thêm biến thể sản phẩm mới',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: textPrimary,
                ),
              ),
              Text(
                widget.product.name,
                style: TextStyle(
                  fontSize: 11.5,
                  color: textSecondary,
                  fontWeight: FontWeight.normal,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        IconButton(
          icon: Icon(Icons.close_rounded, color: textSecondary, size: 20),
          tooltip: 'Đóng',
          onPressed: _isSaving ? null : () => Navigator.pop(context),
        ),
      ],
    );
  }

  Widget _buildErpInventoryBanner() {
    final existing = widget.existingVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              existing != null
                  ? 'Tồn kho hiện tại: ${existing.stockQuantity} sản phẩm • Giá vốn (BQGQ): ${(existing.costPrice ?? 0) > 0 ? _currencyFormat.format(existing.costPrice) : 'Chưa có'}. Theo chuẩn ERP, tồn kho và giá vốn chỉ được cập nhật qua Đơn nhập hàng (PO) hoặc Hóa đơn bán hàng.'
                  : 'Tồn kho ban đầu của biến thể là 0 theo chuẩn ERP. Để nhập kho số lượng thực tế và hình thành giá vốn, vui lòng tạo "Đơn nhập hàng" (PO) sau khi tạo biến thể.',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.primary,
                height: 1.3,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (existing != null &&
              existing.stockQuantity <= 10 &&
              widget.onCreatePoRequested != null) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: () {
                Navigator.pop(context);
                widget.onCreatePoRequested!();
              },
              borderRadius: BorderRadius.circular(4),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_shopping_cart_rounded,
                      size: 12,
                      color: Colors.white,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Tạo PO ngay',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVariantCardHeader(
    String liveTitle,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            _isEditing ? 'Biến thể' : 'Biến thể mới',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            liveTitle,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
              color: textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Transform.scale(
          scale: 0.75,
          child: Switch(
            value: _isActive,
            activeThumbColor: AppColors.success,
            onChanged: (val) => setState(() => _isActive = val),
          ),
        ),
        Text(
          _isActive ? 'Đang bán' : 'Ngừng',
          style: TextStyle(fontSize: 11, color: textSecondary),
        ),
      ],
    );
  }

  Widget _buildAttributeDefinitionBox({
    required Color bgSubtle,
    required Color borderColor,
    required Color surfaceColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bgSubtle,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.format_list_bulleted_rounded,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Các thông số áp dụng cho biến thể:',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                  color: textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ..._attributeNames.map(
                (name) => Chip(
                  label: Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                  deleteIcon: const Icon(Icons.close_rounded, size: 13),
                  onDeleted: _attributeNames.length <= 1
                      ? null
                      : () => _removeAttribute(name),
                ),
              ),
              SizedBox(
                width: 170,
                height: 32,
                child: TextField(
                  controller: _newAttrCtrl,
                  style: TextStyle(color: textPrimary, fontSize: 11),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Thêm thông số (RAM)...',
                    hintStyle: TextStyle(fontSize: 10.5, color: textSecondary),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    suffixIcon: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.add_circle,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      onPressed: () => _addAttribute(_newAttrCtrl.text),
                    ),
                  ),
                  onSubmitted: _addAttribute,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                'Gợi ý nhanh:',
                style: TextStyle(fontSize: 10, color: textSecondary),
              ),
              const SizedBox(width: 6),
              Wrap(
                spacing: 4,
                children: _standardPresets
                    .where((s) => !_attributeNames.contains(s))
                    .map(
                      (sug) => InkWell(
                        onTap: () => _addAttribute(sug),
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: borderColor),
                          ),
                          child: Text(
                            '+ $sug',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAttributeInputsAndPriceRow({
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ..._attributeNames.map(
          (attrName) => Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$attrName (*)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 36,
                    child: TextField(
                      controller: _attrControllers[attrName],
                      style: TextStyle(
                        fontSize: 12,
                        color: textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Nhập $attrName...',
                        hintStyle:
                            TextStyle(fontSize: 11, color: textSecondary),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Giá bán (VNĐ) (*)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 36,
                child: TextField(
                  controller: _priceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [CurrencyInputFormatter()],
                  style: TextStyle(
                    fontSize: 12.5,
                    color: textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Nhập giá bán...',
                    hintStyle: TextStyle(fontSize: 11, color: textSecondary),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCostWarningIfNeeded() {
    final existing = widget.existingVariant;
    final costPrice = existing?.costPrice ?? 0;
    if (costPrice <= 0) {
      return const SizedBox.shrink();
    }
    final enteredPrice = _currentPrice;
    if (enteredPrice <= 0) {
      return const SizedBox.shrink();
    }

    final (_, promoPrice) = _computePromoPricing(_selectedPromo, enteredPrice);
    final String? warningMessage;
    if (enteredPrice <= costPrice) {
      warningMessage =
          'Lưu ý: Giá bán niêm yết đang nhỏ hơn hoặc bằng giá vốn bình quân (${_currencyFormat.format(costPrice)}).';
    } else if (_selectedPromo != null && promoPrice <= costPrice) {
      warningMessage =
          'Cảnh báo: Giá sau khuyến mãi (${_currencyFormat.format(promoPrice)}) đang nhỏ hơn hoặc bằng giá vốn bình quân (${_currencyFormat.format(costPrice)}).';
    } else {
      warningMessage = null;
    }

    if (warningMessage == null) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 15,
            color: AppColors.warning,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              warningMessage,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFFB45309),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVariantImageSection({
    required bool isDark,
    required Color bgSubtle,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final imageUrl = _imageCtrl.text.trim();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgSubtle,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: borderColor),
            ),
            child: imageUrl.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: AppColors.danger,
                          size: 16,
                        ),
                      ),
                    ),
                  )
                : Icon(Icons.image_outlined, size: 18, color: textSecondary),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            icon: _isUploadingImage
                ? const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_upload_outlined, size: 15),
            label: Text(
              _isUploadingImage ? 'Đang tải...' : 'Tải từ máy',
              style: const TextStyle(fontSize: 11),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              visualDensity: VisualDensity.compact,
              foregroundColor: AppColors.primary,
              side: BorderSide(color: borderColor),
            ),
            onPressed: _isUploadingImage ? null : _pickAndUploadImage,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 36,
              child: TextField(
                controller: _imageCtrl,
                style: TextStyle(fontSize: 11.5, color: textPrimary),
                decoration: InputDecoration(
                  isDense: true,
                  prefixIcon: const Icon(
                    Icons.link_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  hintText:
                      'Hoặc dán đường dẫn URL ảnh riêng cho biến thể này (https://...)...',
                  hintStyle: TextStyle(fontSize: 11, color: textSecondary),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  suffixIcon: _imageCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 14),
                          tooltip: 'Xóa ảnh',
                          onPressed: () => setState(() => _imageCtrl.clear()),
                        )
                      : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
          if (widget.product.imageUrl.isNotEmpty) ...[
            const SizedBox(width: 6),
            Tooltip(
              message: 'Dùng ảnh chính sản phẩm',
              child: OutlinedButton.icon(
                icon: const Icon(Icons.copy_rounded, size: 13),
                label: const Text('Ảnh chính', style: TextStyle(fontSize: 11)),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: borderColor),
                ),
                onPressed: () =>
                    setState(() => _imageCtrl.text = widget.product.imageUrl),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPromotionSection({
    required Color bgSubtle,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final selectedPromo = _selectedPromo;
    final currentPrice = _currentPrice;
    final (discountAmt, promoPrice) =
        _computePromoPricing(selectedPromo, currentPrice);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgSubtle,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.discount_rounded,
                size: 15,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Chương trình khuyến mãi áp dụng',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              if (_selectedPromoId > 0)
                InkWell(
                  onTap: () => setState(() => _selectedPromoId = 0),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.clear_rounded,
                        size: 13,
                        color: AppColors.danger,
                      ),
                      SizedBox(width: 3),
                      Text(
                        'Bỏ áp dụng',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          AppDropdown<int>(
            value: _selectedPromoId,
            items: [
              const DropdownMenuItem<int>(
                value: 0,
                child: Text(
                  '-- Không áp dụng khuyến mãi --',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey),
                ),
              ),
              ...widget.availablePromos.map((p) {
                final tag = p.discountType == 'PERCENTAGE'
                    ? '-${p.discountValue.toInt()}%'
                    : '-${_currencyFormat.format(p.discountValue)}';
                return DropdownMenuItem<int>(
                  value: p.promotionId,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          p.name,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _selectedPromoId = val);
            },
          ),
          if (selectedPromo != null && _selectedPromoId > 0)
            _buildPromoPreviewCard(
              selectedPromo: selectedPromo,
              currentPrice: currentPrice,
              promoPrice: promoPrice,
              discountAmt: discountAmt,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
            )
          else ...[
            const SizedBox(height: 6),
            Text(
              'Biến thể này hiện sẽ bán theo giá gốc niêm yết, không qua chương trình khuyến mãi nào.',
              style: TextStyle(
                fontSize: 10.5,
                color: textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPromoPreviewCard({
    required Promotion selectedPromo,
    required double currentPrice,
    required double promoPrice,
    required double discountAmt,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  selectedPromo.isPercentage
                      ? 'GIẢM ${selectedPromo.discountValue.toInt()}%'
                      : 'GIẢM -${_currencyFormat.format(selectedPromo.discountValue)}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  selectedPromo.name,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Text(
                'Đang áp dụng',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              Text(
                'Giá gốc: ',
                style: TextStyle(fontSize: 11, color: textSecondary),
              ),
              Text(
                currentPrice > 0
                    ? _currencyFormat.format(currentPrice)
                    : 'Chưa nhập giá',
                style: TextStyle(
                  fontSize: 11,
                  color: textSecondary,
                  decoration:
                      currentPrice > 0 ? TextDecoration.lineThrough : null,
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 12,
                color: AppColors.success,
              ),
              Text(
                'Giá sau khuyến mãi: ',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
              Text(
                currentPrice > 0 ? _currencyFormat.format(promoPrice) : '--',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.success,
                ),
              ),
              if (discountAmt > 0)
                Text(
                  '(Tiết kiệm ${_currencyFormat.format(discountAmt)})',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
