import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/product.dart';
import '../../../core/models/promotion.dart';
import '../../../core/models/voucher.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/unified_promotion_item.dart';

/// Hộp thoại Tạo / Chỉnh sửa chương trình khuyến mãi thống nhất
/// Hỗ trợ chuyển đổi trực tiếp giữa:
/// - Khuyến mãi theo sản phẩm (Promotion)
/// - Khuyến mãi theo voucher (Voucher)
class UnifiedPromotionFormDialog extends StatefulWidget {
  final PromotionHubKind initialKind;
  final Promotion? existingPromotion;
  final Voucher? existingVoucher;
  final bool canCreatePromotion;
  final bool canCreateVoucher;
  final VoidCallback onSaved;

  const UnifiedPromotionFormDialog({
    super.key,
    required this.initialKind,
    this.existingPromotion,
    this.existingVoucher,
    this.canCreatePromotion = true,
    this.canCreateVoucher = true,
    required this.onSaved,
  });

  bool get isEditing => existingPromotion != null || existingVoucher != null;

  @override
  State<UnifiedPromotionFormDialog> createState() =>
      _UnifiedPromotionFormDialogState();
}

class _UnifiedPromotionFormDialogState
    extends State<UnifiedPromotionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _dateFormat = DateFormat('dd/MM/yyyy');
  final _numberFormat = NumberFormat('#,###', 'en_US');

  late PromotionHubKind _selectedKind;

  // Trường chung
  final _nameCtrl = TextEditingController();
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 7));

  // Trường Khuyến mãi sản phẩm / hóa đơn (Promotion)
  String _productDiscountType = 'PERCENTAGE';
  final _productDiscountValueCtrl = TextEditingController();
  final _orderMinOrderCtrl = TextEditingController();
  final _orderMaxDiscountCtrl = TextEditingController();
  final _variantSearchCtrl = TextEditingController();
  List<Product> _catalogProducts = [];
  bool _loadingCatalog = false;
  final Set<int> _selectedVariantIds = {};
  bool _isVariantPickerExpanded = false;

  // Trường Voucher
  final _voucherCodeCtrl = TextEditingController();
  String _voucherDiscountType = 'FIXED_AMOUNT';
  final _voucherDiscountValueCtrl = TextEditingController();
  final _voucherMaxDiscountCtrl = TextEditingController();
  final _voucherMinOrderCtrl = TextEditingController();
  final _voucherUsageLimitCtrl = TextEditingController();
  bool _voucherIsPublic = true;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedKind = widget.existingPromotion != null
        ? (widget.existingPromotion!.isOrderScope
            ? PromotionHubKind.order
            : PromotionHubKind.product)
        : (widget.existingVoucher != null
            ? PromotionHubKind.voucher
            : widget.initialKind);

    if (widget.existingPromotion != null) {
      final p = widget.existingPromotion!;
      _nameCtrl.text = p.name;
      _startDate = p.startDate;
      _endDate = p.endDate;
      _productDiscountType = p.discountType;
      _productDiscountValueCtrl.text = p.discountType == 'PERCENTAGE'
          ? _formatPlainNumber(p.discountValue)
          : _numberFormat.format(p.discountValue.round());
      if (p.isOrderScope) {
        _orderMinOrderCtrl.text = p.minOrderValue > 0
            ? _numberFormat.format(p.minOrderValue.round())
            : '';
        _orderMaxDiscountCtrl.text = p.maxDiscountAmount != null
            ? _numberFormat.format(p.maxDiscountAmount!.round())
            : '';
      }
      _selectedVariantIds.addAll(
        p.variantIds.isNotEmpty
            ? p.variantIds
            : p.variants.map((v) => v.variantId),
      );
    } else if (widget.existingVoucher != null) {
      final v = widget.existingVoucher!;
      _nameCtrl.text = v.title;
      _startDate = v.startDate;
      _endDate = v.endDate;
      _voucherCodeCtrl.text = v.code;
      _voucherDiscountType = v.discountType;
      _voucherDiscountValueCtrl.text = v.isPercentage
          ? _formatPlainNumber(v.discountValue)
          : _numberFormat.format(v.discountValue.round());
      if (v.maxDiscountAmount != null && v.maxDiscountAmount! > 0) {
        _voucherMaxDiscountCtrl.text =
            _numberFormat.format(v.maxDiscountAmount!.round());
      }
      if (v.minOrderValue > 0) {
        _voucherMinOrderCtrl.text =
            _numberFormat.format(v.minOrderValue.round());
      }
      if (v.usageLimit != null && v.usageLimit! > 0) {
        _voucherUsageLimitCtrl.text = v.usageLimit.toString();
      }
      _voucherIsPublic = v.isPublic;
    }

    if (_selectedKind == PromotionHubKind.product || !widget.isEditing) {
      _loadCatalogProducts();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _productDiscountValueCtrl.dispose();
    _variantSearchCtrl.dispose();
    _voucherCodeCtrl.dispose();
    _voucherDiscountValueCtrl.dispose();
    _voucherMaxDiscountCtrl.dispose();
    _orderMinOrderCtrl.dispose();
    _orderMaxDiscountCtrl.dispose();
    _voucherMinOrderCtrl.dispose();
    _voucherUsageLimitCtrl.dispose();
    super.dispose();
  }

  String _formatPlainNumber(double val) {
    return val % 1 == 0 ? val.toInt().toString() : val.toString();
  }

  double? _parseNumber(String text) {
    final cleaned = text.replaceAll(',', '').replaceAll('.', '').trim();
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  int? _parseInt(String text) {
    final cleaned = text.replaceAll(',', '').replaceAll('.', '').trim();
    if (cleaned.isEmpty) return null;
    return int.tryParse(cleaned);
  }

  Future<void> _loadCatalogProducts() async {
    if (_loadingCatalog || _catalogProducts.isNotEmpty) return;
    setState(() => _loadingCatalog = true);
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final token = Provider.of<AuthProvider>(context, listen: false).token;
      final products = await apiService.getAdminProductsWithVariants(token: token);
      if (mounted) {
        setState(() {
          _catalogProducts = products;
          _loadingCatalog = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingCatalog = false);
      }
    }
  }

  void _generateRandomVoucherCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random();
    final suffix = List.generate(5, (_) => chars[rnd.nextInt(chars.length)]).join();
    setState(() {
      _voucherCodeCtrl.text = 'TECH$suffix';
    });
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2023),
      lastDate: DateTime(2035),
      helpText: isStart ? 'Chọn ngày bắt đầu' : 'Chọn ngày kết thúc',
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = DateTime(picked.year, picked.month, picked.day, 0, 0);
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate.add(const Duration(days: 7));
        }
      } else {
        _endDate = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
      }
    });
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_endDate.isAfter(_startDate)) {
      AppToast.warning(context, 'Ngày kết thúc phải sau ngày bắt đầu.');
      return;
    }

    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;

    setState(() => _isSubmitting = true);
    try {
      if (_selectedKind == PromotionHubKind.product || _selectedKind == PromotionHubKind.order) {
        final isOrder = _selectedKind == PromotionHubKind.order;
        if (!isOrder && _selectedVariantIds.isEmpty) {
          AppToast.warning(context, 'Vui lòng chọn ít nhất 1 sản phẩm áp dụng.');
          setState(() => _isSubmitting = false);
          return;
        }

        final discountVal = _parseNumber(_productDiscountValueCtrl.text) ?? 0;
        if (discountVal <= 0) {
          AppToast.warning(context, 'Mức giảm giá phải lớn hơn 0.');
          setState(() => _isSubmitting = false);
          return;
        }
        if (_productDiscountType == 'PERCENTAGE' && discountVal > 100) {
          AppToast.warning(context, 'Phần trăm giảm giá không được vượt quá 100%.');
          setState(() => _isSubmitting = false);
          return;
        }

        final minOrderVal = isOrder ? (_parseNumber(_orderMinOrderCtrl.text) ?? 0) : 0.0;
        final maxDiscountVal = (isOrder && _productDiscountType == 'PERCENTAGE')
            ? _parseNumber(_orderMaxDiscountCtrl.text)
            : null;
        if (maxDiscountVal != null && maxDiscountVal <= 0) {
          AppToast.warning(context, 'Mức giảm tối đa phải lớn hơn 0.');
          setState(() => _isSubmitting = false);
          return;
        }

        final existing = widget.existingPromotion;
        final promo = Promotion(
          promotionId: existing?.promotionId ?? 0,
          name: _nameCtrl.text.trim(),
          description: existing?.description ?? '',
          scope: isOrder ? 'ORDER' : 'PRODUCT',
          minOrderValue: minOrderVal,
          maxDiscountAmount: maxDiscountVal,
          discountType: _productDiscountType,
          discountValue: discountVal,
          startDate: _startDate,
          endDate: _endDate,
          isActive: existing?.isActive ?? true,
          createdAt: existing?.createdAt ?? DateTime.now(),
          status: existing?.status ?? 'ACTIVE',
          variantCount: isOrder ? 0 : _selectedVariantIds.length,
          variantIds: isOrder ? const [] : _selectedVariantIds.toList(),
        );

        final res = existing != null
            ? await apiService.updatePromotion(existing.promotionId, promo, token: token)
            : await apiService.createPromotion(promo, token: token);

        if (!mounted) return;
        if (res.success) {
          AppToast.success(
            context,
            res.message.isNotEmpty
                ? res.message
                : (existing != null
                    ? 'Cập nhật chương trình khuyến mãi thành công!'
                    : 'Tạo chương trình khuyến mãi thành công!'),
          );
          widget.onSaved();
          Navigator.of(context).pop(true);
        } else {
          AppToast.error(
            context,
            res.message.isNotEmpty ? res.message : 'Lưu chương trình khuyến mãi thất bại.',
          );
        }
      } else {
        final code = _voucherCodeCtrl.text.trim().toUpperCase();
        final discountVal = _parseNumber(_voucherDiscountValueCtrl.text) ?? 0;
        if (discountVal <= 0) {
          AppToast.warning(context, 'Mức giảm voucher phải lớn hơn 0.');
          setState(() => _isSubmitting = false);
          return;
        }
        if (_voucherDiscountType == 'PERCENTAGE' && discountVal > 100) {
          AppToast.warning(context, 'Phần trăm giảm giá không được vượt quá 100%.');
          setState(() => _isSubmitting = false);
          return;
        }

        final minOrder = _parseNumber(_voucherMinOrderCtrl.text) ?? 0;
        final maxDiscount = _voucherDiscountType == 'PERCENTAGE'
            ? _parseNumber(_voucherMaxDiscountCtrl.text)
            : null;
        final usageLimit = _parseInt(_voucherUsageLimitCtrl.text);

        final existing = widget.existingVoucher;
        final voucher = Voucher(
          voucherId: existing?.voucherId ?? 0,
          code: code,
          title: _nameCtrl.text.trim(),
          description: existing?.description,
          discountType: _voucherDiscountType,
          discountValue: discountVal,
          minOrderValue: minOrder,
          maxDiscountAmount: maxDiscount,
          usageLimit: (usageLimit != null && usageLimit > 0) ? usageLimit : null,
          usedCount: existing?.usedCount ?? 0,
          // Ẩn khỏi form cho gọn: mặc định 1 lượt/khách khi tạo mới, giữ nguyên khi chỉnh sửa
          limitPerUser: existing?.limitPerUser ?? 1,
          startDate: _startDate,
          endDate: _endDate,
          isActive: existing?.isActive ?? true,
          isPublic: _voucherIsPublic,
          createdAt: existing?.createdAt ?? DateTime.now(),
          status: existing?.status ?? 'ACTIVE',
        );

        final res = existing != null
            ? await apiService.updateVoucher(existing.voucherId, voucher, token: token)
            : await apiService.createVoucher(voucher, token: token);

        if (!mounted) return;
        if (res.success) {
          AppToast.success(
            context,
            res.message.isNotEmpty
                ? res.message
                : (existing != null
                    ? 'Cập nhật voucher thành công!'
                    : 'Tạo voucher thành công!'),
          );
          widget.onSaved();
          Navigator.of(context).pop(true);
        } else {
          AppToast.error(
            context,
            res.message.isNotEmpty ? res.message : 'Lưu voucher thất bại.',
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  InputDecoration _pillInputDecoration({
    required String hintText,
    required bool isDark,
    required Color borderColor,
    required Color textSecondary,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: textSecondary.withValues(alpha: 0.7), fontSize: 13.5),
      filled: true,
      fillColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : Colors.white;
    final borderColor = isDark ? AppColors.darkCardBorder : const Color(0xFFE2E8F0);
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Dialog(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.isEditing
                          ? 'Chỉnh sửa chương trình khuyến mãi'
                          : 'Tạo chương trình khuyến mãi',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: textSecondary, size: 20),
                  ),
                ],
              ),
            ),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Radio chọn loại khuyến mãi
                      Text(
                        'Loại khuyến mãi',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildKindRadioOption(
                        kind: PromotionHubKind.product,
                        label: 'Khuyến mãi theo sản phẩm',
                        enabled: !widget.isEditing && widget.canCreatePromotion,
                        textPrimary: textPrimary,
                        borderColor: borderColor,
                      ),
                      const SizedBox(height: 8),
                      _buildKindRadioOption(
                        kind: PromotionHubKind.order,
                        label: 'Khuyến mãi tự động theo hóa đơn',
                        enabled: !widget.isEditing && widget.canCreatePromotion,
                        textPrimary: textPrimary,
                        borderColor: borderColor,
                      ),
                      const SizedBox(height: 8),
                      _buildKindRadioOption(
                        kind: PromotionHubKind.voucher,
                        label: 'Khuyến mãi theo voucher',
                        enabled: !widget.isEditing && widget.canCreateVoucher,
                        textPrimary: textPrimary,
                        borderColor: borderColor,
                      ),
                      const SizedBox(height: 18),

                      // 2. Tên chương trình
                      _buildFieldLabel('Tên chương trình', textSecondary),
                      const SizedBox(height: 6),
                      TextFormField(
                        key: const ValueKey('unified_promo_name_field'),
                        controller: _nameCtrl,
                        style: TextStyle(fontSize: 13.5, color: textPrimary),
                        decoration: _pillInputDecoration(
                          hintText: 'Nhập tên chương trình',
                          isDark: isDark,
                          borderColor: borderColor,
                          textSecondary: textSecondary,
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Vui lòng nhập tên chương trình.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // 3. Ngày bắt đầu & Ngày kết thúc
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildFieldLabel('Ngày bắt đầu', textSecondary),
                                const SizedBox(height: 6),
                                _buildDatePickerPill(
                                  value: _dateFormat.format(_startDate),
                                  onTap: () => _pickDate(isStart: true),
                                  isDark: isDark,
                                  borderColor: borderColor,
                                  textPrimary: textPrimary,
                                  textSecondary: textSecondary,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildFieldLabel('Ngày kết thúc', textSecondary),
                                const SizedBox(height: 6),
                                _buildDatePickerPill(
                                  value: _dateFormat.format(_endDate),
                                  onTap: () => _pickDate(isStart: false),
                                  isDark: isDark,
                                  borderColor: borderColor,
                                  textPrimary: textPrimary,
                                  textSecondary: textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Divider(height: 1, color: borderColor),
                      ),

                      // 4. Cấu hình động theo Radio
                      if (_selectedKind == PromotionHubKind.product)
                        _buildProductConfigSection(
                          isDark: isDark,
                          borderColor: borderColor,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        )
                      else if (_selectedKind == PromotionHubKind.order)
                        _buildOrderConfigSection(
                          isDark: isDark,
                          borderColor: borderColor,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        )
                      else
                        _buildVoucherConfigSection(
                          isDark: isDark,
                          borderColor: borderColor,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: borderColor)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AppButton(
                    label: 'Hủy',
                    variant: AppButtonVariant.outline,
                    onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 10),
                  AppButton(
                    label: widget.isEditing ? 'Lưu thay đổi' : 'Tạo chương trình',
                    variant: AppButtonVariant.primary,
                    isLoading: _isSubmitting,
                    onPressed: _isSubmitting ? null : _handleSubmit,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String text, Color color) {
    return Text(
      text,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color),
    );
  }

  Widget _buildKindRadioOption({
    required PromotionHubKind kind,
    required String label,
    required bool enabled,
    required Color textPrimary,
    required Color borderColor,
  }) {
    final isSelected = _selectedKind == kind;
    return InkWell(
      key: ValueKey('unified_promo_kind_${kind.name}'),
      onTap: enabled
          ? () {
              setState(() => _selectedKind = kind);
              if (kind == PromotionHubKind.product) {
                _loadCatalogProducts();
              }
            }
          : null,
      borderRadius: BorderRadius.circular(10),
      child: Opacity(
        opacity: enabled || isSelected ? 1.0 : 0.45,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? textPrimary : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? textPrimary : borderColor,
                    width: 1.6,
                  ),
                ),
                child: isSelected
                    ? Center(
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDatePickerPill({
    required String value,
    required VoidCallback onTap,
    required bool isDark,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_outlined, size: 16, color: textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                value,
                style: TextStyle(fontSize: 13.5, color: textPrimary),
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscountTypeToggle({
    required String current,
    required ValueChanged<String> onChanged,
    required bool isDark,
    required Color borderColor,
    required Color textSecondary,
  }) {
    final bg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
    Widget chip(String value, String label) {
      final selected = current == value;
      return InkWell(
        onTap: () => onChanged(value),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? (isDark ? const Color(0xFF0F172A) : Colors.white) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.primary : textSecondary,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          chip('PERCENTAGE', 'Theo %'),
          chip('FIXED_AMOUNT', 'Theo VNĐ'),
        ],
      ),
    );
  }

  Widget _buildProductConfigSection({
    required bool isDark,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final query = _variantSearchCtrl.text.trim().toLowerCase();
    final allVariants = <({int variantId, String productName, String variantName})>[];
    for (final p in _catalogProducts) {
      for (final v in p.variants) {
        if (v.variantId != null && v.variantId! > 0) {
          allVariants.add((
            variantId: v.variantId!,
            productName: p.name,
            variantName: v.variantName,
          ));
        }
      }
    }

    final filteredVariants = query.isEmpty
        ? allVariants
        : allVariants
            .where((v) =>
                v.productName.toLowerCase().contains(query) ||
                v.variantName.toLowerCase().contains(query))
            .toList();

    final selectedItems = allVariants
        .where((v) => _selectedVariantIds.contains(v.variantId))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cấu hình khuyến mãi sản phẩm',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 14),

        _buildFieldLabel('Sản phẩm áp dụng', textSecondary),
        const SizedBox(height: 6),
        InkWell(
          onTap: () => setState(() => _isVariantPickerExpanded = !_isVariantPickerExpanded),
          borderRadius: BorderRadius.circular(24),
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: _isVariantPickerExpanded ? AppColors.primary : borderColor,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _selectedVariantIds.isEmpty
                        ? 'Chọn sản phẩm'
                        : 'Đã chọn ${_selectedVariantIds.length} biến thể sản phẩm',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: _selectedVariantIds.isEmpty
                          ? textSecondary.withValues(alpha: 0.7)
                          : textPrimary,
                      fontWeight: _selectedVariantIds.isEmpty
                          ? FontWeight.normal
                          : FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  _isVariantPickerExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: textSecondary,
                ),
              ],
            ),
          ),
        ),

        if (selectedItems.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: selectedItems.take(8).map((item) {
              return InputChip(
                label: Text(
                  '${item.productName} (${item.variantName})',
                  style: const TextStyle(fontSize: 11.5),
                  overflow: TextOverflow.ellipsis,
                ),
                onDeleted: () => setState(() => _selectedVariantIds.remove(item.variantId)),
                visualDensity: VisualDensity.compact,
              );
            }).toList(),
          ),
        ],

        if (_isVariantPickerExpanded) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _variantSearchCtrl,
                  style: TextStyle(fontSize: 13, color: textPrimary),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Tìm nhanh tên sản phẩm / phiên bản...',
                    prefixIcon: Icon(Icons.search_rounded, size: 17, color: textSecondary),
                    filled: true,
                    fillColor: isDark ? AppColors.darkCard : Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: borderColor),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                if (_loadingCatalog)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else if (filteredVariants.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'Không tìm thấy sản phẩm phù hợp.',
                      style: TextStyle(fontSize: 12.5, color: textSecondary),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 190),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: filteredVariants.length,
                      itemBuilder: (_, idx) {
                        final item = filteredVariants[idx];
                        final checked = _selectedVariantIds.contains(item.variantId);
                        return CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: checked,
                          title: Text(
                            item.productName,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            item.variantName,
                            style: TextStyle(fontSize: 11.5, color: textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onChanged: (val) {
                            setState(() {
                              if (val == true) {
                                _selectedVariantIds.add(item.variantId);
                              } else {
                                _selectedVariantIds.remove(item.variantId);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildFieldLabel(
              _productDiscountType == 'PERCENTAGE'
                  ? 'Phần trăm giảm giá (%)'
                  : 'Số tiền giảm (VNĐ)',
              textSecondary,
            ),
            _buildDiscountTypeToggle(
              current: _productDiscountType,
              onChanged: (t) => setState(() {
                _productDiscountType = t;
                _productDiscountValueCtrl.clear();
              }),
              isDark: isDark,
              borderColor: borderColor,
              textSecondary: textSecondary,
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          key: const ValueKey('unified_product_discount_field'),
          controller: _productDiscountValueCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: _productDiscountType == 'PERCENTAGE'
              ? [FilteringTextInputFormatter.digitsOnly]
              : [CurrencyInputFormatter()],
          style: TextStyle(fontSize: 13.5, color: textPrimary),
          decoration: _pillInputDecoration(
            hintText: _productDiscountType == 'PERCENTAGE' ? '10' : '500,000',
            isDark: isDark,
            borderColor: borderColor,
            textSecondary: textSecondary,
          ),
          validator: (val) {
            if (_selectedKind != PromotionHubKind.product) return null;
            final n = _parseNumber(val ?? '');
            if (n == null || n <= 0) return 'Vui lòng nhập mức giảm hợp lệ.';
            if (_productDiscountType == 'PERCENTAGE' && n > 100) {
              return 'Tối đa 100%.';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildOrderConfigSection({
    required bool isDark,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cấu hình khuyến mãi tự động theo hóa đơn',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildFieldLabel(
              _productDiscountType == 'PERCENTAGE'
                  ? 'Phần trăm giảm giá (%)'
                  : 'Số tiền giảm (VNĐ)',
              textSecondary,
            ),
            _buildDiscountTypeToggle(
              current: _productDiscountType,
              onChanged: (t) => setState(() {
                _productDiscountType = t;
                _productDiscountValueCtrl.clear();
                if (t == 'FIXED_AMOUNT') {
                  _orderMaxDiscountCtrl.clear();
                }
              }),
              isDark: isDark,
              borderColor: borderColor,
              textSecondary: textSecondary,
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _productDiscountValueCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: _productDiscountType == 'FIXED_AMOUNT'
              ? [CurrencyInputFormatter()]
              : [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
          style: TextStyle(fontSize: 13.5, color: textPrimary),
          decoration: _pillInputDecoration(
            hintText: _productDiscountType == 'PERCENTAGE' ? 'VD: 10' : 'VD: 500,000',
            isDark: isDark,
            borderColor: borderColor,
            textSecondary: textSecondary,
          ),
          validator: (val) {
            if (_selectedKind != PromotionHubKind.order) return null;
            final n = _parseNumber(val ?? '');
            if (n == null || n <= 0) return 'Vui lòng nhập mức giảm hợp lệ.';
            if (_productDiscountType == 'PERCENTAGE' && n > 100) {
              return 'Tối đa 100%.';
            }
            return null;
          },
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Đơn tối thiểu (sau KM sản phẩm)', textSecondary),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _orderMinOrderCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [CurrencyInputFormatter()],
                    style: TextStyle(fontSize: 13.5, color: textPrimary),
                    decoration: _pillInputDecoration(
                      hintText: 'VD: 5,000,000 (0 = không giới hạn)',
                      isDark: isDark,
                      borderColor: borderColor,
                      textSecondary: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (_productDiscountType == 'PERCENTAGE') ...[
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldLabel('Giảm tối đa (VNĐ, tùy chọn)', textSecondary),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _orderMaxDiscountCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [CurrencyInputFormatter()],
                      style: TextStyle(fontSize: 13.5, color: textPrimary),
                      decoration: _pillInputDecoration(
                        hintText: 'VD: 500,000',
                        isDark: isDark,
                        borderColor: borderColor,
                        textSecondary: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildVoucherConfigSection({
    required bool isDark,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cấu hình voucher',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 14),

        // Mã voucher
        _buildFieldLabel('Mã voucher', textSecondary),
        const SizedBox(height: 6),
        TextFormField(
          key: const ValueKey('unified_voucher_code_field'),
          controller: _voucherCodeCtrl,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_-]')),
          ],
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          decoration: _pillInputDecoration(
            hintText: 'NOEL100K',
            isDark: isDark,
            borderColor: borderColor,
            textSecondary: textSecondary,
            suffixIcon: IconButton(
              tooltip: 'Sinh mã ngẫu nhiên',
              onPressed: _generateRandomVoucherCode,
              icon: const Icon(Icons.auto_awesome_outlined, size: 18),
            ),
          ),
          validator: (val) {
            if (_selectedKind != PromotionHubKind.voucher) return null;
            if (val == null || val.trim().length < 3) {
              return 'Mã voucher cần tối thiểu 3 ký tự.';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),

        // Số tiền giảm / Phần trăm giảm
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildFieldLabel(
              _voucherDiscountType == 'PERCENTAGE'
                  ? 'Phần trăm giảm giá (%)'
                  : 'Số tiền giảm (VNĐ)',
              textSecondary,
            ),
            _buildDiscountTypeToggle(
              current: _voucherDiscountType,
              onChanged: (t) => setState(() {
                _voucherDiscountType = t;
                _voucherDiscountValueCtrl.clear();
              }),
              isDark: isDark,
              borderColor: borderColor,
              textSecondary: textSecondary,
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          key: const ValueKey('unified_voucher_discount_field'),
          controller: _voucherDiscountValueCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: _voucherDiscountType == 'PERCENTAGE'
              ? [FilteringTextInputFormatter.digitsOnly]
              : [CurrencyInputFormatter()],
          style: TextStyle(fontSize: 13.5, color: textPrimary),
          decoration: _pillInputDecoration(
            hintText: _voucherDiscountType == 'PERCENTAGE' ? '10' : '100,000',
            isDark: isDark,
            borderColor: borderColor,
            textSecondary: textSecondary,
          ),
          validator: (val) {
            if (_selectedKind != PromotionHubKind.voucher) return null;
            final n = _parseNumber(val ?? '');
            if (n == null || n <= 0) return 'Vui lòng nhập mức giảm hợp lệ.';
            if (_voucherDiscountType == 'PERCENTAGE' && n > 100) {
              return 'Tối đa 100%.';
            }
            return null;
          },
        ),

        if (_voucherDiscountType == 'PERCENTAGE') ...[
          const SizedBox(height: 14),
          _buildFieldLabel('Giảm tối đa (VNĐ)', textSecondary),
          const SizedBox(height: 6),
          TextFormField(
            controller: _voucherMaxDiscountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [CurrencyInputFormatter()],
            style: TextStyle(fontSize: 13.5, color: textPrimary),
            decoration: _pillInputDecoration(
              hintText: '300,000 (để trống nếu không giới hạn)',
              isDark: isDark,
              borderColor: borderColor,
              textSecondary: textSecondary,
            ),
          ),
        ],

        const SizedBox(height: 16),
        _buildFieldLabel('Giá trị đơn hàng tối thiểu (VNĐ)', textSecondary),
        const SizedBox(height: 6),
        TextFormField(
          key: const ValueKey('unified_voucher_min_order_field'),
          controller: _voucherMinOrderCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [CurrencyInputFormatter()],
          style: TextStyle(fontSize: 13.5, color: textPrimary),
          decoration: _pillInputDecoration(
            hintText: '1,000,000',
            isDark: isDark,
            borderColor: borderColor,
            textSecondary: textSecondary,
          ),
        ),

        const SizedBox(height: 16),
        _buildFieldLabel('Số lượt sử dụng', textSecondary),
        const SizedBox(height: 6),
        TextFormField(
          key: const ValueKey('unified_voucher_usage_limit_field'),
          controller: _voucherUsageLimitCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: TextStyle(fontSize: 13.5, color: textPrimary),
          decoration: _pillInputDecoration(
            hintText: '100',
            isDark: isDark,
            borderColor: borderColor,
            textSecondary: textSecondary,
          ),
        ),

        const SizedBox(height: 12),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: _voucherIsPublic,
          activeThumbColor: AppColors.primary,
          title: Text(
            'Hiển thị công khai trên kho voucher',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
          subtitle: Text(
            'Tắt tùy chọn này nếu đây là mã thưởng riêng tư (khảo sát / quà tặng).',
            style: TextStyle(fontSize: 11.5, color: textSecondary),
          ),
          onChanged: (val) => setState(() => _voucherIsPublic = val),
        ),
      ],
    );
  }
}
