import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/models/product.dart';
import '../../../core/models/purchase_order.dart';
import '../../../core/models/supplier.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/purchase_order_form_models.dart';
import '../widgets/po_form_item_row.dart';
import '../widgets/po_variant_search_field.dart';

export '../models/purchase_order_form_models.dart'
    show PurchaseOrderVariantOption;

/// Hộp thoại tạo mới hoặc chỉnh sửa phiếu nhập hàng cùng danh sách biến thể nhập kho.
class PurchaseOrderFormDialog extends StatefulWidget {
  final PurchaseOrder? existingPo;
  final List<Supplier> suppliers;
  final List<PurchaseOrderVariantOption> variantOptions;
  final ApiService apiService;
  final String? token;
  final VoidCallback onSaved;

  const PurchaseOrderFormDialog({
    super.key,
    required this.existingPo,
    required this.suppliers,
    required this.variantOptions,
    required this.apiService,
    required this.token,
    required this.onSaved,
  });

  /// Chuyển danh sách sản phẩm kèm biến thể sang danh sách tùy chọn phẳng cho form nhập hàng.
  static List<PurchaseOrderVariantOption> buildVariantOptions(
    List<Product> products,
  ) {
    final options = <PurchaseOrderVariantOption>[];
    for (final p in products) {
      if (p.variants.isEmpty) continue;
      for (final v in p.variants) {
        final vId = v.variantId ?? 0;
        if (vId <= 0) continue;
        final vName = v.variantName;
        options.add(
          PurchaseOrderVariantOption(
            variantId: vId,
            productId: int.tryParse(p.id) ?? 0,
            productName: p.name,
            variantName: vName,
            fullName: '${p.name} ($vName)',
            defaultPrice: v.price > 0 ? v.price : p.price,
            costPrice: v.costPrice ?? 0,
            lastImportPrice: v.lastImportPrice,
            stockQuantity: v.stockQuantity,
            imageUrl: v.imageUrl?.isNotEmpty == true ? v.imageUrl : p.imageUrl,
            isActive: p.isActive && v.isActive,
          ),
        );
      }
    }
    return options;
  }

  @override
  State<PurchaseOrderFormDialog> createState() =>
      _PurchaseOrderFormDialogState();
}

