import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/models/app_user.dart';
import '../../../core/models/product.dart';
import '../../../core/models/voucher.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';

class _OrderLineDraft {
  final Product product;
  final ProductVariant variant;
  int quantity;
  final TextEditingController qtyCtrl;

  _OrderLineDraft({
    required this.product,
    required this.variant,
  })  : quantity = 1,
        qtyCtrl = TextEditingController(text: '1');

  void setQuantity(int value, {bool syncText = true}) {
    quantity = value;
    if (syncText && qtyCtrl.text != '$value') {
      qtyCtrl.text = '$value';
      qtyCtrl.selection = TextSelection.collapsed(offset: qtyCtrl.text.length);
    }
  }

  void dispose() {
    qtyCtrl.dispose();
  }

  double get effectiveUnitPrice {
    if (variant.hasPromotion &&
        variant.promotion != null &&
        variant.promotion!.hasPromotion &&
        variant.promotion!.promotionalPrice > 0) {
      return variant.promotion!.promotionalPrice;
    }
    return variant.price;
  }

  double get lineTotal => effectiveUnitPrice * quantity;
}

class _VariantSearchOption {
  final Product product;
  final ProductVariant variant;

  const _VariantSearchOption({required this.product, required this.variant});

  String get displayName {
    final vName = variant.variantNameAttr ?? '';
    return vName.isNotEmpty ? '${product.name} - $vName' : product.name;
  }
}

/// Dialog tạo đơn hàng hộ khách hàng (dành cho Admin & Nhân viên bán hàng có quyền Orders.Create).
class CreateOrderDialog extends StatefulWidget {
  const CreateOrderDialog({super.key});

  @override
  State<CreateOrderDialog> createState() => _CreateOrderDialogState();
}

class _CreateOrderDialogState extends State<CreateOrderDialog> {
  final _currencyFormat = NumberFormat('#,###', 'en_US');
  final _formKey = GlobalKey<FormState>();

  final _customerSearchCtrl = TextEditingController();
  final _customerFocusNode = FocusNode();
  final _variantSearchCtrl = TextEditingController();
  final _variantFocusNode = FocusNode();
  final _receiverNameCtrl = TextEditingController();
  final _receiverPhoneCtrl = TextEditingController();
  final _shippingAddressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _voucherCodeCtrl = TextEditingController();
  final _voucherFocusNode = FocusNode();

  bool _isLoadingData = true;
  bool _isSubmitting = false;

  List<AppUser> _customers = [];
  List<_VariantSearchOption> _variantOptions = [];
  List<Voucher> _vouchers = [];

  AppUser? _selectedCustomer;
  bool _showCustomerDropdown = false;
  bool _showVariantDropdown = false;
  bool _showVoucherDropdown = false;

  final List<_OrderLineDraft> _selectedLines = [];
  String _paymentMethod = 'COD';

  Timer? _previewDebounce;
  bool _isPreviewLoading = false;
  String? _previewOrderPromoName;
  double _previewOrderPromoDiscount = 0.0;
  double _previewDiscount = 0.0;
  double? _previewTotal;
  String? _previewVoucherCode;
  String? _previewVoucherMessage;

  @override
  void initState() {
    super.initState();
    _customerFocusNode.addListener(() {
      if (_customerFocusNode.hasFocus && mounted) {
        setState(() => _showCustomerDropdown = true);
      }
    });
    _variantFocusNode.addListener(() {
      if (_variantFocusNode.hasFocus && mounted) {
        setState(() => _showVariantDropdown = true);
      }
    });
    _voucherFocusNode.addListener(() {
      if (_voucherFocusNode.hasFocus && _selectedCustomer != null && mounted) {
        setState(() => _showVoucherDropdown = true);
      }
    });
    _loadInitialData();
  }

