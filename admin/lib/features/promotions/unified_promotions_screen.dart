import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_tokens.dart';
import '../../core/models/promotion.dart';
import '../../core/models/voucher.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/advanced_filter_widgets.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_select.dart';
import '../../core/widgets/app_pagination.dart';
import '../../core/widgets/app_toast.dart';
import '../../core/widgets/app_toggle_group.dart';
import '../../core/widgets/data_table_container.dart';
import '../../core/widgets/master_detail_quick_view_layout.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/scrollable_table_wrapper.dart';
import '../../core/widgets/smooth_loading_wrapper.dart';
import '../../core/widgets/status_badge.dart';
import 'models/unified_promotion_item.dart';
import 'widgets/unified_promotion_detail_dialog.dart';
import 'widgets/unified_promotion_form_dialog.dart';
import 'widgets/unified_promotion_quick_view_panel.dart';

/// Màn hình quản lý Khuyến mãi thống nhất (gộp Khuyến mãi sản phẩm & Voucher)
class UnifiedPromotionsScreen extends StatefulWidget {
  final PromotionHubFilter initialFilter;

  const UnifiedPromotionsScreen({
    super.key,
    this.initialFilter = PromotionHubFilter.all,
  });

  @override
  State<UnifiedPromotionsScreen> createState() => _UnifiedPromotionsScreenState();
}

