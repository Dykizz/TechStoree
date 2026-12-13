import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/order_promotion.dart';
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

/// Hộp thoại Tạo / Chỉnh sửa ưu đãi con thuộc 1 Đợt khuyến mãi cha.
/// Hỗ trợ 3 loại riêng biệt: KM Sản phẩm, KM Hóa đơn và Voucher (kế thừa thời gian từ Đợt cha).
class UnifiedPromotionFormDialog extends StatefulWidget {
  final int campaignId;
  final String? campaignCode;
  final String? campaignName;
  final PromotionHubKind initialKind;
  final Promotion? existingPromotion;
  final OrderPromotion? existingOrderPromotion;
  final Voucher? existingVoucher;
  final bool canCreatePromotion;
  final bool canCreateVoucher;
  final VoidCallback onSaved;

  const UnifiedPromotionFormDialog({
    super.key,
    required this.campaignId,
    this.campaignCode,
    this.campaignName,
    required this.initialKind,
    this.existingPromotion,
    this.existingOrderPromotion,
    this.existingVoucher,
    this.canCreatePromotion = true,
    this.canCreateVoucher = true,
    required this.onSaved,
  });

  bool get isEditing =>
      existingPromotion != null ||
      existingOrderPromotion != null ||
      existingVoucher != null;

  @override
  State<UnifiedPromotionFormDialog> createState() =>
      _UnifiedPromotionFormDialogState();
}