  @override
  void dispose() {
    _customerSearchCtrl.dispose();
    _customerFocusNode.dispose();
    _variantSearchCtrl.dispose();
    _variantFocusNode.dispose();
    _receiverNameCtrl.dispose();
    _receiverPhoneCtrl.dispose();
    _shippingAddressCtrl.dispose();
    _notesCtrl.dispose();
    _voucherCodeCtrl.dispose();
    _voucherFocusNode.dispose();
    _previewDebounce?.cancel();
    for (final line in _selectedLines) {
      line.dispose();
    }
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    final api = ApiService();

    try {
      final results = await Future.wait([
        auth.can('Customers.View')
            ? api.getAllCustomers(token: token)
            : Future.value(<AppUser>[]),
        api.getProductsWithVariants(token: token),
        api.getAllVouchers(token: token, status: 'ACTIVE', isActive: true),
      ]);

      final customers = results[0] as List<AppUser>;
      final products = results[1] as List<Product>;
      final vouchers = results[2] as List<Voucher>;

      final options = <_VariantSearchOption>[];
      for (final p in products) {
        if (!p.isActive) continue;
        for (final v in p.variants) {
          if (v.variantId != null && v.isActive && v.stockQuantity > 0) {
            options.add(_VariantSearchOption(product: p, variant: v));
          }
        }
      }

      final activeVouchers = vouchers
          .where((v) => v.usageLimit == null || v.usedCount < v.usageLimit!)
          .toList();

      if (mounted) {
        setState(() {
          _customers = customers.where((c) => !c.isLocked).toList();
          _variantOptions = options;
          _vouchers = activeVouchers;
          _isLoadingData = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingData = false);
        AppToast.error(context, 'Không thể tải dữ liệu khách hàng/sản phẩm.');
      }
    }
  }

  List<AppUser> get _filteredCustomers {
    final q = _customerSearchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _customers.take(8).toList();
    return _customers
        .where((c) =>
            c.fullName.toLowerCase().contains(q) ||
            c.phone.toLowerCase().contains(q) ||
            c.email.toLowerCase().contains(q) ||
            c.userName.toLowerCase().contains(q))
        .take(10)
        .toList();
  }

  List<_VariantSearchOption> get _filteredVariants {
    final q = _variantSearchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _variantOptions.take(10).toList();
    return _variantOptions
        .where((opt) =>
            opt.displayName.toLowerCase().contains(q) ||
            opt.product.sku.toLowerCase().contains(q) ||
            '${opt.variant.variantId}'.contains(q))
        .take(12)
        .toList();
  }

  double get _subtotal =>
      _selectedLines.fold(0.0, (sum, line) => sum + line.lineTotal);

  List<Voucher> get _filteredVouchers {
    final q = _voucherCodeCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _vouchers.take(10).toList();
    return _vouchers
        .where((v) =>
            v.code.toLowerCase().contains(q) ||
            v.title.toLowerCase().contains(q))
        .take(10)
        .toList();
  }

  void _schedulePreview() {
    _previewDebounce?.cancel();
    if (_selectedLines.isEmpty) {
      setState(() {
        _isPreviewLoading = false;
        _previewOrderPromoName = null;
        _previewOrderPromoDiscount = 0.0;
        _previewDiscount = 0.0;
        _previewTotal = null;
        _previewVoucherCode = null;
        _previewVoucherMessage = null;
      });
      return;
    }

    _previewDebounce = Timer(const Duration(milliseconds: 280), _fetchServerPreview);
  }

  Future<void> _fetchServerPreview() async {
    if (!mounted || _selectedLines.isEmpty) return;
    setState(() => _isPreviewLoading = true);

    final token = context.read<AuthProvider>().token;
    final customerId =
        _selectedCustomer != null ? int.tryParse(_selectedCustomer!.id) : null;
    final vCode = customerId != null ? _voucherCodeCtrl.text.trim() : null;

    final res = await ApiService().previewAdminOrder(
      customerUserId: customerId,
      items: _selectedLines
          .map((l) => (variantId: l.variant.variantId!, quantity: l.quantity))
          .toList(),
      voucherCode: vCode,
      token: token,
    );

    if (!mounted) return;
    setState(() {
      _isPreviewLoading = false;
      if (res.success) {
        _previewOrderPromoName = res.orderPromotionName;
        _previewOrderPromoDiscount = res.orderPromotionDiscountAmount;
        _previewDiscount = res.voucherDiscountAmount;
        _previewTotal = res.totalAmount;
        _previewVoucherCode = res.voucherCode;
        _previewVoucherMessage = res.voucherMessage;
      } else {
        _previewOrderPromoName = null;
        _previewOrderPromoDiscount = 0.0;
        _previewDiscount = 0.0;
        _previewTotal = null;
        _previewVoucherCode = null;
        _previewVoucherMessage = res.message;
      }
    });
  }

  void _selectCustomer(AppUser customer) {
    setState(() {
      _selectedCustomer = customer;
      _showCustomerDropdown = false;
      _customerSearchCtrl.clear();
      _receiverNameCtrl.text = customer.fullName;
      if (customer.phone.isNotEmpty) {
        _receiverPhoneCtrl.text = customer.phone;
      }
      if ((customer.address ?? '').isNotEmpty) {
        _shippingAddressCtrl.text = customer.address!;
      }
    });
    _schedulePreview();
  }

  void _clearSelectedCustomer() {
    setState(() {
      _selectedCustomer = null;
      _voucherCodeCtrl.clear();
      _previewDiscount = 0.0;
      _previewTotal = null;
      _previewVoucherCode = null;
      _previewVoucherMessage = null;
    });
    _schedulePreview();
  }

  void _addVariant(_VariantSearchOption option) {
    final variantId = option.variant.variantId!;
    final existingIdx =
        _selectedLines.indexWhere((l) => l.variant.variantId == variantId);

    setState(() {
      _showVariantDropdown = false;
      _variantSearchCtrl.clear();
      if (existingIdx >= 0) {
        final existing = _selectedLines[existingIdx];
        if (existing.quantity < existing.variant.stockQuantity) {
          existing.setQuantity(existing.quantity + 1);
        } else {
          AppToast.warning(
            context,
            'Đã đạt tối đa tồn kho (${existing.variant.stockQuantity}).',
          );
        }
      } else {
        _selectedLines.add(
          _OrderLineDraft(product: option.product, variant: option.variant),
        );
      }
    });
    _schedulePreview();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedLines.isEmpty) {
      AppToast.warning(context, 'Vui lòng chọn ít nhất một sản phẩm.');
      return;
    }

    setState(() => _isSubmitting = true);
    final token = context.read<AuthProvider>().token;
    final customerId =
        _selectedCustomer != null ? int.tryParse(_selectedCustomer!.id) : null;

    final result = await ApiService().createAdminOrder(
      customerUserId: customerId,
      items: _selectedLines
          .map((l) => (variantId: l.variant.variantId!, quantity: l.quantity))
          .toList(),
      voucherCode: customerId != null ? _voucherCodeCtrl.text.trim() : null,
      receiverName: _receiverNameCtrl.text.trim(),
      receiverPhone: _receiverPhoneCtrl.text.trim(),
      shippingAddress: _shippingAddressCtrl.text.trim(),
      notes: _notesCtrl.text.trim(),
      paymentMethod: _paymentMethod,
      token: token,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result.success) {
      AppToast.success(context, result.message);
      Navigator.of(context).pop(result.order);
    } else {
      AppToast.error(context, result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final surface = isDark ? AppColors.darkCard : AppColors.lightCard;
    final cardBg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final border = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Container(
        width: 880,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(border, textPrimary, textSecondary),
            if (_isLoadingData)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 64),
                child: CircularProgressIndicator(),
              )
            else
              Flexible(
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppTokens.space20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildCustomerSection(
                          isDark: isDark,
                          cardBg: cardBg,
                          border: border,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(height: AppTokens.space16),
                        _buildReceiverSection(
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                          border: border,
                        ),
                        const SizedBox(height: AppTokens.space16),
                        _buildProductsSection(
                          isDark: isDark,
                          cardBg: cardBg,
                          border: border,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(height: AppTokens.space16),
                        _buildPaymentAndSummarySection(
                          isDark: isDark,
                          cardBg: cardBg,
                          border: border,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            _buildFooter(border),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Color border, Color textPrimary, Color textSecondary) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space20,
        vertical: AppTokens.space16,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            ),
            child: const Icon(
              Icons.add_shopping_cart_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tạo đơn hàng mới',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                Text(
                  'Tạo đơn hộ khách hàng có tài khoản hoặc khách vãng lai (đơn bắt đầu ở PENDING)',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            icon: Icon(Icons.close, size: 18, color: textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerSection({
    required bool isDark,
    required Color cardBg,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final matches = _filteredCustomers;
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '1. Khách hàng',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (_selectedCustomer != null
                          ? AppColors.info
                          : AppColors.warning)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                ),
                child: Text(
                  _selectedCustomer != null
                      ? 'Khách có tài khoản (#${_selectedCustomer!.id})'
                      : 'Khách vãng lai (UserId = null)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _selectedCustomer != null
                        ? AppColors.info
                        : AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_selectedCustomer != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.lightCard,
                borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_rounded, size: 18, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedCustomer!.fullName,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                        ),
                        Text(
                          [
                            if (_selectedCustomer!.phone.isNotEmpty)
                              _selectedCustomer!.phone,
                            if (_selectedCustomer!.email.isNotEmpty)
                              _selectedCustomer!.email,
                          ].join(' • '),
                          style: TextStyle(fontSize: 12, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _clearSelectedCustomer,
                    icon: const Icon(Icons.close, size: 14),
                    label: const Text('Bỏ chọn (Vãng lai)', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            )
          else
            TapRegion(
              onTapOutside: (_) {
                if (_showCustomerDropdown) {
                  setState(() => _showCustomerDropdown = false);
                }
              },
              child: Column(
                children: [
                  AppTextField(
                    controller: _customerSearchCtrl,
                    focusNode: _customerFocusNode,
                    labelText: 'Tìm tài khoản khách hàng (tùy chọn)',
                    hintText: 'Nhập tên, SĐT hoặc email để gắn tài khoản khách...',
                    prefixIcon: Icons.person_search_rounded,
                    onChanged: (_) => setState(() => _showCustomerDropdown = true),
                    suffixIcon: _customerSearchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 16),
                            onPressed: () => setState(() {
                              _customerSearchCtrl.clear();
                              _showCustomerDropdown = false;
                            }),
                          )
                        : null,
                  ),
                  if (_showCustomerDropdown)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      constraints: const BoxConstraints(maxHeight: 180),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkCard
                            : AppColors.lightCard,
                        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                        border: Border.all(color: border),
                      ),
                      child: matches.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                _customers.isEmpty
                                    ? 'Chưa có danh sách khách hàng. Bạn có thể nhập trực tiếp thông tin bên dưới cho Khách vãng lai.'
                                    : 'Không tìm thấy khách hàng phù hợp — tiếp tục nhập thông tin cho Khách vãng lai.',
                                style: TextStyle(fontSize: 12, color: textSecondary),
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              itemCount: matches.length,
                              separatorBuilder: (_, _) =>
                                  Divider(height: 1, color: border),
                              itemBuilder: (_, idx) {
                                final c = matches[idx];
                                return ListTile(
                                  dense: true,
                                  title: Text(
                                    '${c.fullName} (#${c.id})',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: textPrimary,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${c.phone.isNotEmpty ? c.phone : "Chưa có SĐT"} • ${c.email}',
                                    style: TextStyle(
                                        fontSize: 11, color: textSecondary),
                                  ),
                                  onTap: () => _selectCustomer(c),
                                );
                              },
                            ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReceiverSection({
    required Color textPrimary,
    required Color textSecondary,
    required Color border,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '2. Thông tin người nhận',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                controller: _receiverNameCtrl,
                labelText: 'Tên người nhận (*)',
                hintText: 'VD: Nguyễn Văn A',
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Vui lòng nhập tên người nhận'
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppTextField(
                controller: _receiverPhoneCtrl,
                labelText: 'Số điện thoại (*)',
                hintText: 'VD: 0901234567',
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Vui lòng nhập SĐT người nhận'
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: AppTextField(
                controller: _shippingAddressCtrl,
                labelText: 'Địa chỉ giao hàng (*)',
                hintText: 'Số nhà, đường, phường/xã, quận/huyện, tỉnh/TP',
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Vui lòng nhập địa chỉ giao hàng'
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppTextField(
                controller: _notesCtrl,
                labelText: 'Ghi chú đơn hàng',
                hintText: 'Ghi chú nội bộ / giao hàng...',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProductsSection({
    required bool isDark,
    required Color cardBg,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final matches = _filteredVariants;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '3. Sản phẩm đặt mua (*)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TapRegion(
          onTapOutside: (_) {
            if (_showVariantDropdown) {
              setState(() => _showVariantDropdown = false);
            }
          },
          child: Column(
            children: [
              AppTextField(
                controller: _variantSearchCtrl,
                focusNode: _variantFocusNode,
                labelText: 'Tìm & thêm sản phẩm',
                hintText: 'Gõ tên sản phẩm, SKU hoặc mã biến thể...',
                prefixIcon: Icons.search_rounded,
                onChanged: (_) => setState(() => _showVariantDropdown = true),
                suffixIcon: _variantSearchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 16),
                        onPressed: () => setState(() {
                          _variantSearchCtrl.clear();
                          _showVariantDropdown = false;
                        }),
                      )
                    : null,
              ),
              if (_showVariantDropdown)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  constraints: const BoxConstraints(maxHeight: 220),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightCard,
                    borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                    border: Border.all(color: border),
                  ),
                  child: matches.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            'Không tìm thấy sản phẩm/biến thể còn hàng phù hợp.',
                            style: TextStyle(fontSize: 12, color: textSecondary),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: matches.length,
                          separatorBuilder: (_, _) =>
                              Divider(height: 1, color: border),
                          itemBuilder: (_, idx) {
                            final opt = matches[idx];
                            final promo = opt.variant.promotion;
                            final effectivePrice = (opt.variant.hasPromotion &&
                                    promo != null &&
                                    promo.hasPromotion &&
                                    promo.promotionalPrice > 0)
                                ? promo.promotionalPrice
                                : opt.variant.price;
                            return ListTile(
                              dense: true,
                              title: Text(
                                opt.displayName,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                'Giá: ${_currencyFormat.format(effectivePrice)} đ • Tồn kho: ${opt.variant.stockQuantity}',
                                style: TextStyle(
                                    fontSize: 11, color: textSecondary),
                              ),
                              trailing: const Icon(Icons.add_circle_outline,
                                  size: 18, color: AppColors.primary),
                              onTap: () => _addVariant(opt),
                            );
                          },
                        ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (_selectedLines.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(AppTokens.radiusLg),
              border: Border.all(color: border),
            ),
            child: Center(
              child: Text(
                'Chưa có sản phẩm nào trong đơn hàng.',
                style: TextStyle(fontSize: 12, color: textSecondary),
              ),
            ),
          )
        else
          Column(
            children: List.generate(_selectedLines.length, (idx) {
              final line = _selectedLines[idx];
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                  border: Border.all(color: border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            line.variant.variantNameAttr?.isNotEmpty == true
                                ? '${line.product.name} - ${line.variant.variantNameAttr}'
                                : line.product.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                          Text(
                            'Đơn giá: ${_currencyFormat.format(line.effectiveUnitPrice)} đ • Tồn: ${line.variant.stockQuantity}',
                            style: TextStyle(fontSize: 11, color: textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, size: 18),
                      onPressed: line.quantity > 1
                          ? () {
                              setState(
                                  () => line.setQuantity(line.quantity - 1));
                              _schedulePreview();
                            }
                          : null,
                    ),
                    SizedBox(
                      width: 58,
                      height: 32,
                      child: TextField(
                        controller: line.qtyCtrl,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 7,
                          ),
                          filled: true,
                          fillColor: isDark
                              ? AppColors.darkCard
                              : AppColors.lightCard,
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusSm),
                            borderSide: BorderSide(color: border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusSm),
                            borderSide: BorderSide(color: border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusSm),
                            borderSide:
                                const BorderSide(color: AppColors.primary),
                          ),
                        ),
                        onChanged: (val) {
                          final parsed = int.tryParse(val);
                          if (parsed == null || parsed < 1) return;
                          final maxStock = line.variant.stockQuantity;
                          if (parsed > maxStock) {
                            AppToast.warning(
                              context,
                              'Tồn kho chỉ còn $maxStock sản phẩm.',
                            );
                            setState(() => line.setQuantity(maxStock));
                          } else {
                            setState(() =>
                                line.setQuantity(parsed, syncText: false));
                          }
                          _schedulePreview();
                        },
                        onEditingComplete: () {
                          final parsed = int.tryParse(line.qtyCtrl.text);
                          if (parsed == null || parsed < 1) {
                            setState(() => line.setQuantity(1));
                          }
                          FocusScope.of(context).unfocus();
                        },
                        onTapOutside: (_) {
                          final parsed = int.tryParse(line.qtyCtrl.text);
                          if (parsed == null || parsed < 1) {
                            setState(() => line.setQuantity(1));
                          }
                        },
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      onPressed: line.quantity < line.variant.stockQuantity
                          ? () {
                              setState(
                                  () => line.setQuantity(line.quantity + 1));
                              _schedulePreview();
                            }
                          : null,
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 110,
                      child: Text(
                        '${_currencyFormat.format(line.lineTotal)} đ',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          size: 18, color: AppColors.danger),
                      onPressed: () {
                        setState(() {
                          final removed = _selectedLines.removeAt(idx);
                          removed.dispose();
                        });
                        _schedulePreview();
                      },
                    ),
                  ],
                ),
              );
            }),
          ),
      ],
    );
  }

  Widget _buildPaymentAndSummarySection({
    required bool isDark,
    required Color cardBg,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final canUseVoucher = _selectedCustomer != null;
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '4. Thanh toán & Khuyến mãi',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                AppDropdown<String>(
                  height: 40,
                  value: _paymentMethod,
                  items: const [
                    DropdownMenuItem(
                      value: 'COD',
                      child: Text('COD - Thanh toán khi nhận hàng (Chờ thu tiền)'),
                    ),
                    DropdownMenuItem(
                      value: 'BANK_TRANSFER',
                      child: Text('BANK_TRANSFER - Chuyển khoản (Tự động PAID & xuất hóa đơn)'),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _paymentMethod = val);
                  },
                ),
                const SizedBox(height: 10),
                TapRegion(
                  onTapOutside: (_) {
                    if (_showVoucherDropdown) {
                      setState(() => _showVoucherDropdown = false);
                    }
                  },
                  child: Column(
                    children: [
                      Opacity(
                        opacity: canUseVoucher ? 1.0 : 0.65,
                        child: AppTextField(
                          controller: _voucherCodeCtrl,
                          focusNode: _voucherFocusNode,
                          readOnly: !canUseVoucher,
                          labelText: 'Mã giảm giá (Voucher)',
                          hintText: canUseVoucher
                              ? 'Chọn hoặc nhập mã voucher...'
                              : 'Chỉ áp dụng khi đã chọn tài khoản khách hàng',
                          prefixIcon: Icons.confirmation_number_outlined,
                          onChanged: (_) {
                            if (canUseVoucher) {
                              setState(() => _showVoucherDropdown = true);
                              _schedulePreview();
                            }
                          },
                          suffixIcon: canUseVoucher &&
                                  _voucherCodeCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 16),
                                  onPressed: () {
                                    setState(() {
                                      _voucherCodeCtrl.clear();
                                      _showVoucherDropdown = false;
                                    });
                                    _schedulePreview();
                                  },
                                )
                              : null,
                        ),
                      ),
                      if (canUseVoucher && _showVoucherDropdown)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          constraints: const BoxConstraints(maxHeight: 190),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkCard
                                : AppColors.lightCard,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusLg),
                            border: Border.all(color: border),
                          ),
                          child: _filteredVouchers.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(
                                    _vouchers.isEmpty
                                        ? 'Không có voucher khả dụng.'
                                        : 'Không tìm thấy voucher phù hợp.',
                                    style: TextStyle(
                                        fontSize: 12, color: textSecondary),
                                  ),
                                )
                              : ListView.separated(
                                  shrinkWrap: true,
                                  itemCount: _filteredVouchers.length,
                                  separatorBuilder: (_, _) =>
                                      Divider(height: 1, color: border),
                                  itemBuilder: (_, idx) {
                                    final v = _filteredVouchers[idx];
                                    final eligible =
                                        _subtotal >= v.minOrderValue;
                                    final maxText = v.maxDiscountAmount != null
                                        ? ' (tối đa ${_currencyFormat.format(v.maxDiscountAmount)} đ)'
                                        : '';
                                    final discountText = v.isPercentage
                                        ? 'Giảm ${v.discountValue.toInt()}%$maxText'
                                        : 'Giảm ${_currencyFormat.format(v.discountValue)} đ';
                                    return ListTile(
                                      dense: true,
                                      title: Row(
                                        children: [
                                          Text(
                                            v.code,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              v.title,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: textPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      subtitle: Text(
                                        '$discountText • Đơn tối thiểu ${_currencyFormat.format(v.minOrderValue)} đ${eligible ? '' : ' (Chưa đủ)'}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: eligible
                                              ? textSecondary
                                              : AppColors.warning,
                                        ),
                                      ),
                                      onTap: () {
                                        setState(() {
                                          _voucherCodeCtrl.text = v.code;
                                          _showVoucherDropdown = false;
                                        });
                                        _schedulePreview();
                                      },
                                    );
                                  },
                                ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Tổng kết tạm tính',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Số lượng SP: ${_selectedLines.fold<int>(0, (s, l) => s + l.quantity)}',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tạm tính: ${_currencyFormat.format(_subtotal)} đ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                if (_previewOrderPromoDiscount > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    'KM hóa đơn (${_previewOrderPromoName ?? 'Tự động'}): -${_currencyFormat.format(_previewOrderPromoDiscount)} đ',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.success,
                    ),
                  ),
                ],
                if (_previewDiscount > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Giảm voucher (${_previewVoucherCode ?? _voucherCodeCtrl.text.trim().toUpperCase()}): -${_currencyFormat.format(_previewDiscount)} đ',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.success,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  _isPreviewLoading
                      ? 'Tổng dự kiến: Đang tính...'
                      : 'Tổng dự kiến: ${_currencyFormat.format(_previewTotal ?? _subtotal)} đ',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                if (canUseVoucher &&
                    _voucherCodeCtrl.text.trim().isNotEmpty &&
                    _previewVoucherMessage != null &&
                    _previewDiscount == 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _previewVoucherMessage!,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.warning,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space20,
        vertical: AppTokens.space12,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: border)),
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
            label: 'Tạo đơn hàng',
            icon: Icons.check_rounded,
            variant: AppButtonVariant.primary,
            isLoading: _isSubmitting,
            onPressed: _isSubmitting ? null : _submit,
          ),
        ],
      ),
    );
  }
}
