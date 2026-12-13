import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_tokens.dart';
import '../../core/models/order_promotion.dart';
import '../../core/models/promotion.dart';
import '../../core/models/promotion_campaign.dart';
import '../../core/models/voucher.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/advanced_filter_widgets.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_pagination.dart';
import '../../core/widgets/app_select.dart';
import '../../core/widgets/app_toast.dart';
import '../../core/widgets/data_table_container.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/scrollable_table_wrapper.dart';
import '../../core/widgets/smooth_loading_wrapper.dart';
import '../../core/widgets/status_badge.dart';
import 'models/unified_promotion_item.dart';
import 'widgets/promotion_campaign_form_dialog.dart';
import 'widgets/promotion_campaign_subform_panel.dart';
import 'widgets/unified_promotion_detail_dialog.dart';
import 'widgets/unified_promotion_form_dialog.dart';

/// Màn hình Quản lý Khuyến mãi 2 cấp (Main–Subform):
/// - Main (trái / toàn màn hình): Danh sách Đợt khuyến mãi (PromotionCampaigns)
/// - Subform (phải 60% / mở rộng 100%): 3 tab con (Sản phẩm | Hóa đơn | Voucher) của Đợt đang chọn.
class UnifiedPromotionsScreen extends StatefulWidget {
  final PromotionHubFilter initialFilter;

  const UnifiedPromotionsScreen({
    super.key,
    this.initialFilter = PromotionHubFilter.all,
  });

  @override
  State<UnifiedPromotionsScreen> createState() =>
      _UnifiedPromotionsScreenState();
}

class _UnifiedPromotionsScreenState extends State<UnifiedPromotionsScreen> {
  final _dateFormat = DateFormat('dd/MM/yyyy');
  final _searchCtrl = TextEditingController();

  String _searchQuery = '';
  String _statusFilter = 'ALL'; // ALL, ACTIVE, UPCOMING, EXPIRED, INACTIVE
  int _currentPage = 1;
  int _itemsPerPage = 10;

  bool _isLoading = true;
  String? _errorMessage;
  List<PromotionCampaign> _campaigns = [];

  PromotionCampaign? _selectedCampaign;
  PromotionHubKind _activeSubformTab = PromotionHubKind.product;
  bool _isLoadingDetail = false;
  String? _subformError;
  int _detailRequestId = 0;

  bool _isTogglingCampaign = false;
  final Set<int> _togglingCampaignIds = {};
  final Set<String> _togglingChildKeys = {};

  @override
  void initState() {
    super.initState();
    _activeSubformTab = _defaultKindForFilter(widget.initialFilter);
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    _loadCampaigns();
  }

  PromotionHubKind _defaultKindForFilter(PromotionHubFilter filter) {
    switch (filter) {
      case PromotionHubFilter.order:
        return PromotionHubKind.order;
      case PromotionHubFilter.voucher:
        return PromotionHubKind.voucher;
      case PromotionHubFilter.all:
      case PromotionHubFilter.product:
        return PromotionHubKind.product;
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
        _selectedCampaign != null &&
        ModalRoute.of(context)?.isCurrent == true) {
      _closeSubform();
      return true;
    }
    return false;
  }

  void _closeSubform() {
    setState(() {
      _detailRequestId++;
      _selectedCampaign = null;
      _isLoadingDetail = false;
      _subformError = null;
    });
  }

