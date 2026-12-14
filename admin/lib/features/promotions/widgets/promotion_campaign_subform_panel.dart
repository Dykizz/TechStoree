import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/promotion_campaign.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_select.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/unified_promotion_item.dart';

/// Subform bên phải trong bố cục Main–Subform 2 cấp:
/// Hiển thị thông tin Đợt khuyến mãi cha và 3 tab con (Sản phẩm | Hóa đơn | Voucher).
class PromotionCampaignSubformPanel extends StatefulWidget {
  final PromotionCampaign campaign;
  final PromotionHubKind activeTab;
  final bool isLoadingDetail;
  final String? errorMessage;
  final bool canManagePromotions;
  final bool canManageVouchers;
  final bool canCreateAnyChild;
  final bool isTogglingCampaign;
  final Set<String> togglingChildKeys;
  final ValueChanged<PromotionHubKind> onTabChanged;
  final VoidCallback onClose;
  final VoidCallback onRetryLoad;
  final VoidCallback onEditCampaign;
  final VoidCallback onToggleCampaignActive;
  final VoidCallback onDeleteCampaign;
  final ValueChanged<PromotionHubKind> onAddChild;
  final ValueChanged<UnifiedPromotionItem> onViewChildDetail;
  final ValueChanged<UnifiedPromotionItem> onEditChild;
  final ValueChanged<UnifiedPromotionItem> onToggleChildActive;
  final ValueChanged<UnifiedPromotionItem> onDeleteChild;

  const PromotionCampaignSubformPanel({
    super.key,
    required this.campaign,
    required this.activeTab,
    required this.isLoadingDetail,
    required this.errorMessage,
    required this.canManagePromotions,
    required this.canManageVouchers,
    required this.canCreateAnyChild,
    required this.isTogglingCampaign,
    required this.togglingChildKeys,
    required this.onTabChanged,
    required this.onClose,
    required this.onRetryLoad,
    required this.onEditCampaign,
    required this.onToggleCampaignActive,
    required this.onDeleteCampaign,
    required this.onAddChild,
    required this.onViewChildDetail,
    required this.onEditChild,
    required this.onToggleChildActive,
    required this.onDeleteChild,
  });

  @override
  State<PromotionCampaignSubformPanel> createState() =>
      _PromotionCampaignSubformPanelState();
}