class _UnifiedPromotionsScreenState extends State<UnifiedPromotionsScreen> {
  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0);
  final _dateFormat = DateFormat('dd/MM/yyyy');
  final _searchCtrl = TextEditingController();

  late PromotionHubFilter _activeFilter;
  String _searchQuery = '';
  String _statusFilter = 'ALL'; // ALL, ACTIVE, UPCOMING, EXPIRED, INACTIVE
  int _currentPage = 1;
  int _itemsPerPage = 10;

  bool _isLoading = true;
  String? _errorMessage;
  List<UnifiedPromotionItem> _allItems = [];
  final Set<String> _togglingKeys = {};

  UnifiedPromotionItem? _selectedItem;
  final Map<String, UnifiedPromotionItem> _detailCache = {};
  bool _isLoadingDetail = false;
  String? _quickViewError;
  int _quickViewRequestId = 0;

  @override
  void initState() {
    super.initState();
    _activeFilter = widget.initialFilter;
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    _loadData();
  }

  @override
  void didUpdateWidget(covariant UnifiedPromotionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFilter != widget.initialFilter) {
      setState(() {
        _activeFilter = widget.initialFilter;
        _currentPage = 1;
      });
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape &&
        (_selectedItem != null || _isLoadingDetail || _quickViewError != null) &&
        ModalRoute.of(context)?.isCurrent == true) {
      _closeQuickView();
      return true;
    }
    return false;
  }

  void _clearQuickViewState() {
    _quickViewRequestId++;
    _selectedItem = null;
    _isLoadingDetail = false;
    _quickViewError = null;
  }

  void _closeQuickView() {
    setState(_clearQuickViewState);
  }

  Future<void> _fetchQuickViewDetail(UnifiedPromotionItem item) async {
    final reqId = ++_quickViewRequestId;
    setState(() {
      _isLoadingDetail = true;
      _quickViewError = null;
    });

    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;

    try {
      UnifiedPromotionItem? detailed;
      if (item.isPromotionRecord) {
        final full = await apiService.getPromotionById(item.id, token: token);
        if (full != null) {
          detailed = UnifiedPromotionItem.fromPromotion(full);
        }
      } else {
        final full = await apiService.getVoucherById(item.id, token: token);
        if (full != null) {
          detailed = UnifiedPromotionItem.fromVoucher(full);
        }
      }

      if (!mounted || reqId != _quickViewRequestId) return;
      if (detailed != null) {
        setState(() {
          _detailCache[item.uniqueKey] = detailed!;
          if (_selectedItem?.uniqueKey == item.uniqueKey) {
            _selectedItem = detailed;
          }
          _isLoadingDetail = false;
          _quickViewError = null;
        });
      } else {
        setState(() {
          _isLoadingDetail = false;
          _quickViewError = 'Không thể tải chi tiết chương trình. Vui lòng thử lại.';
        });
      }
    } catch (_) {
      if (!mounted || reqId != _quickViewRequestId) return;
      setState(() {
        _isLoadingDetail = false;
        _quickViewError = 'Lỗi kết nối khi tải chi tiết chương trình.';
      });
    }
  }

  Future<void> _toggleQuickView(UnifiedPromotionItem item) async {
    if (_selectedItem?.uniqueKey == item.uniqueKey) {
      _closeQuickView();
      return;
    }

    final cached = _detailCache[item.uniqueKey];
    if (cached != null) {
      _quickViewRequestId++;
      setState(() {
        _selectedItem = cached;
        _isLoadingDetail = false;
        _quickViewError = null;
      });
      return;
    }

    setState(() {
      _selectedItem = item;
      _quickViewError = null;
    });
    await _fetchQuickViewDetail(item);
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final apiService = Provider.of<ApiService>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;

    final canViewPromotions = authProvider.can('Promotions.View');
    final canViewVouchers = authProvider.can('Vouchers.View');

    try {
      final results = await Future.wait([
        canViewPromotions
            ? apiService.getAdminPromotions(token: token)
            : Future.value(<Promotion>[]),
        canViewVouchers
            ? apiService.getAllVouchers(token: token)
            : Future.value(<Voucher>[]),
      ]);

      final promotions = results[0] as List<Promotion>;
      final vouchers = results[1] as List<Voucher>;

      final merged = <UnifiedPromotionItem>[
        ...promotions.map(UnifiedPromotionItem.fromPromotion),
        ...vouchers.map(UnifiedPromotionItem.fromVoucher),
      ];

      // Đưa nhóm còn hiệu lực (Đang diễn ra / Sắp diễn ra / Tạm dừng) lên trên theo mới nhất,
      // chỉ đẩy nhóm Đã kết thúc xuống cuối để tránh nhảy dòng khi tạm dừng.
      int statusRank(String s) => s == 'EXPIRED' ? 1 : 0;

      merged.sort((a, b) {
        final cmp = statusRank(a.effectiveStatus).compareTo(statusRank(b.effectiveStatus));
        if (cmp != 0) return cmp;
        return b.createdAt.compareTo(a.createdAt);
      });

      if (mounted) {
        setState(() {
          _allItems = merged;
          _isLoading = false;
          if (_selectedItem != null) {
            final idx = merged.indexWhere(
              (e) => e.uniqueKey == _selectedItem!.uniqueKey,
            );
            if (idx == -1) {
              _clearQuickViewState();
            } else {
              _selectedItem = merged[idx];
              _detailCache.remove(_selectedItem!.uniqueKey);
            }
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Không thể tải danh sách khuyến mãi: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openCreateDialog() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final canCreatePromo = authProvider.can('Promotions.Create');
    final canCreateVoucher = authProvider.can('Vouchers.Create');
    if (!canCreatePromo && !canCreateVoucher) return;

    final initialKind = (_activeFilter == PromotionHubFilter.voucher && canCreateVoucher)
        ? PromotionHubKind.voucher
        : (_activeFilter == PromotionHubFilter.order && canCreatePromo)
            ? PromotionHubKind.order
            : (canCreatePromo ? PromotionHubKind.product : PromotionHubKind.voucher);

    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UnifiedPromotionFormDialog(
        initialKind: initialKind,
        canCreatePromotion: canCreatePromo,
        canCreateVoucher: canCreateVoucher,
        onSaved: _loadData,
      ),
    );
  }

  Future<void> _openDetailDialog(UnifiedPromotionItem item, {required bool canUpdate}) async {
    await showDialog<void>(
      context: context,
      builder: (_) => UnifiedPromotionDetailDialog(
        item: item,
        canEdit: canUpdate,
        onEdit: canUpdate ? () => _openEditDialog(item) : null,
      ),
    );
  }

  Future<void> _openEditDialog(UnifiedPromotionItem item) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;

    if (item.isPromotionRecord && item.promotion != null) {
      Promotion target = item.promotion!;
      try {
        final full = await apiService.getPromotionById(target.promotionId, token: token);
        if (full != null) target = full;
      } catch (_) {}

      if (!mounted) return;
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => UnifiedPromotionFormDialog(
          initialKind: target.isOrderScope ? PromotionHubKind.order : PromotionHubKind.product,
          existingPromotion: target,
          onSaved: _loadData,
        ),
      );
    } else if (item.isVoucher && item.voucher != null) {
      Voucher target = item.voucher!;
      try {
        final full = await apiService.getVoucherById(target.voucherId, token: token);
        if (full != null) target = full;
      } catch (_) {}

      if (!mounted) return;
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => UnifiedPromotionFormDialog(
          initialKind: PromotionHubKind.voucher,
          existingVoucher: target,
          onSaved: _loadData,
        ),
      );
    }
  }

  Future<void> _handleToggleActive(UnifiedPromotionItem item) async {
    if (_togglingKeys.contains(item.uniqueKey)) return;
    setState(() => _togglingKeys.add(item.uniqueKey));

    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;

    try {
      final res = item.isPromotionRecord
          ? await apiService.togglePromotionActive(item.id, token: token)
          : await apiService.toggleVoucherActive(item.id, token: token);

      if (!mounted) return;
      if (res.success) {
        // Cập nhật trạng thái ngay tại chỗ để giữ nguyên vị trí dòng trên bảng
        setState(() {
          final idx = _allItems.indexWhere((e) => e.uniqueKey == item.uniqueKey);
          if (idx != -1) {
            final updated = _allItems[idx].copyWithIsActive(!item.isActive);
            _allItems[idx] = updated;
            if (_selectedItem?.uniqueKey == item.uniqueKey) {
              _selectedItem = _selectedItem!.copyWithIsActive(!item.isActive);
            }
            if (_detailCache.containsKey(item.uniqueKey)) {
              _detailCache[item.uniqueKey] =
                  _detailCache[item.uniqueKey]!.copyWithIsActive(!item.isActive);
            }
          }
        });
        AppToast.success(
          context,
          res.message.isNotEmpty ? res.message : 'Cập nhật trạng thái thành công!',
        );
      } else {
        AppToast.error(
          context,
          res.message.isNotEmpty ? res.message : 'Cập nhật trạng thái thất bại.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _togglingKeys.remove(item.uniqueKey));
      }
    }
  }

  Future<void> _handleDelete(UnifiedPromotionItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa chương trình'),
        content: Text(
          'Bạn có chắc chắn muốn xóa ${item.isVoucher ? "voucher \"${item.code}\"" : "chương trình \"${item.title}\""}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;

    final res = item.isPromotionRecord
        ? await apiService.deletePromotion(item.id, token: token)
        : await apiService.deleteVoucher(item.id, token: token);

    if (!mounted) return;
    if (res.success) {
      AppToast.success(
        context,
        res.message.isNotEmpty ? res.message : 'Đã xóa chương trình thành công!',
      );
      await _loadData();
    } else {
      AppToast.error(
        context,
        res.message.isNotEmpty ? res.message : 'Không thể xóa chương trình này.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final cardBorder = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;

    final canViewPromotions = authProvider.can('Promotions.View');
    final canViewVouchers = authProvider.can('Vouchers.View');
    final canCreateAny =
        authProvider.can('Promotions.Create') || authProvider.can('Vouchers.Create');
    final showKindColumn =
        _activeFilter == PromotionHubFilter.all && canViewPromotions && canViewVouchers;

    final productCount = _allItems.where((i) => i.isProduct).length;
    final orderCount = _allItems.where((i) => i.isOrder).length;
    final voucherCount = _allItems.where((i) => i.isVoucher).length;

    final effectiveActiveFilter = (!canViewPromotions && canViewVouchers)
        ? PromotionHubFilter.voucher
        : (canViewPromotions && !canViewVouchers && _activeFilter == PromotionHubFilter.voucher)
            ? PromotionHubFilter.all
            : _activeFilter;

    final filtered = _allItems.where((item) {
      if (effectiveActiveFilter == PromotionHubFilter.product && !item.isProduct) return false;
      if (effectiveActiveFilter == PromotionHubFilter.order && !item.isOrder) return false;
      if (effectiveActiveFilter == PromotionHubFilter.voucher && !item.isVoucher) return false;

      if (_statusFilter != 'ALL' && item.effectiveStatus != _statusFilter) {
        return false;
      }

      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        final matchTitle = item.title.toLowerCase().contains(q);
        final matchCode = (item.code ?? '').toLowerCase().contains(q);
        if (!matchTitle && !matchCode) return false;
      }
      return true;
    }).toList();

    final totalItems = filtered.length;
    final totalPages = (totalItems / _itemsPerPage).ceil().clamp(1, 99999);
    final safePage = _currentPage.clamp(1, totalPages);
    final pageItems = filtered
        .skip((safePage - 1) * _itemsPerPage)
        .take(_itemsPerPage)
        .toList();

    final headerSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header trang
        PageHeader(
          title: 'Chương trình khuyến mãi',
          subtitle: 'Quản lý các chương trình ưu đãi của cửa hàng',
          action: canCreateAny
              ? AppButton(
                  key: const ValueKey('unified_create_promotion_btn'),
                  label: 'Tạo chương trình',
                  icon: Icons.add_rounded,
                  variant: AppButtonVariant.primary,
                  onPressed: _openCreateDialog,
                )
              : null,
        ),
        const SizedBox(height: AppTokens.space16),

        // Thanh Toggle Group (Single Selection): Tất cả | Sản phẩm | Voucher + Tìm kiếm + Trạng thái
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            AppToggleGroup<PromotionHubFilter>(
              key: const ValueKey('unified_promo_toggle_group'),
              value: effectiveActiveFilter,
              isDark: isDark,
              items: [
                if (canViewPromotions && canViewVouchers)
                  AppToggleGroupItem<PromotionHubFilter>(
                    key: const ValueKey('unified_promo_filter_all'),
                    value: PromotionHubFilter.all,
                    label: 'Tất cả',
                    count: _allItems.length,
                    accentColor: AppColors.primary,
                  ),
                if (canViewPromotions)
                  AppToggleGroupItem<PromotionHubFilter>(
                    key: const ValueKey('unified_promo_filter_product'),
                    value: PromotionHubFilter.product,
                    label: 'Sản phẩm',
                    count: productCount,
                    accentColor: AppColors.primary,
                  ),
                if (canViewPromotions)
                  AppToggleGroupItem<PromotionHubFilter>(
                    key: const ValueKey('unified_promo_filter_order'),
                    value: PromotionHubFilter.order,
                    label: 'Hóa đơn',
                    count: orderCount,
                    accentColor: const Color(0xFF059669),
                  ),
                if (canViewVouchers)
                  AppToggleGroupItem<PromotionHubFilter>(
                    key: const ValueKey('unified_promo_filter_voucher'),
                    value: PromotionHubFilter.voucher,
                    label: 'Voucher',
                    count: voucherCount,
                    accentColor: const Color(0xFF7C3AED),
                  ),
              ],
              onChanged: (nextFilter) {
                setState(() {
                  _activeFilter = nextFilter;
                  _currentPage = 1;
                });
              },
            ),

              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 240,
                    height: 40,
                    child: TextField(
                      controller: _searchCtrl,
                      style: TextStyle(fontSize: 13, color: textPrimary),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Tìm tên chương trình, mã...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: textSecondary.withValues(alpha: 0.7),
                        ),
                        prefixIcon: Icon(Icons.search_rounded, size: 18, color: textSecondary),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 16),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {
                                    _searchQuery = '';
                                    _currentPage = 1;
                                  });
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide(color: cardBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide(color: cardBorder),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: const BorderSide(color: AppColors.primary),
                        ),
                      ),
                      onChanged: (val) => setState(() {
                        _searchQuery = val;
                        _currentPage = 1;
                      }),
                    ),
                  ),
                  SizedBox(
                    width: 190,
                    child: AppSelect<String>(
                      key: const ValueKey('unified_promo_status_select'),
                      value: _statusFilter,
                      groupLabel: 'Trạng thái',
                      placeholder: 'Tất cả trạng thái',
                      height: 40,
                      isPill: true,
                      options: const [
                        AppSelectOption(value: 'ALL', label: 'Tất cả trạng thái'),
                        AppSelectOption(value: 'ACTIVE', label: 'Đang diễn ra'),
                        AppSelectOption(value: 'UPCOMING', label: 'Sắp diễn ra'),
                        AppSelectOption(value: 'EXPIRED', label: 'Đã kết thúc'),
                        AppSelectOption(value: 'INACTIVE', label: 'Tạm dừng'),
                      ],
                      onChanged: (val) {
                        setState(() {
                          _statusFilter = val;
                          _currentPage = 1;
                        });
                      },
                    ),
                  ),
                  if (_searchQuery.trim().isNotEmpty ||
                      _statusFilter != 'ALL' ||
                      (canViewPromotions &&
                          canViewVouchers &&
                          _activeFilter != PromotionHubFilter.all))
                    FilterResetIconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {
                          _searchQuery = '';
                          _statusFilter = 'ALL';
                          if (canViewPromotions && canViewVouchers) {
                            _activeFilter = PromotionHubFilter.all;
                          }
                          _currentPage = 1;
                        });
                      },
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),
        ],
      );

    final leftTable = _errorMessage != null
        ? Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cardBorder),
            ),
            child: Column(
              children: [
                const Icon(Icons.error_outline_rounded, size: 40, color: AppColors.danger),
                const SizedBox(height: 8),
                Text(_errorMessage!, style: TextStyle(color: textPrimary, fontSize: 13.5)),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Thử lại',
                  icon: Icons.refresh_rounded,
                  onPressed: _loadData,
                ),
              ],
            ),
          )
        : SmoothLoadingWrapper(
            isLoading: _isLoading,
            hasData: _allItems.isNotEmpty,
            initialMinHeight: 360,
            child: pageItems.isEmpty
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cardBorder),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.local_offer_outlined,
                          size: 44,
                          color: textSecondary.withValues(alpha: 0.55),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Chưa có chương trình khuyến mãi phù hợp.',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                        ),
                      ],
                    ),
                  )
                : DataTableContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ScrollableTableWrapper(
                          child: Theme(
                            data: Theme.of(context).copyWith(
                              splashColor: AppColors.primary.withValues(
                                alpha: isDark ? 0.16 : 0.10,
                              ),
                              highlightColor: Colors.transparent,
                            ),
                            child: DataTable(
                              showCheckboxColumn: false,
                              headingRowHeight: 46,
                              dataRowMinHeight: 56,
                              dataRowMaxHeight: 58,
                              columnSpacing: 20,
                              headingRowColor: WidgetStateProperty.all(
                                isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                              ),
                              columns: [
                                DataColumn(
                                  label: Text(
                                    'Chương trình',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: textPrimary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                if (showKindColumn)
                                  DataColumn(
                                    headingRowAlignment: MainAxisAlignment.center,
                                    label: Text(
                                      'Loại',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: textPrimary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                DataColumn(
                                  label: Text(
                                    'Mức giảm',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: textPrimary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'Thời gian',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: textPrimary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  headingRowAlignment: MainAxisAlignment.center,
                                  label: Text(
                                    'Trạng thái',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: textPrimary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  headingRowAlignment: MainAxisAlignment.center,
                                  label: Text(
                                    'Thao tác',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: textPrimary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                              rows: pageItems.map((item) {
                                final canUpdate = item.isPromotionRecord
                                    ? authProvider.can('Promotions.Update')
                                    : authProvider.can('Vouchers.Update');
                                final canDelete = item.isPromotionRecord
                                    ? authProvider.can('Promotions.Delete')
                                    : authProvider.can('Vouchers.Delete');
                                final isToggling = _togglingKeys.contains(item.uniqueKey);
                                final isSelected =
                                    _selectedItem?.uniqueKey == item.uniqueKey;

                                return DataRow(
                                  selected: isSelected,
                                  onSelectChanged: (_) => _toggleQuickView(item),
                                  color: WidgetStateProperty.resolveWith<Color?>((states) {
                                    if (states.contains(WidgetState.pressed) || isSelected) {
                                      return isDark
                                          ? AppColors.primary.withValues(alpha: 0.22)
                                          : const Color(0xFFDBEAFE);
                                    }
                                    if (states.contains(WidgetState.hovered)) {
                                      return isDark
                                          ? const Color(0xFF1E293B).withValues(alpha: 0.6)
                                          : const Color(0xFFF8FAFC);
                                    }
                                    return null;
                                  }),
                                  cells: [
                                    // Cột 1: Chương trình
                                    DataCell(
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 280),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.isVoucher && item.code != null
                                                  ? item.code!
                                                  : item.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              item.isVoucher
                                                  ? item.title
                                                  : item.isOrder
                                                      ? '${item.code ?? ''} • Tự động áp dụng${(item.minOrderValue ?? 0) > 0 ? ' từ ${_currencyFormat.format(item.minOrderValue)}' : ''}'
                                                      : '${item.code ?? ''} • ${item.promotion?.variantCount ?? 0} biến thể áp dụng',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),

                                    // Cột 2: Loại (chỉ hiển thị khi đang xem Tất cả) — dùng StatusBadge bo 4px (chỉ đọc)
                                    if (showKindColumn)
                                      DataCell(
                                        Center(
                                          child: StatusBadge(
                                            label: item.kindLabel,
                                            color: item.isOrder
                                                ? (isDark
                                                    ? const Color(0xFF34D399)
                                                    : const Color(0xFF059669))
                                                : item.isProduct
                                                    ? (isDark
                                                        ? const Color(0xFF93C5FD)
                                                        : AppColors.primary)
                                                    : (isDark
                                                        ? const Color(0xFFC4B5FD)
                                                        : const Color(0xFF7C3AED)),
                                            backgroundColor: item.isOrder
                                                ? (isDark
                                                    ? const Color(0xFF059669).withValues(alpha: 0.20)
                                                    : const Color(0xFFECFDF5))
                                                : item.isProduct
                                                    ? (isDark
                                                        ? AppColors.primary.withValues(alpha: 0.20)
                                                        : AppColors.infoBg)
                                                    : (isDark
                                                        ? const Color(0xFF7C3AED).withValues(alpha: 0.22)
                                                        : const Color(0xFFF5F3FF)),
                                          ),
                                        ),
                                      ),

                                    // Cột 3: Mức giảm
                                    DataCell(
                                      Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.formattedDiscount(_currencyFormat),
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: textPrimary,
                                            ),
                                          ),
                                          if (item.isVoucher &&
                                              (item.minOrderValue ?? 0) > 0)
                                            Text(
                                              'Đơn từ ${_currencyFormat.format(item.minOrderValue)}',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: textSecondary,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),

                                    // Cột 4: Thời gian
                                    DataCell(
                                      Text(
                                        '${_dateFormat.format(item.startDate)} – ${_dateFormat.format(item.endDate)}',
                                        style: TextStyle(fontSize: 12.5, color: textSecondary),
                                      ),
                                    ),

                                    // Cột 5: Trạng thái
                                    DataCell(
                                      Center(
                                        child: _buildStatusLabel(item, isDark, textSecondary),
                                      ),
                                    ),

                                    // Cột 6: Thao tác
                                    DataCell(
                                      Center(
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (canUpdate) ...[
                                              Tooltip(
                                                message: item.isActive ? 'Tạm dừng' : 'Kích hoạt',
                                                child: isToggling
                                                    ? const SizedBox(
                                                        width: 18,
                                                        height: 18,
                                                        child: CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                        ),
                                                      )
                                                    : IconButton(
                                                        icon: Icon(
                                                          item.isActive
                                                              ? Icons.pause_circle_outline_rounded
                                                              : Icons.play_circle_outline_rounded,
                                                          size: 19,
                                                          color: item.isActive
                                                              ? AppColors.warning
                                                              : AppColors.success,
                                                        ),
                                                        onPressed: () => _handleToggleActive(item),
                                                      ),
                                              ),
                                              IconButton(
                                                tooltip: 'Chỉnh sửa',
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  size: 18,
                                                  color: AppColors.primary,
                                                ),
                                                onPressed: () => _openEditDialog(item),
                                              ),
                                            ],
                                            if (canDelete)
                                              IconButton(
                                                tooltip: 'Xóa',
                                                icon: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  size: 18,
                                                  color: AppColors.danger,
                                                ),
                                                onPressed: () => _handleDelete(item),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: AppPagination(
                              currentPage: safePage,
                              totalPages: totalPages,
                              totalItems: totalItems,
                              itemsPerPage: _itemsPerPage,
                              onPageChanged: (p) => setState(() => _currentPage = p),
                              onItemsPerPageChanged: (n) => setState(() {
                                _itemsPerPage = n;
                                _currentPage = 1;
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
            );

    final rightPanel = _buildRightPanel(authProvider: authProvider);

    return MasterDetailQuickViewLayout(
      padding: const EdgeInsets.all(AppTokens.space16),
      initialHeaderHeight: 148.0,
      hasSelection: _selectedItem != null,
      headerSection: headerSection,
      leftTable: leftTable,
      rightPanel: rightPanel,
    );
  }

  Widget _buildRightPanel({required AuthProvider authProvider}) {
    final selected = _selectedItem;
    if (selected == null) {
      return const UnifiedPromotionQuickViewPlaceholder(
        key: ValueKey('unified_promotion_quick_view_placeholder'),
      );
    }

    final displayItem = _detailCache[selected.uniqueKey] ?? selected;
    final canUpdate = displayItem.isPromotionRecord
        ? authProvider.can('Promotions.Update')
        : authProvider.can('Vouchers.Update');
    final canDelete = displayItem.isPromotionRecord
        ? authProvider.can('Promotions.Delete')
        : authProvider.can('Vouchers.Delete');

    return UnifiedPromotionQuickViewPanel(
      key: ValueKey('unified_promotion_panel_${displayItem.uniqueKey}'),
      item: displayItem,
      isLoadingDetail: _isLoadingDetail,
      detailError: _quickViewError,
      isTogglingActive: _togglingKeys.contains(displayItem.uniqueKey),
      onRetryDetail: () => _fetchQuickViewDetail(displayItem),
      onClose: _closeQuickView,
      onViewFullDetail: () => _openDetailDialog(displayItem, canUpdate: canUpdate),
      onEdit: canUpdate ? () => _openEditDialog(displayItem) : null,
      onToggleActive: canUpdate ? () => _handleToggleActive(displayItem) : null,
      onDelete: canDelete ? () => _handleDelete(displayItem) : null,
    );
  }

  Widget _buildStatusLabel(UnifiedPromotionItem item, bool isDark, Color textSecondary) {
    switch (item.effectiveStatus) {
      case 'ACTIVE':
        return StatusBadge(
          label: item.statusLabel,
          isSuccess: !isDark,
          color: isDark ? const Color(0xFF4ADE80) : null,
          backgroundColor: isDark ? AppColors.success.withValues(alpha: 0.22) : null,
          showDot: true,
        );
      case 'UPCOMING':
        return StatusBadge(
          label: item.statusLabel,
          isInfo: !isDark,
          color: isDark ? const Color(0xFF93C5FD) : null,
          backgroundColor: isDark ? AppColors.info.withValues(alpha: 0.22) : null,
          showDot: true,
        );
      case 'INACTIVE':
        return StatusBadge(
          label: item.statusLabel,
          isWarning: !isDark,
          color: isDark ? const Color(0xFFFBBF24) : null,
          backgroundColor: isDark ? AppColors.warning.withValues(alpha: 0.22) : null,
          showDot: true,
        );
      case 'EXPIRED':
      default:
        return StatusBadge(
          label: item.statusLabel,
          color: textSecondary,
          backgroundColor: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
          showDot: true,
        );
    }
  }
}