  Future<void> _loadCampaigns({int? reselectCampaignId}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final apiService = Provider.of<ApiService>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;

    try {
      final list = await apiService.getPromotionCampaigns(token: token);

      String effectiveStatus(PromotionCampaign c) =>
          !c.isActive ? 'INACTIVE' : c.status.toUpperCase();
      int statusRank(String s) => s == 'EXPIRED' ? 1 : 0;

      list.sort((a, b) {
        final cmp = statusRank(effectiveStatus(a))
            .compareTo(statusRank(effectiveStatus(b)));
        if (cmp != 0) return cmp;
        return b.createdAt.compareTo(a.createdAt);
      });

      if (!mounted) return;
      setState(() {
        _campaigns = list;
        _isLoading = false;
      });

      final targetId = reselectCampaignId ?? _selectedCampaign?.campaignId;
      if (targetId != null) {
        final foundIdx = list.indexWhere((c) => c.campaignId == targetId);
        if (foundIdx == -1) {
          _closeSubform();
        } else {
          await _fetchCampaignDetail(list[foundIdx]);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Không thể tải danh sách đợt khuyến mãi: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _selectCampaign(PromotionCampaign campaign) async {
    if (_selectedCampaign?.campaignId == campaign.campaignId) {
      _closeSubform();
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final canManagePromotions = authProvider.can('Promotions.View');
    final canManageVouchers = authProvider.can('Vouchers.View');
    if (!canManagePromotions && canManageVouchers) {
      _activeSubformTab = PromotionHubKind.voucher;
    }

    setState(() {
      _selectedCampaign = campaign;
      _subformError = null;
    });
    await _fetchCampaignDetail(campaign);
  }

  Future<void> _fetchCampaignDetail(PromotionCampaign summary) async {
    final reqId = ++_detailRequestId;
    setState(() {
      _isLoadingDetail = true;
      _subformError = null;
    });

    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;

    try {
      final detail = await apiService.getPromotionCampaignById(
        summary.campaignId,
        token: token,
      );
      if (!mounted || reqId != _detailRequestId) return;

      if (detail != null) {
        setState(() {
          _selectedCampaign = detail;
          _isLoadingDetail = false;
          _subformError = null;
        });
      } else {
        setState(() {
          _isLoadingDetail = false;
          _subformError = 'Không thể tải chi tiết đợt khuyến mãi.';
        });
      }
    } catch (e) {
      if (!mounted || reqId != _detailRequestId) return;
      setState(() {
        _isLoadingDetail = false;
        _subformError = 'Lỗi kết nối khi tải chi tiết đợt khuyến mãi: $e';
      });
    }
  }

  Future<void> _openCreateCampaignDialog() async {
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PromotionCampaignFormDialog(
        onSaved: (saved) {
          _loadCampaigns(reselectCampaignId: saved?.campaignId);
        },
      ),
    );
  }

  Future<void> _openEditCampaignDialog(PromotionCampaign campaign) async {
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PromotionCampaignFormDialog(
        existingCampaign: campaign,
        onSaved: (_) {
          _loadCampaigns(reselectCampaignId: campaign.campaignId);
        },
      ),
    );
  }

  Future<void> _handleToggleCampaignActive(PromotionCampaign campaign) async {
    if (_togglingCampaignIds.contains(campaign.campaignId)) return;
    setState(() {
      _togglingCampaignIds.add(campaign.campaignId);
      if (_selectedCampaign?.campaignId == campaign.campaignId) {
        _isTogglingCampaign = true;
      }
    });

    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;

    try {
      final res = await apiService.togglePromotionCampaignActive(
        campaign.campaignId,
        token: token,
      );
      if (!mounted) return;
      if (res.success) {
        AppToast.success(
          context,
          res.message.isNotEmpty
              ? res.message
              : 'Cập nhật trạng thái đợt khuyến mãi thành công!',
        );
        await _loadCampaigns(reselectCampaignId: _selectedCampaign?.campaignId);
      } else {
        AppToast.error(
          context,
          res.message.isNotEmpty
              ? res.message
              : 'Cập nhật trạng thái thất bại.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _togglingCampaignIds.remove(campaign.campaignId);
          _isTogglingCampaign = false;
        });
      }
    }
  }

  Future<void> _handleDeleteCampaign(PromotionCampaign campaign) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa đợt khuyến mãi'),
        content: Text(
          'Bạn có chắc chắn muốn xóa đợt "${campaign.campaignCode} — ${campaign.name}"?',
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

    final res = await apiService.deletePromotionCampaign(
      campaign.campaignId,
      token: token,
    );
    if (!mounted) return;
    if (res.success) {
      AppToast.success(
        context,
        res.message.isNotEmpty ? res.message : 'Đã xóa đợt khuyến mãi!',
      );
      if (_selectedCampaign?.campaignId == campaign.campaignId) {
        _closeSubform();
      }
      await _loadCampaigns();
    } else {
      AppToast.error(
        context,
        res.message.isNotEmpty ? res.message : 'Không thể xóa đợt khuyến mãi.',
      );
    }
  }

  Future<void> _openCreateChildDialog(
    PromotionCampaign campaign,
    PromotionHubKind initialKind,
  ) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final canCreatePromo = authProvider.can('Promotions.Create');
    final canCreateVoucher = authProvider.can('Vouchers.Create');
    if (!canCreatePromo && !canCreateVoucher) return;

    final effectiveKind = (initialKind == PromotionHubKind.voucher && canCreateVoucher)
        ? PromotionHubKind.voucher
        : (canCreatePromo ? initialKind : PromotionHubKind.voucher);

    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UnifiedPromotionFormDialog(
        campaignId: campaign.campaignId,
        campaignCode: campaign.campaignCode,
        campaignName: campaign.name,
        initialKind: effectiveKind,
        canCreatePromotion: canCreatePromo,
        canCreateVoucher: canCreateVoucher,
        onSaved: () {
          _loadCampaigns(reselectCampaignId: campaign.campaignId);
        },
      ),
    );
  }

