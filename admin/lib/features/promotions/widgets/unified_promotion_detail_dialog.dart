import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/order_promotion.dart';
import '../../../core/models/promotion.dart';
import '../../../core/models/voucher.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/unified_promotion_item.dart';

/// Hộp thoại xem chi tiết (read-only) cho cả Khuyến mãi sản phẩm và Voucher.
class UnifiedPromotionDetailDialog extends StatefulWidget {
  final UnifiedPromotionItem item;
  final bool canEdit;
  final VoidCallback? onEdit;

  const UnifiedPromotionDetailDialog({
    super.key,
    required this.item,
    this.canEdit = false,
    this.onEdit,
  });

  @override
  State<UnifiedPromotionDetailDialog> createState() =>
      _UnifiedPromotionDetailDialogState();
}

class _UnifiedPromotionDetailDialogState
    extends State<UnifiedPromotionDetailDialog> {
  final _currencyFormat =
      NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0);
  final _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');
  final _dateFormat = DateFormat('dd/MM/yyyy');

  bool _isLoadingDetail = true;
  Promotion? _promotion;
  OrderPromotion? _orderPromotion;
  Voucher? _voucher;

  @override
  void initState() {
    super.initState();
    _promotion = widget.item.promotion;
    _orderPromotion = widget.item.orderPromotion;
    _voucher = widget.item.voucher;
    _fetchFullDetail();
  }

  Future<void> _fetchFullDetail() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;

    try {
      if (widget.item.isProduct) {
        final full = await apiService.getPromotionById(
          widget.item.id,
          token: token,
        );
        if (mounted && full != null) {
          setState(() => _promotion = full);
        }
      } else if (widget.item.isOrder) {
        final full = await apiService.getOrderPromotionById(
          widget.item.id,
          token: token,
        );
        if (mounted && full != null) {
          setState(() => _orderPromotion = full);
        }
      } else {
        final full = await apiService.getVoucherById(
          widget.item.id,
          token: token,
        );
        if (mounted && full != null) {
          setState(() => _voucher = full);
        }
      }
    } catch (_) {
      // Giữ lại dữ liệu tóm tắt ban đầu nếu gọi chi tiết thất bại
    } finally {
      if (mounted) {
        setState(() => _isLoadingDetail = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final bgColor = isDark ? AppColors.darkCard : Colors.white;
    final surfaceColor =
        isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final borderColor =
        isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final item = widget.item.isProduct && _promotion != null
        ? UnifiedPromotionItem.fromPromotion(_promotion!)
        : (widget.item.isOrder && _orderPromotion != null
            ? UnifiedPromotionItem.fromOrderPromotion(_orderPromotion!)
            : (widget.item.isVoucher && _voucher != null
                ? UnifiedPromotionItem.fromVoucher(_voucher!)
                : widget.item));

    return Dialog(
      key: const ValueKey('unified_promotion_detail_dialog'),
      backgroundColor: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: borderColor),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 660, maxHeight: 740),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _buildKindBadge(item, isDark),
                            _buildStatusBadge(item, isDark),
                            if (item.isVoucher && _voucher != null)
                              _buildVisibilityBadge(_voucher!.isPublic, isDark),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (item.code != null && item.code!.isNotEmpty)
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  item.code!,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: textPrimary,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: item.isVoucher
                                    ? 'Sao chép mã voucher'
                                    : 'Sao chép mã khuyến mãi',
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  Icons.copy_rounded,
                                  size: 16,
                                  color: textSecondary,
                                ),
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(text: item.code!),
                                  );
                                  AppToast.success(
                                    context,
                                    'Đã sao chép mã ${item.code!}',
                                  );
                                },
                              ),
                            ],
                          ),
                        Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: textSecondary),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: borderColor),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.isProduct)
                      _buildProductDetails(
                        item: item,
                        promotion: _promotion,
                        isDark: isDark,
                        surfaceColor: surfaceColor,
                        borderColor: borderColor,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      )
                    else if (item.isOrder)
                      _buildOrderDetails(
                        item: item,
                        orderPromotion: _orderPromotion,
                        surfaceColor: surfaceColor,
                        borderColor: borderColor,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      )
                    else
                      _buildVoucherDetails(
                        item: item,
                        voucher: _voucher,
                        isDark: isDark,
                        surfaceColor: surfaceColor,
                        borderColor: borderColor,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                  ],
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
                    label: 'Đóng',
                    variant: AppButtonVariant.outline,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  if (widget.canEdit && widget.onEdit != null) ...[
                    const SizedBox(width: 10),
                    AppButton(
                      key: const ValueKey('unified_detail_edit_btn'),
                      label: 'Chỉnh sửa',
                      icon: Icons.edit_outlined,
                      variant: AppButtonVariant.primary,
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onEdit!();
                      },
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

  Widget _buildProductDetails({
    required UnifiedPromotionItem item,
    required Promotion? promotion,
    required bool isDark,
    required Color surfaceColor,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final variants = promotion?.variants ?? const <PromotionVariantItem>[];
    final variantCount =
        variants.isNotEmpty ? variants.length : (promotion?.variantCount ?? 0);
    final description = (promotion?.description ?? '').trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoGrid(
          surfaceColor: surfaceColor,
          borderColor: borderColor,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          items: [
            _DetailStat(
              label: 'Đợt khuyến mãi',
              value: item.campaignName.isNotEmpty
                  ? '${item.campaignCode} — ${item.campaignName}'
                  : item.campaignCode,
            ),
            _DetailStat(
              label: 'Mức giảm giá',
              value: item.formattedDiscount(_currencyFormat),
              highlight: true,
            ),
            _DetailStat(
              label: 'Hình thức',
              value: item.discountType.toUpperCase() == 'PERCENTAGE'
                  ? 'Giảm theo phần trăm (%)'
                  : 'Giảm số tiền cố định (VNĐ)',
            ),
            _DetailStat(
              label: 'Thời gian áp dụng',
              value:
                  '${_dateFormat.format(item.startDate)} – ${_dateFormat.format(item.endDate)}',
            ),
            _DetailStat(
              label: 'Sản phẩm áp dụng',
              value: '$variantCount biến thể',
            ),
            _DetailStat(
              label: 'Lượt đã sử dụng',
              value: '${promotion?.usedCount ?? 0} đơn hàng',
            ),
            _DetailStat(
              label: 'Ngày tạo',
              value: _dateTimeFormat.format(item.createdAt),
            ),
          ],
        ),
        if (description.isNotEmpty) ...[
          const SizedBox(height: 18),
          _buildSectionTitle('Mô tả chương trình', textPrimary),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              description,
              style: TextStyle(fontSize: 13.5, color: textPrimary, height: 1.45),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionTitle(
              'Danh sách sản phẩm áp dụng ($variantCount)',
              textPrimary,
            ),
            if (_isLoadingDetail)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (variants.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              _isLoadingDetail
                  ? 'Đang tải danh sách sản phẩm áp dụng...'
                  : 'Chưa có thông tin chi tiết biến thể sản phẩm.',
              style: TextStyle(fontSize: 13, color: textSecondary),
              textAlign: TextAlign.center,
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: variants.length,
              separatorBuilder: (_, _) => Divider(height: 1, color: borderColor),
              itemBuilder: (context, index) {
                final v = variants[index];
                final imageUrl = v.imageUrl?.trim();
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1E293B)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: borderColor),
                        ),
                        child: (imageUrl != null && imageUrl.isNotEmpty)
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(7),
                                child: Image.network(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Icon(
                                    Icons.devices_outlined,
                                    size: 20,
                                    color: textSecondary,
                                  ),
                                ),
                              )
                            : Icon(
                                Icons.image_outlined,
                                size: 20,
                                color: textSecondary,
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              v.fullName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Tồn kho: ${v.stockQuantity}',
                              style: TextStyle(
                                fontSize: 12,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _currencyFormat.format(v.promotionalPrice),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          if (v.originalPrice > v.promotionalPrice)
                            Text(
                              _currencyFormat.format(v.originalPrice),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: textSecondary,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildOrderDetails({
    required UnifiedPromotionItem item,
    required OrderPromotion? orderPromotion,
    required Color surfaceColor,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final minOrderValue = orderPromotion?.minOrderValue ?? item.minOrderValue ?? 0;
    final maxDiscount = orderPromotion?.maxDiscountAmount ?? item.maxDiscountAmount;
    final usedCount = orderPromotion?.usedCount ?? 0;
    final description = (orderPromotion?.description ?? '').trim();

    final minOrderText = minOrderValue > 0
        ? _currencyFormat.format(minOrderValue)
        : 'Không yêu cầu';
    final maxDiscountText = maxDiscount != null && maxDiscount > 0
        ? _currencyFormat.format(maxDiscount)
        : 'Không giới hạn';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoGrid(
          surfaceColor: surfaceColor,
          borderColor: borderColor,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          items: [
            _DetailStat(
              label: 'Đợt khuyến mãi',
              value: item.campaignName.isNotEmpty
                  ? '${item.campaignCode} — ${item.campaignName}'
                  : item.campaignCode,
            ),
            _DetailStat(
              label: 'Mức giảm giá',
              value: item.formattedDiscount(_currencyFormat),
              highlight: true,
            ),
            if (item.discountType.toUpperCase() == 'PERCENTAGE')
              _DetailStat(
                label: 'Giảm tối đa',
                value: maxDiscountText,
              ),
            _DetailStat(
              label: 'Đơn hàng tối thiểu',
              value: minOrderText,
            ),
            _DetailStat(
              label: 'Lượt đã sử dụng',
              value: '$usedCount đơn hàng',
            ),
            const _DetailStat(
              label: 'Cơ chế áp dụng',
              value: 'Tự động áp dụng khi đủ điều kiện',
            ),
            _DetailStat(
              label: 'Thời gian hiệu lực',
              value:
                  '${_dateFormat.format(item.startDate)} – ${_dateFormat.format(item.endDate)}',
            ),
            _DetailStat(
              label: 'Ngày tạo',
              value: _dateTimeFormat.format(item.createdAt),
            ),
          ],
        ),
        if (description.isNotEmpty) ...[
          const SizedBox(height: 18),
          _buildSectionTitle('Mô tả chương trình', textPrimary),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              description,
              style: TextStyle(fontSize: 13.5, color: textPrimary, height: 1.45),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildVoucherDetails({
    required UnifiedPromotionItem item,
    required Voucher? voucher,
    required bool isDark,
    required Color surfaceColor,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final v = voucher;
    final usedCount = v?.usedCount ?? 0;
    final usageLimitText = v?.usageLimit != null
        ? '$usedCount / ${v!.usageLimit} lượt'
        : '$usedCount / Không giới hạn';
    final minOrderText = (v?.minOrderValue ?? 0) > 0
        ? _currencyFormat.format(v!.minOrderValue)
        : 'Không yêu cầu';
    final maxDiscountText = v?.maxDiscountAmount != null && v!.maxDiscountAmount! > 0
        ? _currencyFormat.format(v.maxDiscountAmount!)
        : 'Không giới hạn';
    final description = (v?.description ?? '').trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoGrid(
          surfaceColor: surfaceColor,
          borderColor: borderColor,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          items: [
            _DetailStat(
              label: 'Đợt khuyến mãi',
              value: item.campaignName.isNotEmpty
                  ? '${item.campaignCode} — ${item.campaignName}'
                  : item.campaignCode,
            ),
            _DetailStat(
              label: 'Mức giảm giá',
              value: item.formattedDiscount(_currencyFormat),
              highlight: true,
            ),
            if (item.discountType.toUpperCase() == 'PERCENTAGE')
              _DetailStat(
                label: 'Giảm tối đa',
                value: maxDiscountText,
              ),
            _DetailStat(
              label: 'Đơn hàng tối thiểu',
              value: minOrderText,
            ),
            _DetailStat(
              label: 'Lượt sử dụng',
              value: usageLimitText,
            ),
            _DetailStat(
              label: 'Đã lưu vào ví khách',
              value: '${v?.totalClaimedCount ?? 0} lượt',
            ),
            _DetailStat(
              label: 'Giới hạn mỗi khách',
              value: '${v?.limitPerUser ?? 1} lần',
            ),
            _DetailStat(
              label: 'Thời gian hiệu lực',
              value:
                  '${_dateFormat.format(item.startDate)} – ${_dateFormat.format(item.endDate)}',
            ),
            _DetailStat(
              label: 'Ngày tạo',
              value: _dateTimeFormat.format(item.createdAt),
            ),
          ],
        ),
        if (description.isNotEmpty) ...[
          const SizedBox(height: 18),
          _buildSectionTitle('Mô tả voucher', textPrimary),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              description,
              style: TextStyle(fontSize: 13.5, color: textPrimary, height: 1.45),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInfoGrid({
    required Color surfaceColor,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
    required List<_DetailStat> items,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final colCount = constraints.maxWidth >= 440 ? 2 : 1;
        const spacing = 12.0;
        final itemWidth =
            (constraints.maxWidth - spacing * (colCount - 1)) / colCount;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: items.map((stat) {
            return SizedBox(
              width: itemWidth,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stat.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stat.value,
                      style: TextStyle(
                        fontSize: stat.highlight ? 16 : 14,
                        fontWeight: FontWeight.w700,
                        color: stat.highlight ? AppColors.primary : textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title, Color textPrimary) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: textPrimary,
      ),
    );
  }

  Widget _buildKindBadge(UnifiedPromotionItem item, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: item.isOrder
            ? (isDark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5))
            : item.isProduct
                ? (isDark ? const Color(0xFF1E3A5F) : AppColors.infoBg)
                : (isDark ? const Color(0xFF3B1F47) : const Color(0xFFF5F3FF)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        item.kindLabel,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: item.isOrder
              ? (isDark ? const Color(0xFF34D399) : const Color(0xFF059669))
              : (item.isProduct ? AppColors.primary : const Color(0xFF7C3AED)),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(UnifiedPromotionItem item, bool isDark) {
    Color fg;
    Color bg;
    switch (item.effectiveStatus) {
      case 'ACTIVE':
        fg = AppColors.success;
        bg = isDark ? const Color(0xFF064E3B) : AppColors.successBg;
        break;
      case 'UPCOMING':
        fg = AppColors.info;
        bg = isDark ? const Color(0xFF1E3A5F) : AppColors.infoBg;
        break;
      case 'INACTIVE':
        fg = AppColors.warning;
        bg = isDark ? const Color(0xFF451A03) : AppColors.warningBg;
        break;
      case 'EXPIRED':
      default:
        fg = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
        bg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        item.statusLabel,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildVisibilityBadge(bool isPublic, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPublic ? Icons.public_rounded : Icons.lock_outline_rounded,
            size: 13,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
          const SizedBox(width: 4),
          Text(
            isPublic ? 'Công khai trên kho' : 'Riêng tư',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailStat {
  final String label;
  final String value;
  final bool highlight;

  const _DetailStat({
    required this.label,
    required this.value,
    this.highlight = false,
  });
}