class _UnifiedPromotionFormDialogState
    extends State<UnifiedPromotionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _numberFormat = NumberFormat('#,###', 'en_US');

  late PromotionHubKind _selectedKind;

  // Trường chung
  final _nameCtrl = TextEditingController();

  // Trường Khuyến mãi sản phẩm / hóa đơn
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
  final _voucherLimitPerUserCtrl = TextEditingController(text: '1');
  bool _voucherIsPublic = true;

  bool _isSubmitting = false;

  bool get _isCampaignEnded {
    if (widget.existingPromotion != null) {
      return widget.existingPromotion!.status.toUpperCase() == 'EXPIRED';
    }
    if (widget.existingOrderPromotion != null) {
      return widget.existingOrderPromotion!.status.toUpperCase() == 'EXPIRED';
    }
    if (widget.existingVoucher != null) {
      return widget.existingVoucher!.status.toUpperCase() == 'EXPIRED';
    }
    return false;
  }

  bool get _canEditProductDiscount {
    final existing = widget.existingPromotion;
    if (existing == null) return true;
    if (_isCampaignEnded) return false;
    return !existing.isActive ||
        existing.usedCount == 0 ||
        existing.status.toUpperCase() == 'UPCOMING';
  }

  bool get _canEditOrderRules {
    final existing = widget.existingOrderPromotion;
    if (existing == null) return true;
    if (_isCampaignEnded) return false;
    return !existing.isActive ||
        existing.usedCount == 0 ||
        existing.status.toUpperCase() == 'UPCOMING';
  }

  bool get _canEditVoucherCore {
    final existing = widget.existingVoucher;
    if (existing == null) return true;
    if (_isCampaignEnded) return false;
    return existing.usedCount == 0 && existing.totalClaimedCount == 0;
  }

  String? get _lockReasonText {
    if (!widget.isEditing) return null;
    if (_isCampaignEnded) {
      return 'Đợt khuyến mãi đã kết thúc nên toàn bộ thông tin chỉ xem, không thể chỉnh sửa.';
    }
    if (widget.existingPromotion != null && !_canEditProductDiscount) {
      final used = widget.existingPromotion!.usedCount;
      return 'Mức giảm đang bị khóa vì ưu đãi đang hoạt động và đã có $used đơn hàng áp dụng. Hãy tạm dừng ưu đãi (hoặc đợt cha) để đổi mức giảm; bạn vẫn có thể sửa tên và danh sách sản phẩm.';
    }
    if (widget.existingOrderPromotion != null && !_canEditOrderRules) {
      final used = widget.existingOrderPromotion!.usedCount;
      return 'Mức giảm và điều kiện đơn tối thiểu đang bị khóa vì ưu đãi đang hoạt động và đã có $used đơn hàng áp dụng. Hãy tạm dừng ưu đãi (hoặc đợt cha) để thay đổi.';
    }
    if (widget.existingVoucher != null && !_canEditVoucherCore) {
      final v = widget.existingVoucher!;
      return 'Mã voucher và mức giảm đang bị khóa vì đã có ${v.totalClaimedCount} lượt lưu ví và ${v.usedCount} lượt sử dụng. Bạn vẫn có thể sửa tiêu đề, đơn tối thiểu, giới hạn lượt dùng (≥ ${v.usedCount}), giới hạn mỗi khách và trạng thái hiển thị.';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _selectedKind = widget.existingOrderPromotion != null
        ? PromotionHubKind.order
        : (widget.existingPromotion != null
            ? PromotionHubKind.product
            : (widget.existingVoucher != null
                ? PromotionHubKind.voucher
                : widget.initialKind));

    if (widget.existingPromotion != null) {
      final p = widget.existingPromotion!;
      _nameCtrl.text = p.name;
      _productDiscountType = p.discountType;
      _productDiscountValueCtrl.text = p.discountType == 'PERCENTAGE'
          ? _formatPlainNumber(p.discountValue)
          : _numberFormat.format(p.discountValue.round());
      _selectedVariantIds.addAll(
        p.variantIds.isNotEmpty
            ? p.variantIds
            : p.variants.map((v) => v.variantId),
      );
    } else if (widget.existingOrderPromotion != null) {
      final op = widget.existingOrderPromotion!;
      _nameCtrl.text = op.name;
      _productDiscountType = op.discountType;
      _productDiscountValueCtrl.text = op.discountType == 'PERCENTAGE'
          ? _formatPlainNumber(op.discountValue)
          : _numberFormat.format(op.discountValue.round());
      _orderMinOrderCtrl.text = op.minOrderValue > 0
          ? _numberFormat.format(op.minOrderValue.round())
          : '';
      _orderMaxDiscountCtrl.text = op.maxDiscountAmount != null
          ? _numberFormat.format(op.maxDiscountAmount!.round())
          : '';
    } else if (widget.existingVoucher != null) {
      final v = widget.existingVoucher!;
      _nameCtrl.text = v.title;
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
      _voucherLimitPerUserCtrl.text = v.limitPerUser.toString();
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
    _voucherLimitPerUserCtrl.dispose();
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

  String _buildAutoPromotionName({
    double? discountValue,
    double? minOrderValue,
    double? maxDiscountValue,
  }) {
    if (_selectedKind == PromotionHubKind.product) {
      final discountVal = discountValue ?? _parseNumber(_productDiscountValueCtrl.text) ?? 0;
      if (discountVal <= 0) return '';
      final discountPart = _productDiscountType == 'PERCENTAGE'
          ? 'Giảm ${_formatPlainNumber(discountVal)}%'
          : 'Giảm ${_numberFormat.format(discountVal.round())}₫';
      final count = _selectedVariantIds.length;
      return count > 0 ? '$discountPart cho $count sản phẩm' : discountPart;
    }

    final isVoucher = _selectedKind == PromotionHubKind.voucher;
    final discountType = isVoucher ? _voucherDiscountType : _productDiscountType;
    final discountVal = discountValue ??
        _parseNumber(
          isVoucher ? _voucherDiscountValueCtrl.text : _productDiscountValueCtrl.text,
        ) ??
        0;
    if (discountVal <= 0) return '';

    final minOrderVal = minOrderValue ??
        _parseNumber(isVoucher ? _voucherMinOrderCtrl.text : _orderMinOrderCtrl.text) ??
        0;
    final maxDiscountVal = maxDiscountValue ??
        (discountType == 'PERCENTAGE'
            ? _parseNumber(
                isVoucher ? _voucherMaxDiscountCtrl.text : _orderMaxDiscountCtrl.text,
              )
            : null);

    final discountPart = discountType == 'PERCENTAGE'
        ? 'Giảm ${_formatPlainNumber(discountVal)}%'
        : 'Giảm ${_numberFormat.format(discountVal.round())}₫';
    final maxPart = (maxDiscountVal != null && maxDiscountVal > 0)
        ? ' (tối đa ${_numberFormat.format(maxDiscountVal.round())}₫)'
        : '';
    final orderPart = minOrderVal > 0
        ? ' đơn từ ${_numberFormat.format(minOrderVal.round())}₫'
        : ' cho mọi đơn hàng';

    return '$discountPart$maxPart$orderPart';
  }

  void _generateRandomVoucherCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random();
    final suffix = List.generate(5, (_) => chars[rnd.nextInt(chars.length)]).join();
    setState(() {
      _voucherCodeCtrl.text = 'TECH$suffix';
    });
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;

    setState(() => _isSubmitting = true);
    try {
      if (_selectedKind == PromotionHubKind.product) {
        if (_selectedVariantIds.isEmpty) {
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

        final existing = widget.existingPromotion;
        final resolvedName = _nameCtrl.text.trim().isNotEmpty
            ? _nameCtrl.text.trim()
            : _buildAutoPromotionName(discountValue: discountVal);
        final promo = Promotion(
          promotionId: existing?.promotionId ?? 0,
          campaignId: existing?.campaignId ?? widget.campaignId,
          name: resolvedName,
          description: existing?.description ?? '',
          discountType: _productDiscountType,
          discountValue: discountVal,
          isActive: existing?.isActive ?? true,
          createdAt: existing?.createdAt ?? DateTime.now(),
          status: existing?.status ?? 'ACTIVE',
          variantCount: _selectedVariantIds.length,
          variantIds: _selectedVariantIds.toList(),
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
                    ? 'Cập nhật khuyến mãi sản phẩm thành công!'
                    : 'Tạo khuyến mãi sản phẩm thành công!'),
          );
          widget.onSaved();
          Navigator.of(context).pop(true);
        } else {
          AppToast.error(
            context,
            res.message.isNotEmpty ? res.message : 'Lưu khuyến mãi sản phẩm thất bại.',
          );
        }
      } else if (_selectedKind == PromotionHubKind.order) {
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

        final minOrderVal = _parseNumber(_orderMinOrderCtrl.text) ?? 0;
        final maxDiscountVal = _productDiscountType == 'PERCENTAGE'
            ? _parseNumber(_orderMaxDiscountCtrl.text)
            : null;
        if (maxDiscountVal != null && maxDiscountVal <= 0) {
          AppToast.warning(context, 'Mức giảm tối đa phải lớn hơn 0.');
          setState(() => _isSubmitting = false);
          return;
        }

        final existing = widget.existingOrderPromotion;
        final resolvedName = _nameCtrl.text.trim().isNotEmpty
            ? _nameCtrl.text.trim()
            : _buildAutoPromotionName(
                discountValue: discountVal,
                minOrderValue: minOrderVal,
                maxDiscountValue: maxDiscountVal,
              );
        final orderPromo = OrderPromotion(
          orderPromotionId: existing?.orderPromotionId ?? 0,
          campaignId: existing?.campaignId ?? widget.campaignId,
          name: resolvedName,
          description: existing?.description ?? '',
          minOrderValue: minOrderVal,
          maxDiscountAmount: maxDiscountVal,
          discountType: _productDiscountType,
          discountValue: discountVal,
          isActive: existing?.isActive ?? true,
          createdAt: existing?.createdAt ?? DateTime.now(),
          status: existing?.status ?? 'ACTIVE',
        );

        final res = existing != null
            ? await apiService.updateOrderPromotion(existing.orderPromotionId, orderPromo, token: token)
            : await apiService.createOrderPromotion(orderPromo, token: token);

        if (!mounted) return;
        if (res.success) {
          AppToast.success(
            context,
            res.message.isNotEmpty
                ? res.message
                : (existing != null
                    ? 'Cập nhật khuyến mãi hóa đơn thành công!'
                    : 'Tạo khuyến mãi hóa đơn thành công!'),
          );
          widget.onSaved();
          Navigator.of(context).pop(true);
        } else {
          AppToast.error(
            context,
            res.message.isNotEmpty ? res.message : 'Lưu khuyến mãi hóa đơn thất bại.',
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
        final limitPerUser = _parseInt(_voucherLimitPerUserCtrl.text) ?? 1;
        if (limitPerUser <= 0) {
          AppToast.warning(context, 'Giới hạn mỗi khách phải tối thiểu 1 lần.');
          setState(() => _isSubmitting = false);
          return;
        }

        final existing = widget.existingVoucher;
        final resolvedTitle = _nameCtrl.text.trim().isNotEmpty
            ? _nameCtrl.text.trim()
            : _buildAutoPromotionName(
                discountValue: discountVal,
                minOrderValue: minOrder,
                maxDiscountValue: maxDiscount,
              );
        final voucher = Voucher(
          voucherId: existing?.voucherId ?? 0,
          campaignId: existing?.campaignId ?? widget.campaignId,
          code: code,
          title: resolvedTitle,
          description: existing?.description,
          discountType: _voucherDiscountType,
          discountValue: discountVal,
          minOrderValue: minOrder,
          maxDiscountAmount: maxDiscount,
          usageLimit: (usageLimit != null && usageLimit > 0) ? usageLimit : null,
          usedCount: existing?.usedCount ?? 0,
          limitPerUser: limitPerUser,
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
              padding: const EdgeInsets.fromLTRB(24, 18, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isEditing
                              ? 'Chỉnh sửa ${_kindDisplayTitle(_selectedKind)}'
                              : 'Thêm ${_kindDisplayTitle(_selectedKind)}',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Đợt: ${widget.campaignCode ?? 'CT${widget.campaignId.toString().padLeft(4, '0')}'}'
                          '${(widget.campaignName != null && widget.campaignName!.isNotEmpty) ? ' — ${widget.campaignName}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: textSecondary,
                          ),
                        ),
                      ],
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
            Divider(height: 1, color: borderColor),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Chọn loại ưu đãi (dạng pill ngang gọn)
                      _buildKindSelectorBar(
                        isDark: isDark,
                        borderColor: borderColor,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                      if (_lockReasonText != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          key: const ValueKey('promotion_edit_lock_banner'),
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: isDark ? 0.16 : 0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.warning.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.lock_outline_rounded,
                                size: 17,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _lockReasonText!,
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    color: textPrimary,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // 2. Nhập thông số áp dụng (đặt trước để hỗ trợ tự sinh tên)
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

                      const SizedBox(height: 16),

                      // 3. Tên / Tiêu đề ưu đãi (đặt sau để tự sinh theo mức giảm & điều kiện)
                      _buildFieldLabel(
                        _selectedKind == PromotionHubKind.voucher
                            ? 'Tiêu đề voucher (tùy chọn)'
                            : 'Tên ưu đãi (tùy chọn)',
                        textSecondary,
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        key: const ValueKey('unified_promo_name_field'),
                        controller: _nameCtrl,
                        enabled: !_isCampaignEnded,
                        style: TextStyle(fontSize: 13.5, color: textPrimary),
                        decoration: _pillInputDecoration(
                          hintText: 'Để trống để tự sinh theo mức giảm & điều kiện',
                          isDark: isDark,
                          borderColor: borderColor,
                          textSecondary: textSecondary,
                          suffixIcon: _isCampaignEnded
                              ? null
                              : IconButton(
                                  key: const ValueKey('auto_order_promo_name_btn'),
                                  tooltip: 'Tự sinh tên từ thông số vừa nhập',
                                  onPressed: () {
                                    final generated = _buildAutoPromotionName();
                                    if (generated.isEmpty) {
                                      AppToast.warning(
                                        context,
                                        'Hãy nhập mức giảm ở trên trước để tự sinh tên.',
                                      );
                                      return;
                                    }
                                    setState(() => _nameCtrl.text = generated);
                                  },
                                  icon: const Icon(
                                    Icons.auto_awesome_outlined,
                                    size: 18,
                                  ),
                                ),
                        ),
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
                    label: _isCampaignEnded ? 'Đóng' : 'Hủy',
                    variant: AppButtonVariant.outline,
                    onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                  ),
                  if (!_isCampaignEnded) ...[
                    const SizedBox(width: 10),
                    AppButton(
                      label: widget.isEditing ? 'Lưu thay đổi' : 'Thêm vào đợt',
                      variant: AppButtonVariant.primary,
                      isLoading: _isSubmitting,
                      onPressed: _isSubmitting ? null : _handleSubmit,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _kindDisplayTitle(PromotionHubKind kind) {
    switch (kind) {
      case PromotionHubKind.product:
        return 'ưu đãi sản phẩm';
      case PromotionHubKind.order:
        return 'ưu đãi hóa đơn';
      case PromotionHubKind.voucher:
        return 'voucher';
    }
  }

  Widget _buildFieldLabel(String text, Color color) {
    return Text(
      text,
      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: color),
    );
  }

  Widget _buildKindSelectorBar({
    required bool isDark,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    if (widget.isEditing) {
      final label = _selectedKind == PromotionHubKind.product
          ? 'Ưu đãi sản phẩm'
          : (_selectedKind == PromotionHubKind.order
              ? 'Ưu đãi tự động theo hóa đơn'
              : 'Mã voucher');
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.1),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          'Loại: $label',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      );
    }

    final bg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
    Widget buildPill(PromotionHubKind kind, String label, bool enabled) {
      final selected = _selectedKind == kind;
      return Expanded(
        child: InkWell(
          key: ValueKey('unified_promo_kind_${kind.name}'),
          onTap: enabled
              ? () {
                  setState(() => _selectedKind = kind);
                  if (kind == PromotionHubKind.product) {
                    _loadCatalogProducts();
                  }
                }
              : null,
          borderRadius: BorderRadius.circular(999),
          child: Opacity(
            opacity: enabled || selected ? 1.0 : 0.4,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? (isDark ? AppColors.darkCard : Colors.white)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                boxShadow: selected && !isDark
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 6,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.primary : textSecondary,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          buildPill(PromotionHubKind.product, 'Sản phẩm', widget.canCreatePromotion),
          buildPill(PromotionHubKind.order, 'Hóa đơn', widget.canCreatePromotion),
          buildPill(PromotionHubKind.voucher, 'Voucher', widget.canCreateVoucher),
        ],
      ),
    );
  }

  Widget _buildDiscountTypeToggle({
    required String current,
    required ValueChanged<String>? onChanged,
    required bool isDark,
    required Color borderColor,
    required Color textSecondary,
  }) {
    final bg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
    final enabled = onChanged != null;
    Widget chip(String value, String label) {
      final selected = current == value;
      return InkWell(
        onTap: enabled ? () => onChanged(value) : null,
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

    return Opacity(
      opacity: enabled ? 1.0 : 0.55,
      child: Container(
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
    final allVariants = <({int variantId, String productName, String variantName, String imageUrl})>[];
    for (final p in _catalogProducts) {
      for (final v in p.variants) {
        if (v.variantId != null && v.variantId! > 0) {
          final img = (v.imageUrl != null && v.imageUrl!.trim().isNotEmpty)
              ? v.imageUrl!.trim()
              : p.imageUrl.trim();
          allVariants.add((
            variantId: v.variantId!,
            productName: p.name,
            variantName: v.variantName,
            imageUrl: img,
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
        _buildFieldLabel('Sản phẩm áp dụng', textSecondary),
        const SizedBox(height: 6),
        InkWell(
          onTap: _isCampaignEnded
              ? null
              : () => setState(() => _isVariantPickerExpanded = !_isVariantPickerExpanded),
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
            children: [
              ...selectedItems.take(6).map((item) {
                return InputChip(
                  label: Text(
                    '${item.productName} (${item.variantName})',
                    style: const TextStyle(fontSize: 11.5),
                    overflow: TextOverflow.ellipsis,
                  ),
                  onDeleted: _isCampaignEnded
                      ? null
                      : () => setState(() => _selectedVariantIds.remove(item.variantId)),
                  visualDensity: VisualDensity.compact,
                );
              }),
              if (selectedItems.length > 6)
                Chip(
                  label: Text(
                    '+${selectedItems.length - 6} biến thể khác',
                    style: TextStyle(fontSize: 11.5, color: textSecondary),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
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
                Row(
                  children: [
                    Expanded(
                      child: TextField(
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
                    ),
                    if (filteredVariants.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          final visibleIds = filteredVariants.map((v) => v.variantId).toSet();
                          final allChecked = visibleIds.every(_selectedVariantIds.contains);
                          setState(() {
                            if (allChecked) {
                              _selectedVariantIds.removeAll(visibleIds);
                            } else {
                              _selectedVariantIds.addAll(visibleIds);
                            }
                          });
                        },
                        child: Text(
                          filteredVariants.every((v) => _selectedVariantIds.contains(v.variantId))
                              ? 'Bỏ chọn'
                              : 'Chọn tất cả',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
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
                          secondary: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1E293B) : Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: borderColor),
                            ),
                            child: item.imageUrl.isNotEmpty
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(5),
                                    child: Image.network(
                                      item.imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Icon(
                                        Icons.devices_outlined,
                                        size: 16,
                                        color: textSecondary,
                                      ),
                                    ),
                                  )
                                : Icon(
                                    Icons.image_outlined,
                                    size: 16,
                                    color: textSecondary,
                                  ),
                          ),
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
              onChanged: _canEditProductDiscount
                  ? (t) => setState(() {
                        _productDiscountType = t;
                        _productDiscountValueCtrl.clear();
                      })
                  : null,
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
          enabled: _canEditProductDiscount,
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
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildFieldLabel(
              _productDiscountType == 'PERCENTAGE'
                  ? 'Phần trăm giảm (%)'
                  : 'Số tiền giảm (VNĐ)',
              textSecondary,
            ),
            _buildDiscountTypeToggle(
              current: _productDiscountType,
              onChanged: _canEditOrderRules
                  ? (t) => setState(() {
                        _productDiscountType = t;
                        _productDiscountValueCtrl.clear();
                        if (t == 'FIXED_AMOUNT') {
                          _orderMaxDiscountCtrl.clear();
                        }
                      })
                  : null,
              isDark: isDark,
              borderColor: borderColor,
              textSecondary: textSecondary,
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _productDiscountValueCtrl,
          enabled: _canEditOrderRules,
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
                    enabled: _canEditOrderRules,
                    keyboardType: TextInputType.number,
                    inputFormatters: [CurrencyInputFormatter()],
                    style: TextStyle(fontSize: 13.5, color: textPrimary),
                    decoration: _pillInputDecoration(
                      hintText: '0 = mọi đơn',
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
                    _buildFieldLabel('Giảm tối đa (VNĐ)', textSecondary),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _orderMaxDiscountCtrl,
                      enabled: _canEditOrderRules,
                      keyboardType: TextInputType.number,
                      inputFormatters: [CurrencyInputFormatter()],
                      style: TextStyle(fontSize: 13.5, color: textPrimary),
                      decoration: _pillInputDecoration(
                        hintText: 'Không giới hạn',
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
        // Mã voucher
        _buildFieldLabel('Mã voucher', textSecondary),
        const SizedBox(height: 6),
        TextFormField(
          key: const ValueKey('unified_voucher_code_field'),
          controller: _voucherCodeCtrl,
          enabled: _canEditVoucherCore,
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
            suffixIcon: _canEditVoucherCore
                ? IconButton(
                    tooltip: 'Sinh mã ngẫu nhiên',
                    onPressed: _generateRandomVoucherCode,
                    icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                  )
                : const Icon(Icons.lock_outline_rounded, size: 16),
          ),
          validator: (val) {
            if (_selectedKind != PromotionHubKind.voucher) return null;
            if (val == null || val.trim().length < 3) {
              return 'Mã voucher cần tối thiểu 3 ký tự.';
            }
            return null;
          },
        ),
        const SizedBox(height: 14),

        // Mức giảm + Đơn tối thiểu trên cùng hàng (căn thẳng hàng tiêu đề)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 28,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildFieldLabel(
                          _voucherDiscountType == 'PERCENTAGE' ? 'Giảm (%)' : 'Giảm (VNĐ)',
                          textSecondary,
                        ),
                        _buildDiscountTypeToggle(
                          current: _voucherDiscountType,
                          onChanged: _canEditVoucherCore
                              ? (t) => setState(() {
                                    _voucherDiscountType = t;
                                    _voucherDiscountValueCtrl.clear();
                                  })
                              : null,
                          isDark: isDark,
                          borderColor: borderColor,
                          textSecondary: textSecondary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    key: const ValueKey('unified_voucher_discount_field'),
                    controller: _voucherDiscountValueCtrl,
                    enabled: _canEditVoucherCore,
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
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 28,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _buildFieldLabel('Đơn tối thiểu (VNĐ)', textSecondary),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    key: const ValueKey('unified_voucher_min_order_field'),
                    controller: _voucherMinOrderCtrl,
                    enabled: !_isCampaignEnded,
                    keyboardType: TextInputType.number,
                    inputFormatters: [CurrencyInputFormatter()],
                    style: TextStyle(fontSize: 13.5, color: textPrimary),
                    decoration: _pillInputDecoration(
                      hintText: '0 = mọi đơn',
                      isDark: isDark,
                      borderColor: borderColor,
                      textSecondary: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        if (_voucherDiscountType == 'PERCENTAGE') ...[
          const SizedBox(height: 14),
          _buildFieldLabel('Giảm tối đa (VNĐ)', textSecondary),
          const SizedBox(height: 6),
          TextFormField(
            controller: _voucherMaxDiscountCtrl,
            enabled: !_isCampaignEnded,
            keyboardType: TextInputType.number,
            inputFormatters: [CurrencyInputFormatter()],
            style: TextStyle(fontSize: 13.5, color: textPrimary),
            decoration: _pillInputDecoration(
              hintText: 'Không giới hạn (tùy chọn)',
              isDark: isDark,
              borderColor: borderColor,
              textSecondary: textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 14),

        // Tổng lượt sử dụng + Giới hạn mỗi khách trên cùng hàng
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Tổng lượt sử dụng', textSecondary),
                  const SizedBox(height: 6),
                  TextFormField(
                    key: const ValueKey('unified_voucher_usage_limit_field'),
                    controller: _voucherUsageLimitCtrl,
                    enabled: !_isCampaignEnded,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TextStyle(fontSize: 13.5, color: textPrimary),
                    decoration: _pillInputDecoration(
                      hintText: 'Để trống = không giới hạn',
                      isDark: isDark,
                      borderColor: borderColor,
                      textSecondary: textSecondary,
                    ),
                    validator: (val) {
                      if (_selectedKind != PromotionHubKind.voucher) return null;
                      final n = _parseInt(val ?? '');
                      final minUsed = widget.existingVoucher?.usedCount ?? 0;
                      if (n != null && n < minUsed) {
                        return 'Phải ≥ $minUsed lượt đã dùng.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Giới hạn mỗi khách (lần)', textSecondary),
                  const SizedBox(height: 6),
                  TextFormField(
                    key: const ValueKey('unified_voucher_limit_per_user_field'),
                    controller: _voucherLimitPerUserCtrl,
                    enabled: !_isCampaignEnded,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TextStyle(fontSize: 13.5, color: textPrimary),
                    decoration: _pillInputDecoration(
                      hintText: 'VD: 1',
                      isDark: isDark,
                      borderColor: borderColor,
                      textSecondary: textSecondary,
                    ),
                    validator: (val) {
                      if (_selectedKind != PromotionHubKind.voucher) return null;
                      final n = _parseInt(val ?? '');
                      if (n == null || n <= 0) {
                        return 'Tối thiểu 1 lần/khách.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),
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
            'Tắt nếu đây là mã thưởng riêng (khảo sát / quà tặng).',
            style: TextStyle(fontSize: 11.5, color: textSecondary),
          ),
          onChanged: _isCampaignEnded
              ? null
              : (val) => setState(() => _voucherIsPublic = val),
        ),
      ],
    );
  }
}