  Future<void> _openChildDetailDialog(UnifiedPromotionItem item) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final canUpdate = item.isVoucher
        ? authProvider.can('Vouchers.Update')
        : authProvider.can('Promotions.Update');

    await showDialog<void>(
      context: context,
      builder: (_) => UnifiedPromotionDetailDialog(
        item: item,
        canEdit: canUpdate,
        onEdit: canUpdate ? () => _openEditChildDialog(item) : null,
      ),
    );
  }

  Future<void> _openEditChildDialog(UnifiedPromotionItem item) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    final parent = _selectedCampaign;
    final campaignId = item.campaignId > 0
        ? item.campaignId
        : (parent?.campaignId ?? 0);

    if (item.isProduct && item.promotion != null) {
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
          campaignId: campaignId,
          campaignCode: parent?.campaignCode ?? item.campaignCode,
          campaignName: parent?.name ?? item.campaignName,
          initialKind: PromotionHubKind.product,
          existingPromotion: target,
          onSaved: () => _loadCampaigns(reselectCampaignId: campaignId),
        ),
      );
    } else if (item.isOrder && item.orderPromotion != null) {
      OrderPromotion target = item.orderPromotion!;
      try {
        final full = await apiService.getOrderPromotionById(
          target.orderPromotionId,
          token: token,
        );
        if (full != null) target = full;
      } catch (_) {}
      if (!mounted) return;

      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => UnifiedPromotionFormDialog(
          campaignId: campaignId,
          campaignCode: parent?.campaignCode ?? item.campaignCode,
          campaignName: parent?.name ?? item.campaignName,
          initialKind: PromotionHubKind.order,
          existingOrderPromotion: target,
          onSaved: () => _loadCampaigns(reselectCampaignId: campaignId),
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
          campaignId: campaignId,
          campaignCode: parent?.campaignCode ?? item.campaignCode,
          campaignName: parent?.name ?? item.campaignName,
          initialKind: PromotionHubKind.voucher,
          existingVoucher: target,
          onSaved: () => _loadCampaigns(reselectCampaignId: campaignId),
        ),
      );
    }
  }

  Future<void> _handleToggleChildActive(UnifiedPromotionItem item) async {
    if (_togglingChildKeys.contains(item.uniqueKey)) return;
    setState(() => _togglingChildKeys.add(item.uniqueKey));

    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;

    try {
      final res = item.isProduct
          ? await apiService.togglePromotionActive(item.id, token: token)
          : (item.isOrder
              ? await apiService.toggleOrderPromotionActive(item.id, token: token)
              : await apiService.toggleVoucherActive(item.id, token: token));

      if (!mounted) return;
      if (res.success) {
        AppToast.success(
          context,
          res.message.isNotEmpty ? res.message : 'Cập nhật trạng thái thành công!',
        );
        if (_selectedCampaign != null) {
          await _fetchCampaignDetail(_selectedCampaign!);
        }
      } else {
        AppToast.error(
          context,
          res.message.isNotEmpty ? res.message : 'Cập nhật trạng thái thất bại.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _togglingChildKeys.remove(item.uniqueKey));
      }
    }
  }

  Future<void> _handleDeleteChild(UnifiedPromotionItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa ưu đãi'),
        content: Text(
          'Bạn có chắc chắn muốn xóa ${item.isVoucher ? 'voucher "${item.code}"' : '"${item.title}"'}?',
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

    final res = item.isProduct
        ? await apiService.deletePromotion(item.id, token: token)
        : (item.isOrder
            ? await apiService.deleteOrderPromotion(item.id, token: token)
            : await apiService.deleteVoucher(item.id, token: token));

    if (!mounted) return;
    if (res.success) {
      AppToast.success(
        context,
        res.message.isNotEmpty ? res.message : 'Đã xóa ưu đãi thành công!',
      );
      await _loadCampaigns(reselectCampaignId: _selectedCampaign?.campaignId);
    } else {
      AppToast.error(
        context,
        res.message.isNotEmpty ? res.message : 'Không thể xóa ưu đãi này.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final cardBorder =
        isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;

    final canManagePromotions = authProvider.can('Promotions.View');
    final canManageVouchers = authProvider.can('Vouchers.View');
    final canCreateCampaign = authProvider.can('Promotions.Create');
    final canEditCampaign = authProvider.can('Promotions.Update');
    final canDeleteCampaign = authProvider.can('Promotions.Delete');
    final canCreateAnyChild =
        authProvider.can('Promotions.Create') || authProvider.can('Vouchers.Create');

    final filtered = _campaigns.where((c) {
      final effStatus = !c.isActive ? 'INACTIVE' : c.status.toUpperCase();
      if (_statusFilter != 'ALL' && effStatus != _statusFilter) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        if (!c.name.toLowerCase().contains(q) &&
            !c.campaignCode.toLowerCase().contains(q)) {
          return false;
        }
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

    final hasSelection = _selectedCampaign != null;

    final headerSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        PageHeader(
          title: 'Chương trình khuyến mãi',
          subtitle:
              'Theo dõi và thiết lập đợt khuyến mãi, ưu đãi sản phẩm, hóa đơn và voucher',
          action: canCreateCampaign
              ? AppButton(
                  key: const ValueKey('create_campaign_btn'),
                  label: 'Tạo đợt khuyến mãi',
                  icon: Icons.add_rounded,
                  variant: AppButtonVariant.primary,
                  onPressed: _openCreateCampaignDialog,
                )
              : null,
        ),
        const SizedBox(height: AppTokens.space16),
        LayoutBuilder(
          builder: (context, barConstraints) {
            final searchField = SizedBox(
              height: 40,
              child: TextField(
                key: const ValueKey('campaign_search_field'),
                controller: _searchCtrl,
                style: TextStyle(fontSize: 13, color: textPrimary),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Tìm mã đợt (CT0001), tên đợt khuyến mãi...',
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
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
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
            );

            final statusDropdown = SizedBox(
              width: 210,
              child: AppSelect<String>(
                key: const ValueKey('campaign_status_select'),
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
            );

            final resetBtn = (_searchQuery.trim().isNotEmpty || _statusFilter != 'ALL')
                ? FilterResetIconButton(
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {
                        _searchQuery = '';
                        _statusFilter = 'ALL';
                        _currentPage = 1;
                      });
                    },
                  )
                : null;

            if (barConstraints.maxWidth >= 680) {
              return Row(
                children: [
                  Expanded(child: searchField),
                  const SizedBox(width: 12),
                  statusDropdown,
                  if (resetBtn != null) ...[
                    const SizedBox(width: 8),
                    resetBtn,
                  ],
                ],
              );
            }

            return Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                searchField,
                statusDropdown,
                ?resetBtn,
              ],
            );
          },
        ),
        const SizedBox(height: AppTokens.space16),
      ],
    );

    final mainTable = _buildMainTable(
      isDark: isDark,
      cardBorder: cardBorder,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      pageItems: pageItems,
      totalItems: totalItems,
      totalPages: totalPages,
      safePage: safePage,
      canEditCampaign: canEditCampaign,
      canDeleteCampaign: canDeleteCampaign,
    );

    final rightPanel = _selectedCampaign == null
        ? const PromotionCampaignSubformPlaceholder()
        : PromotionCampaignSubformPanel(
            campaign: _selectedCampaign!,
            activeTab: _activeSubformTab,
            isLoadingDetail: _isLoadingDetail,
            errorMessage: _subformError,
            canManagePromotions: canManagePromotions,
            canManageVouchers: canManageVouchers,
            canCreateAnyChild: canCreateAnyChild,
            isTogglingCampaign: _isTogglingCampaign,
            togglingChildKeys: _togglingChildKeys,
            onTabChanged: (tab) => setState(() => _activeSubformTab = tab),
            onClose: _closeSubform,
            onRetryLoad: () => _fetchCampaignDetail(_selectedCampaign!),
            onEditCampaign: () => _openEditCampaignDialog(_selectedCampaign!),
            onToggleCampaignActive: () =>
                _handleToggleCampaignActive(_selectedCampaign!),
            onDeleteCampaign: () => _handleDeleteCampaign(_selectedCampaign!),
            onAddChild: (kind) =>
                _openCreateChildDialog(_selectedCampaign!, kind),
            onViewChildDetail: _openChildDetailDialog,
            onEditChild: _openEditChildDialog,
            onToggleChildActive: _handleToggleChildActive,
            onDeleteChild: _handleDeleteChild,
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1050;

        if (isDesktop) {
          return Padding(
            padding: const EdgeInsets.all(AppTokens.space16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                headerSection,
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 1,
                        child: SingleChildScrollView(child: mainTable),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 1,
                        child: rightPanel,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppTokens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              headerSection,
              mainTable,
              const SizedBox(height: AppTokens.space16),
              SizedBox(
                height: hasSelection ? 560 : 340,
                child: rightPanel,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMainTable({
    required bool isDark,
    required Color cardBorder,
    required Color textPrimary,
    required Color textSecondary,
    required List<PromotionCampaign> pageItems,
    required int totalItems,
    required int totalPages,
    required int safePage,
    required bool canEditCampaign,
    required bool canDeleteCampaign,
  }) {
    if (_errorMessage != null) {
      return Container(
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
              onPressed: _loadCampaigns,
            ),
          ],
        ),
      );
    }

    return SmoothLoadingWrapper(
      isLoading: _isLoading,
      hasData: _campaigns.isNotEmpty,
      initialMinHeight: 340,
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
                    Icons.campaign_outlined,
                    size: 44,
                    color: textSecondary.withValues(alpha: 0.55),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Chưa có đợt khuyến mãi phù hợp.',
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
                    child: DataTable(
                      showCheckboxColumn: false,
                      headingRowHeight: 40,
                      dataRowMinHeight: 48,
                      dataRowMaxHeight: 56,
                      columnSpacing: 14,
                      horizontalMargin: 14,
                      headingRowColor: WidgetStateProperty.all(
                        isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                      ),
                      columns: [
                        _colHeader('Mã đợt', textPrimary),
                        _colHeader('Tên đợt khuyến mãi', textPrimary),
                        _colHeader('Thời gian', textPrimary),
                        _colHeader('Ưu đãi con', textPrimary),
                        _colHeader('Trạng thái', textPrimary),
                        _colHeader('Thao tác', textPrimary),
                      ],
                      rows: pageItems.map((c) {
                        final isSelected =
                            _selectedCampaign?.campaignId == c.campaignId;
                        final effStatus =
                            !c.isActive ? 'INACTIVE' : c.status.toUpperCase();
                        final isToggling =
                            _togglingCampaignIds.contains(c.campaignId);

                        return DataRow(
                          selected: false,
                          color: WidgetStateProperty.resolveWith<Color?>((states) {
                            if (isSelected) {
                              return isDark
                                  ? AppColors.primary.withValues(alpha: 0.16)
                                  : const Color(0xFFEFF6FF);
                            }
                            if (states.contains(WidgetState.hovered)) {
                              return isDark
                                  ? const Color(0xFF1E293B).withValues(alpha: 0.6)
                                  : const Color(0xFFF8FAFC);
                            }
                            if (states.contains(WidgetState.pressed)) {
                              return isDark
                                  ? AppColors.primary.withValues(alpha: 0.22)
                                  : const Color(0xFFDBEAFE);
                            }
                            return null;
                          }),
                          onSelectChanged: (_) => _selectCampaign(c),
                          cells: [
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 3.5,
                                    height: 18,
                                    margin: const EdgeInsets.only(right: 8),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.primary
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  Text(
                                    c.campaignCode,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            DataCell(
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 185),
                                child: Text(
                                  c.name,
                                  key: ValueKey('campaign_row_${c.campaignId}'),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _dateFormat.format(c.startDate),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'đến ${_dateFormat.format(c.endDate)}',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            DataCell(
                              Text(
                                '${c.productPromotionCount} SP • ${c.orderPromotionCount} HĐ • ${c.voucherCount} VC',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                            DataCell(_buildStatusBadge(effStatus)),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (canEditCampaign) ...[
                                    Tooltip(
                                      message: 'Chỉnh sửa đợt',
                                      child: IconButton(
                                        icon: Icon(
                                          Icons.edit_outlined,
                                          size: 16,
                                          color: textSecondary,
                                        ),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 28,
                                          minHeight: 28,
                                        ),
                                        onPressed: () =>
                                            _openEditCampaignDialog(c),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Tooltip(
                                      message: c.isActive
                                          ? 'Tạm dừng đợt'
                                          : 'Kích hoạt đợt',
                                      child: IconButton(
                                        icon: isToggling
                                            ? const SizedBox(
                                                width: 15,
                                                height: 15,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : Icon(
                                                c.isActive
                                                    ? Icons.pause_circle_outline_rounded
                                                    : Icons.check_circle_outline,
                                                size: 16,
                                                color: c.isActive
                                                    ? AppColors.warning
                                                    : AppColors.success,
                                              ),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 28,
                                          minHeight: 28,
                                        ),
                                        onPressed: isToggling
                                            ? null
                                            : () =>
                                                _handleToggleCampaignActive(c),
                                      ),
                                    ),
                                  ],
                                  if (canDeleteCampaign && c.totalChildCount == 0) ...[
                                    const SizedBox(width: 4),
                                    Tooltip(
                                      message: 'Xóa đợt',
                                      child: IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 16,
                                          color: AppColors.danger,
                                        ),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 28,
                                          minHeight: 28,
                                        ),
                                        onPressed: () =>
                                            _handleDeleteCampaign(c),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                  if (totalItems > 0)
                    AppPagination(
                      currentPage: safePage,
                      totalPages: totalPages,
                      totalItems: totalItems,
                      itemsPerPage: _itemsPerPage,
                      onPageChanged: (page) =>
                          setState(() => _currentPage = page),
                      onItemsPerPageChanged: (size) => setState(() {
                        _itemsPerPage = size;
                        _currentPage = 1;
                      }),
                    ),
                ],
              ),
            ),
    );
  }

  DataColumn _colHeader(String label, Color color) {
    return DataColumn(
      label: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: color,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
        return const StatusBadge(label: 'Đang diễn ra', color: AppColors.success);
      case 'UPCOMING':
        return const StatusBadge(label: 'Sắp diễn ra', color: AppColors.info);
      case 'EXPIRED':
        return const StatusBadge(label: 'Đã kết thúc', color: Color(0xFF64748B));
      case 'INACTIVE':
      default:
        return const StatusBadge(label: 'Tạm dừng', color: AppColors.warning);
    }
  }
}