class _PurchaseOrderFormDialogState extends State<PurchaseOrderFormDialog> {
  final _currencyFormat = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: '₫',
    decimalDigits: 0,
  );

  static const int _maxItemQuantity = 100000;
  static const int _maxNoteLength = 1000;

  late int _selectedSupplierId;
  late bool _oldSupplierMissing;
  late String _selectedStatus;
  late final TextEditingController _noteCtrl;
  late final TextEditingController _searchCtrl;
  late final FocusNode _searchFocusNode;

  final List<POItemRowInput> _itemRows = [];
  String _searchQuery = '';
  bool _showDropdown = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _initHeaderState();
    _initExistingItems();
    _initSearchListeners();
  }

  void _initHeaderState() {
    final isEditing = widget.existingPo != null;
    final po = widget.existingPo;

    if (isEditing &&
        widget.suppliers.any((s) => int.tryParse(s.id) == po!.supplierId)) {
      _selectedSupplierId = po!.supplierId;
      _oldSupplierMissing = false;
    } else {
      _selectedSupplierId = widget.suppliers.isNotEmpty
          ? (int.tryParse(widget.suppliers.first.id) ?? 0)
          : 0;
      _oldSupplierMissing = isEditing;
    }

    final rawStatus = isEditing ? po!.status.toUpperCase() : 'DRAFT';
    _selectedStatus =
        (rawStatus == 'COMPLETE' || rawStatus == 'COMPLETED')
            ? 'COMPLETE'
            : 'DRAFT';

    _noteCtrl = TextEditingController(text: isEditing ? po!.note : '');
    _searchCtrl = TextEditingController();
    _searchFocusNode = FocusNode();
  }

  void _initExistingItems() {
    final po = widget.existingPo;
    if (po == null || po.items.isEmpty) return;

    for (final item in po.items) {
      final opt = widget.variantOptions.firstWhere(
        (o) => o.variantId == item.variantId,
        orElse: () => PurchaseOrderVariantOption(
          variantId: item.variantId,
          productId: item.productId ?? 0,
          productName: item.productName,
          variantName: item.variantName,
          fullName: item.fullName,
          defaultPrice: 0,
          stockQuantity: 0,
          isActive: false,
        ),
      );
      _itemRows.add(
        POItemRowInput(
          selectedVariant: opt,
          importPrice: item.importPrice,
          quantity: item.quantity,
        ),
      );
    }
  }

  void _initSearchListeners() {
    _searchCtrl.addListener(() {
      final q = _searchCtrl.text.trim();
      if (_searchQuery != q) {
        setState(() {
          _searchQuery = q;
          _showDropdown = q.isNotEmpty;
        });
      }
    });

    _searchFocusNode.addListener(() {
      if (_searchFocusNode.hasFocus && _searchCtrl.text.trim().isNotEmpty) {
        setState(() => _showDropdown = true);
      }
    });
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    for (final r in _itemRows) {
      r.dispose();
    }
    super.dispose();
  }

  void _addVariantToPo(PurchaseOrderVariantOption variant) {
    final existingIdx = _itemRows
        .indexWhere((r) => r.selectedVariant.variantId == variant.variantId);
    if (existingIdx != -1 &&
        _itemRows[existingIdx].quantity >= _maxItemQuantity) {
      AppToast.warning(context, 'Số lượng tối đa cho mỗi mặt hàng là 100,000.');
      return;
    }

    setState(() {
      if (existingIdx != -1) {
        final row = _itemRows[existingIdx];
        row.quantityCtrl.text =
            (row.quantity + 1).clamp(1, _maxItemQuantity).toString();
      } else {
        _itemRows.add(
          POItemRowInput(
            selectedVariant: variant,
            importPrice: variant.suggestedImportPrice,
            quantity: 1,
          ),
        );
      }
      _searchCtrl.clear();
      _searchQuery = '';
      _showDropdown = false;
    });
  }

  double get _totalCalc =>
      _itemRows.fold(0, (sum, row) => sum + row.totalPrice);

  int get _totalQuantity =>
      _itemRows.fold(0, (sum, row) => sum + row.quantity);

  bool _validateFormBeforeSave(String noteText) {
    if (_selectedSupplierId <= 0 || widget.suppliers.isEmpty) {
      AppToast.error(context, 'Vui lòng chọn nhà cung cấp hợp lệ.');
      return false;
    }
    if (noteText.length > _maxNoteLength) {
      AppToast.error(
        context,
        'Ghi chú phiếu nhập không được vượt quá $_maxNoteLength ký tự.',
      );
      return false;
    }
    if (_selectedStatus == 'COMPLETE') {
      final selectedSupplier = widget.suppliers
          .where((s) => int.tryParse(s.id) == _selectedSupplierId)
          .firstOrNull;
      if (selectedSupplier != null && !selectedSupplier.isActive) {
        AppToast.warning(
          context,
          'Nhà cung cấp "${selectedSupplier.name}" đã ngừng hợp tác. Vui lòng chọn nhà cung cấp đang hoạt động để hoàn thành phiếu.',
        );
        return false;
      }
    }
    if (_itemRows.isEmpty) {
      AppToast.warning(
        context,
        'Vui lòng thêm ít nhất 1 mặt hàng vào phiếu nhập.',
      );
      return false;
    }
    return _validateItemRows();
  }

  bool _validateItemRows() {
    final seenVariantIds = <int>{};
    for (final r in _itemRows) {
      final v = r.selectedVariant;
      if (!seenVariantIds.add(v.variantId)) {
        AppToast.warning(
          context,
          'Phát hiện biến thể "${v.fullName}" bị chọn trùng lặp. Vui lòng gộp số lượng vào 1 dòng.',
        );
        return false;
      }
      if (!v.isActive) {
        AppToast.warning(
          context,
          'Biến thể "${v.fullName}" đã ngưng kinh doanh, vui lòng xóa khỏi phiếu trước khi lưu.',
        );
        return false;
      }
      if (r.importPrice <= 0) {
        AppToast.error(
          context,
          'Đơn giá nhập của "${v.fullName}" phải lớn hơn 0.',
        );
        return false;
      }
      if (r.quantity <= 0) {
        AppToast.error(
          context,
          'Số lượng nhập của "${v.fullName}" phải lớn hơn 0.',
        );
        return false;
      }
      if (r.quantity > _maxItemQuantity) {
        AppToast.error(
          context,
          'Số lượng nhập của "${v.fullName}" tối đa là 100,000.',
        );
        return false;
      }
    }
    return true;
  }

  Future<bool> _confirmImportPriceWarnings(List<POItemRowInput> warningRows) async {
    final previewItems = warningRows.take(5).map((r) {
      final v = r.selectedVariant;
      return '• ${v.fullName}: nhập ${_currencyFormat.format(r.importPrice)} / giá bán ${_currencyFormat.format(v.defaultPrice)}';
    }).join('\n');
    final moreCount = warningRows.length > 5 ? '\n...và ${warningRows.length - 5} biến thể khác' : '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 22),
            SizedBox(width: 8),
            Expanded(child: Text('Xác nhận giá nhập ≥ giá bán')),
          ],
        ),
        content: Text(
          'Phát hiện biến thể có đơn giá nhập lớn hơn hoặc bằng giá bán niêm yết hiện tại:\n\n'
          '$previewItems$moreCount\n\n'
          'Bạn có chắc chắn muốn lưu phiếu nhập này? (Bạn có thể cập nhật giá bán sau.)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Kiểm tra lại'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Vẫn lưu phiếu', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    final noteText = _noteCtrl.text.trim();
    if (!_validateFormBeforeSave(noteText)) return;

    final warningRows = _itemRows.where((r) => r.hasImportPriceWarning).toList();
    if (warningRows.isNotEmpty) {
      final confirmed = await _confirmImportPriceWarnings(warningRows);
      if (!confirmed || !mounted) return;
    }

    setState(() => _isSaving = true);

    final isEditing = widget.existingPo != null;
    final poItems = _itemRows
        .map(
          (r) => PurchaseOrderItem(
            variantId: r.selectedVariant.variantId,
            productId: r.selectedVariant.productId,
            productName: r.selectedVariant.productName,
            variantName: r.selectedVariant.variantName,
            importPrice: r.importPrice,
            quantity: r.quantity,
          ),
        )
        .toList();

    final po = PurchaseOrder(
      purchaseOrderId: isEditing ? widget.existingPo!.purchaseOrderId : 0,
      poCode: isEditing ? widget.existingPo!.poCode : '',
      supplierId: _selectedSupplierId,
      status: _selectedStatus,
      note: noteText,
      createdAt: isEditing ? widget.existingPo!.createdAt : DateTime.now(),
      totalCost: _totalCalc,
      totalItems: poItems.length,
      items: poItems,
    );

    try {
      final ApiResult result = isEditing
          ? await widget.apiService.updatePurchaseOrder(
              widget.existingPo!.purchaseOrderId,
              po,
              token: widget.token,
            )
          : await widget.apiService.createPurchaseOrder(
              po,
              token: widget.token,
            );

      if (!mounted) return;
      setState(() => _isSaving = false);
      if (result.success) {
        Navigator.pop(context);
        widget.onSaved();
        AppToast.success(
          context,
          result.message.isNotEmpty
              ? result.message
              : 'Lưu phiếu nhập thành công!',
        );
      } else {
        AppToast.error(
          context,
          result.message.isNotEmpty
              ? result.message
              : 'Lưu phiếu nhập thất bại!',
        );
      }
    } catch (e) {
      if (mounted) AppToast.error(context, 'Lỗi lưu phiếu nhập: $e');
    } finally {
      if (mounted && _isSaving) {
        setState(() => _isSaving = false);
      }
    }
  }

  List<PurchaseOrderVariantOption> _filterMatchingVariants() {
    if (_searchQuery.isEmpty) return const [];
    final q = _searchQuery.toLowerCase();
    return widget.variantOptions.where((v) {
      if (!v.isActive) return false;
      return v.productName.toLowerCase().contains(q) ||
          v.variantName.toLowerCase().contains(q) ||
          v.fullName.toLowerCase().contains(q) ||
          v.variantId.toString().contains(q);
    }).toList();
  }

  Widget _buildGeneralInfoSection(bool isEditing, Color textPrimary) {
    final hasSuppliers = widget.suppliers.isNotEmpty;
    final selectedSupplierValue = hasSuppliers
        ? (widget.suppliers.any((s) => int.tryParse(s.id) == _selectedSupplierId)
            ? _selectedSupplierId
            : (int.tryParse(widget.suppliers.first.id) ?? 1))
        : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Nhà cung cấp (*)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              if (!hasSuppliers)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.5),
                    ),
                  ),
                  child: const Text(
                    'Chưa có nhà cung cấp khả dụng',
                    style: TextStyle(fontSize: 12.5, color: AppColors.danger),
                  ),
                )
              else
                AppDropdown<int>(
                  value: selectedSupplierValue,
                  items: widget.suppliers.map((s) {
                    final sId = int.tryParse(s.id) ?? 1;
                    final label = !s.isActive ? '${s.name} [Ngừng HT]' : s.name;
                    return DropdownMenuItem<int>(
                      value: sId,
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedSupplierId = val;
                        _oldSupplierMissing = false;
                      });
                    }
                  },
                ),
              if (_oldSupplierMissing) ...[
                const SizedBox(height: 4),
                const Text(
                  'Nhà cung cấp cũ của phiếu không còn tồn tại. Vui lòng chọn lại nhà cung cấp.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.danger,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Trạng thái (*)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              AppDropdown<String>(
                value: _selectedStatus == 'COMPLETE' ? 'COMPLETE' : 'DRAFT',
                items: isEditing
                    ? const [
                        DropdownMenuItem(
                          value: 'DRAFT',
                          child: Text(
                            'Bản nháp',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'COMPLETE',
                          child: Text(
                            'Đã hoàn thành (Nhập kho)',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ]
                    : const [
                        DropdownMenuItem(
                          value: 'DRAFT',
                          child: Text(
                            'Bản nháp (Lưu tạm)',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'COMPLETE',
                          child: Text(
                            'Đã hoàn thành (Nhập kho ngay)',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedStatus = val);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildItemRowsSection({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
    required Color borderColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'DANH SÁCH MẶT HÀNG NHẬP KHO (${_itemRows.length}):',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
                color: AppColors.primary,
              ),
            ),
            if (_itemRows.isNotEmpty)
              TextButton(
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () {
                  setState(() {
                    for (final r in _itemRows) {
                      r.dispose();
                    }
                    _itemRows.clear();
                  });
                },
                child: const Text(
                  'Bỏ tất cả mặt hàng',
                  style: TextStyle(fontSize: 11.5, color: AppColors.danger),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (_itemRows.isEmpty)
          _buildEmptyItemsPlaceholder(isDark, textSecondary, borderColor)
        else
          ..._itemRows.asMap().entries.map(
                (entry) => PoFormItemRow(
                  index: entry.key,
                  row: entry.value,
                  maxQuantity: _maxItemQuantity,
                  currencyFormat: _currencyFormat,
                  isDark: isDark,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  borderColor: borderColor,
                  onChanged: () => setState(() {}),
                  onRemove: () {
                    setState(() {
                      entry.value.dispose();
                      _itemRows.removeAt(entry.key);
                    });
                  },
                ),
              ),
      ],
    );
  }

  Widget _buildEmptyItemsPlaceholder(
    bool isDark,
    Color textSecondary,
    Color borderColor,
  ) {
    return Container(
      height: 140,
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 30,
              color: textSecondary.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 6),
            Text(
              'Chưa có mặt hàng nào trong phiếu nhập',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Gõ từ khóa vào ô tìm kiếm ở trên để chọn và thêm sản phẩm vào phiếu nhập',
              style: TextStyle(
                fontSize: 11.5,
                color: textSecondary.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderColor =
        isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final isEditing = widget.existingPo != null;

    final addedQuantities = {
      for (final r in _itemRows) r.selectedVariant.variantId: r.quantity,
    };

    return AlertDialog(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                const Icon(
                  Icons.note_add_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Text(
                    isEditing
                        ? 'Sửa Phiếu Nhập Hàng (${widget.existingPo?.poCode})'
                        : 'Tạo Phiếu Nhập Hàng Mới',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close_rounded, size: 20, color: textSecondary),
            onPressed: () => Navigator.pop(context),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
        ],
      ),
      content: Container(
        width: 860,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildGeneralInfoSection(isEditing, textPrimary),
              const SizedBox(height: 12),
              AppTextField(
                controller: _noteCtrl,
                labelText:
                    'Ghi chú phiếu nhập (Số hóa đơn, đợt nhập, người phụ trách...)',
                hintText: 'Nhập thông tin chứng từ lô hàng...',
              ),
              const SizedBox(height: 16),
              Divider(height: 1, color: borderColor),
              const SizedBox(height: 14),
              PoVariantSearchField(
                controller: _searchCtrl,
                focusNode: _searchFocusNode,
                searchQuery: _searchQuery,
                showDropdown: _showDropdown,
                matchingVariants: _filterMatchingVariants(),
                addedQuantitiesByVariantId: addedQuantities,
                currencyFormat: _currencyFormat,
                isDark: isDark,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                borderColor: borderColor,
                onClear: () => setState(() {
                  _searchCtrl.clear();
                  _searchQuery = '';
                  _showDropdown = false;
                }),
                onCloseDropdown: () => setState(() => _showDropdown = false),
                onSelectVariant: _addVariantToPo,
              ),
              const SizedBox(height: 12),
              _buildItemRowsSection(
                isDark: isDark,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                borderColor: borderColor,
              ),
              const SizedBox(height: 10),
              Divider(height: 1, color: borderColor),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    Text(
                      'Tổng mặt hàng: ${_itemRows.length} biến thể | Tổng số lượng: $_totalQuantity sản phẩm',
                      style: TextStyle(
                        fontSize: 12,
                        color: textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      'TỔNG TIỀN NHẬP: ${_currencyFormat.format(_totalCalc)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: AppColors.primary,
                      ),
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
          variant: AppButtonVariant.outline,
          onPressed: _isSaving ? null : () => Navigator.pop(context),
        ),
        AppButton(
          label: isEditing ? 'Cập nhật phiếu nhập' : 'Tạo phiếu nhập hàng',
          variant: AppButtonVariant.primary,
          isLoading: _isSaving,
          onPressed: _isSaving ? null : _handleSave,
        ),
      ],
    );
  }
}