class _PromotionCampaignSubformPanelState
    extends State<PromotionCampaignSubformPanel> {
  final TextEditingController _childSearchCtrl = TextEditingController();
  String _childSearchQuery = '';
  String _childStatusFilter = 'ALL';

  @override
  void didUpdateWidget(covariant PromotionCampaignSubformPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.campaign.campaignId != oldWidget.campaign.campaignId ||
        widget.activeTab != oldWidget.activeTab) {
      if (_childSearchQuery.isNotEmpty || _childStatusFilter != 'ALL') {
        _childSearchCtrl.clear();
        _childSearchQuery = '';
        _childStatusFilter = 'ALL';
      }
    }
  }

  @override
  void dispose() {
    _childSearchCtrl.dispose();
    super.dispose();
  }

  void _resetChildFilters() {
    _childSearchCtrl.clear();
    setState(() {
      _childSearchQuery = '';
      _childStatusFilter = 'ALL';
    });
  }

  String get _childSearchHint {
    switch (widget.activeTab) {
      case PromotionHubKind.product:
        return 'Tìm mã (SP0001), tên khuyến mãi...';
      case PromotionHubKind.order:
        return 'Tìm mã (HD0001), tên khuyến mãi hóa đơn...';
      case PromotionHubKind.voucher:
        return 'Tìm mã voucher, tiêu đề ưu đãi...';
    }
  }

  bool _matchesChildFilter(_CompactChildRow row) {
    if (_childStatusFilter != 'ALL' &&
        row.item.effectiveStatus != _childStatusFilter) {
      return false;
    }
    final q = _childSearchQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    final desc = (row.item.promotion?.description ??
            row.item.orderPromotion?.description ??
            row.item.voucher?.description ??
            '')
        .toLowerCase();
    return row.codeLabel.toLowerCase().contains(q) ||
        row.title.toLowerCase().contains(q) ||
        desc.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCard : Colors.white;
    final surfaceBg =
        isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final borderColor =
        isDark ? AppColors.darkCardBorder : const Color(0xFFE2E8F0);
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final dateFmt = DateFormat('dd/MM/yyyy');
    final currencyFmt = NumberFormat.currency(
      locale: 'vi_VN',
      symbol: '₫',
      decimalDigits: 0,
    );

    final campaign = widget.campaign;
    final effectiveStatus =
        !campaign.isActive ? 'INACTIVE' : campaign.status.toUpperCase();

    return Container(
      key: const ValueKey('campaign_subform_panel'),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Đợt khuyến mãi cha gọn gàng kiểu QuickView
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
            color: isDark
                ? const Color(0xFF1E293B).withValues(alpha: 0.4)
                : const Color(0xFFF1F5F9).withValues(alpha: 0.6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        campaign.campaignCode,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _CampaignStatusBadge(status: effectiveStatus),
                    const Spacer(),
                    IconButton(
                      key: const ValueKey('subform_close_btn'),
                      tooltip: 'Đóng (ESC)',
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(),
                      onPressed: widget.onClose,
                      icon: Icon(Icons.close_rounded, color: textSecondary, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  campaign.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: textSecondary,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${dateFmt.format(campaign.startDate)} – ${dateFmt.format(campaign.endDate)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (widget.canManagePromotions) ...[
                      Tooltip(
                        message: 'Sửa đợt',
                        child: IconButton(
                          key: const ValueKey('subform_edit_campaign_btn'),
                          icon: Icon(Icons.edit_outlined, size: 16, color: textSecondary),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                          onPressed: widget.onEditCampaign,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Tooltip(
                        message: campaign.isActive ? 'Tạm dừng đợt' : 'Kích hoạt đợt',
                        child: IconButton(
                          key: const ValueKey('subform_toggle_campaign_btn'),
                          icon: widget.isTogglingCampaign
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Icon(
                                  campaign.isActive
                                      ? Icons.pause_circle_outline_rounded
                                      : Icons.check_circle_outline,
                                  size: 16,
                                  color: campaign.isActive
                                      ? AppColors.warning
                                      : AppColors.success,
                                ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                          onPressed: widget.isTogglingCampaign ? null : widget.onToggleCampaignActive,
                        ),
                      ),
                      if (campaign.productPromotions.isEmpty &&
                          campaign.orderPromotions.isEmpty &&
                          campaign.vouchers.isEmpty) ...[
                        const SizedBox(width: 2),
                        Tooltip(
                          message: 'Xóa đợt',
                          child: IconButton(
                            key: const ValueKey('subform_delete_campaign_btn'),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: AppColors.danger,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                            onPressed: widget.onDeleteCampaign,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ],
            ),
          ),

          Divider(height: 1, color: borderColor),

          // Thanh Tab 3 loại ưu đãi con + Nút "+ Thêm"
          Container(
            color: cardBg,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        if (widget.canManagePromotions) ...[
                          _ChildTabChip(
                            key: const ValueKey('subform_tab_product'),
                            label: 'Sản phẩm',
                            count: campaign.productPromotions.length,
                            selected: widget.activeTab == PromotionHubKind.product,
                            accentColor: AppColors.primary,
                            onTap: () => widget.onTabChanged(PromotionHubKind.product),
                          ),
                          const SizedBox(width: 6),
                          _ChildTabChip(
                            key: const ValueKey('subform_tab_order'),
                            label: 'Hóa đơn',
                            count: campaign.orderPromotions.length,
                            selected: widget.activeTab == PromotionHubKind.order,
                            accentColor: const Color(0xFF059669),
                            onTap: () => widget.onTabChanged(PromotionHubKind.order),
                          ),
                          const SizedBox(width: 6),
                        ],
                        if (widget.canManageVouchers)
                          _ChildTabChip(
                            key: const ValueKey('subform_tab_voucher'),
                            label: 'Voucher',
                            count: campaign.vouchers.length,
                            selected: widget.activeTab == PromotionHubKind.voucher,
                            accentColor: const Color(0xFF7C3AED),
                            onTap: () => widget.onTabChanged(PromotionHubKind.voucher),
                          ),
                      ],
                    ),
                  ),
                ),
                if (widget.canCreateAnyChild) ...[
                  const SizedBox(width: 8),
                  AppButton(
                    key: const ValueKey('subform_add_child_btn'),
                    label: 'Thêm',
                    icon: Icons.add_rounded,
                    variant: AppButtonVariant.primary,
                    onPressed: () => widget.onAddChild(widget.activeTab),
                  ),
                ],
              ],
            ),
          ),

          Divider(height: 1, color: borderColor),

          // Nội dung Subform theo Tab đang chọn
          Expanded(
            child: _buildBody(
              context: context,
              isDark: isDark,
              cardBg: cardBg,
              surfaceBg: surfaceBg,
              borderColor: borderColor,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              currencyFmt: currencyFmt,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required bool isDark,
    required Color cardBg,
    required Color surfaceBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
    required NumberFormat currencyFmt,
  }) {
    if (widget.isLoadingDetail) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
    }

    if (widget.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 36, color: AppColors.danger),
              const SizedBox(height: 8),
              Text(
                widget.errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: textPrimary, fontSize: 13),
              ),
              const SizedBox(height: 12),
              AppButton(
                label: 'Thử lại',
                icon: Icons.refresh_rounded,
                onPressed: widget.onRetryLoad,
              ),
            ],
          ),
        ),
      );
    }

    return _buildCompactChildList(
      isDark: isDark,
      cardBg: cardBg,
      surfaceBg: surfaceBg,
      borderColor: borderColor,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      currencyFmt: currencyFmt,
    );
  }

  Widget _buildCompactChildList({
    required bool isDark,
    required Color cardBg,
    required Color surfaceBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
    required NumberFormat currencyFmt,
  }) {
    final campaign = widget.campaign;
    late final List<_CompactChildRow> rows;
    late final String emptyMessage;

    if (widget.activeTab == PromotionHubKind.product) {
      emptyMessage = 'Đợt này chưa có khuyến mãi sản phẩm nào.';
      rows = campaign.productPromotions.map((p) {
        final item = UnifiedPromotionItem.fromPromotion(p);
        return _CompactChildRow(
          item: item,
          codeLabel: p.displayCode,
          accentColor: AppColors.primary,
          title: p.name,
          discountLabel: item.formattedDiscount(currencyFmt),
          summaryLine: '${p.variantCount} sản phẩm áp dụng • Đã dùng ${p.usedCount} lượt',
          canManage: widget.canManagePromotions,
        );
      }).toList();
    } else if (widget.activeTab == PromotionHubKind.order) {
      emptyMessage = 'Đợt này chưa có khuyến mãi hóa đơn tự động nào.';
      rows = campaign.orderPromotions.map((op) {
        final item = UnifiedPromotionItem.fromOrderPromotion(op);
        final minOrderText = op.minOrderValue > 0
            ? 'Đơn từ ${currencyFmt.format(op.minOrderValue)}'
            : 'Mọi đơn hàng';
        final maxCap = op.maxDiscountAmount != null && op.maxDiscountAmount! > 0
            ? ' • Tối đa ${currencyFmt.format(op.maxDiscountAmount!)}'
            : '';
        return _CompactChildRow(
          item: item,
          codeLabel: op.promotionCode,
          accentColor: const Color(0xFF059669),
          title: op.name,
          discountLabel: item.formattedDiscount(currencyFmt),
          summaryLine: '$minOrderText$maxCap • Đã dùng ${op.usedCount} lượt',
          canManage: widget.canManagePromotions,
        );
      }).toList();
    } else {
      emptyMessage = 'Đợt này chưa có voucher nào.';
      rows = campaign.vouchers.map((v) {
        final item = UnifiedPromotionItem.fromVoucher(v);
        final usageText = v.usageLimit != null
            ? 'Đã dùng ${v.usedCount}/${v.usageLimit}'
            : 'Đã dùng ${v.usedCount}/∞';
        final minText = v.minOrderValue > 0
            ? 'Đơn từ ${currencyFmt.format(v.minOrderValue)} • '
            : '';
        return _CompactChildRow(
          item: item,
          codeLabel: v.code,
          accentColor: const Color(0xFF7C3AED),
          title: v.title,
          discountLabel: item.formattedDiscount(currencyFmt),
          summaryLine: '$minText$usageText',
          canManage: widget.canManageVouchers,
        );
      }).toList();
    }

    if (rows.isEmpty) {
      return _buildEmptyChildState(emptyMessage, textSecondary);
    }

    final filteredRows = rows.where(_matchesChildFilter).toList();
    final hasActiveFilter =
        _childSearchQuery.trim().isNotEmpty || _childStatusFilter != 'ALL';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: TextField(
                    key: const ValueKey('subform_child_search_field'),
                    controller: _childSearchCtrl,
                    style: TextStyle(fontSize: 12.5, color: textPrimary),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: _childSearchHint,
                      hintStyle: TextStyle(
                        fontSize: 12.5,
                        color: textSecondary.withValues(alpha: 0.7),
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 16,
                        color: textSecondary,
                      ),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      suffixIcon: _childSearchQuery.isNotEmpty
                          ? IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                              icon: const Icon(Icons.clear, size: 15),
                              onPressed: () {
                                _childSearchCtrl.clear();
                                setState(() => _childSearchQuery = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: surfaceBg,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.primary),
                      ),
                    ),
                    onChanged: (val) => setState(() => _childSearchQuery = val),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 148,
                child: AppSelect<String>(
                  key: const ValueKey('subform_child_status_select'),
                  value: _childStatusFilter,
                  groupLabel: 'Trạng thái',
                  placeholder: 'Tất cả',
                  height: 36,
                  isPill: false,
                  options: const [
                    AppSelectOption(value: 'ALL', label: 'Tất cả trạng thái'),
                    AppSelectOption(value: 'ACTIVE', label: 'Đang diễn ra'),
                    AppSelectOption(value: 'UPCOMING', label: 'Sắp diễn ra'),
                    AppSelectOption(value: 'INACTIVE', label: 'Tạm dừng'),
                    AppSelectOption(value: 'EXPIRED', label: 'Đã kết thúc'),
                  ],
                  onChanged: (val) => setState(() => _childStatusFilter = val),
                ),
              ),
            ],
          ),
        ),
        if (hasActiveFilter)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
            child: Text(
              'Tìm thấy ${filteredRows.length}/${rows.length} ưu đãi',
              style: TextStyle(
                fontSize: 11,
                color: textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        Expanded(
          child: filteredRows.isEmpty
              ? _buildNoMatchChildState(cardBg, textSecondary)
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  itemCount: filteredRows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final row = filteredRows[index];
                    return Material(
                      color: surfaceBg,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap: () => widget.onViewChildDetail(row.item),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: row.accentColor.withValues(
                                        alpha: isDark ? 0.22 : 0.1,
                                      ),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      row.codeLabel,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: row.accentColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      row.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    row.discountLabel,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: row.accentColor,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _CampaignStatusBadge(
                                    status: row.item.effectiveStatus,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      row.summaryLine,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: textSecondary,
                                      ),
                                    ),
                                  ),
                                  _buildChildActions(row.item, row.canManage),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildNoMatchChildState(Color cardBg, Color textSecondary) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 36,
              color: textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 8),
            Text(
              'Không tìm thấy ưu đãi nào phù hợp.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 10),
            AppButton(
              label: 'Xóa bộ lọc',
              icon: Icons.filter_alt_off_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: _resetChildFilters,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChildState(
    String message,
    Color textSecondary,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_offer_outlined,
              size: 40,
              color: textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChildActions(UnifiedPromotionItem item, bool canManage) {
    if (!canManage) {
      return const SizedBox.shrink();
    }
    final isToggling = widget.togglingChildKeys.contains(item.uniqueKey);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: 'Chỉnh sửa',
          child: IconButton(
            icon: const Icon(
              Icons.edit_outlined,
              size: 16,
              color: Color(0xFF64748B),
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: () => widget.onEditChild(item),
          ),
        ),
        const SizedBox(width: 4),
        Tooltip(
          message: item.isActive ? 'Tạm dừng' : 'Kích hoạt',
          child: IconButton(
            icon: isToggling
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    item.isActive
                        ? Icons.pause_circle_outline_rounded
                        : Icons.check_circle_outline,
                    size: 16,
                    color: item.isActive
                        ? AppColors.warning
                        : AppColors.success,
                  ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: isToggling ? null : () => widget.onToggleChildActive(item),
          ),
        ),
        const SizedBox(width: 4),
        Tooltip(
          message: 'Xóa',
          child: IconButton(
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 16,
              color: AppColors.danger,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: () => widget.onDeleteChild(item),
          ),
        ),
      ],
    );
  }
}

class _ChildTabChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  const _ChildTabChip({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = selected
        ? accentColor.withValues(alpha: isDark ? 0.22 : 0.12)
        : (isDark ? const Color(0xFF1E293B) : Colors.white);
    final border = selected
        ? accentColor.withValues(alpha: 0.45)
        : (isDark ? AppColors.darkCardBorder : const Color(0xFFE2E8F0));
    final textColor = selected
        ? accentColor
        : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: textColor,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? accentColor.withValues(alpha: 0.16)
                    : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9)),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CampaignStatusBadge extends StatelessWidget {
  final String status;

  const _CampaignStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
        return const StatusBadge(
          label: 'Đang diễn ra',
          color: AppColors.success,
        );
      case 'UPCOMING':
        return const StatusBadge(
          label: 'Sắp diễn ra',
          color: AppColors.info,
        );
      case 'EXPIRED':
        return const StatusBadge(
          label: 'Đã kết thúc',
          color: Color(0xFF64748B),
        );
      case 'INACTIVE':
      default:
        return const StatusBadge(
          label: 'Tạm dừng',
          color: AppColors.warning,
        );
    }
  }
}

/// Khung giữ chỗ mở sẵn bên phải khi chưa chọn đợt khuyến mãi nào (giống bên Phiếu nhập hàng).
class PromotionCampaignSubformPlaceholder extends StatelessWidget {
  const PromotionCampaignSubformPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor =
        isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Container(
      key: const ValueKey('campaign_subform_placeholder'),
      constraints: const BoxConstraints(minHeight: 380),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: (isDark ? Colors.white : AppColors.primary)
                      .withValues(alpha: 0.06),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.local_offer_outlined,
                  size: 36,
                  color: textSecondary.withValues(alpha: 0.45),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Chưa chọn đợt khuyến mãi',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Nhấp vào một đợt khuyến mãi trong danh sách\nđể xem và quản lý các ưu đãi con tại đây',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: textSecondary.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactChildRow {
  final UnifiedPromotionItem item;
  final String codeLabel;
  final Color accentColor;
  final String title;
  final String discountLabel;
  final String summaryLine;
  final bool canManage;

  const _CompactChildRow({
    required this.item,
    required this.codeLabel,
    required this.accentColor,
    required this.title,
    required this.discountLabel,
    required this.summaryLine,
    required this.canManage,
  });
}
