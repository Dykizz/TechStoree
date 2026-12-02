import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/app_toggle_group.dart';
import '../../../core/widgets/data_table_container.dart';
import '../../../core/widgets/smooth_loading_wrapper.dart';
import '../models/statistics_models.dart';
import '../services/statistics_service.dart';
import 'top_products_quarterly_bar_chart.dart';


class TopProductsQuarterlyView extends StatefulWidget {
  final int selectedYear;
  final int selectedQuarter;
  final bool sortAscending;
  final List<ProductQuarterlySalesMatrixRow> quarterlyProducts;
  final bool isLoading;
  final ValueChanged<int> onQuarterChanged;
  final ValueChanged<bool> onSortAscendingChanged;

  const TopProductsQuarterlyView({
    super.key,
    required this.selectedYear,
    required this.selectedQuarter,
    required this.sortAscending,
    required this.quarterlyProducts,
    this.isLoading = false,
    required this.onQuarterChanged,
    required this.onSortAscendingChanged,
  });

  @override
  State<TopProductsQuarterlyView> createState() => _TopProductsQuarterlyViewState();
}

class _TopProductsQuarterlyViewState extends State<TopProductsQuarterlyView> {
  int _hoveredIndex = -1;

  @override
  void didUpdateWidget(covariant TopProductsQuarterlyView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedYear != widget.selectedYear ||
        oldWidget.selectedQuarter != widget.selectedQuarter ||
        oldWidget.sortAscending != widget.sortAscending) {
      _hoveredIndex = -1;
    }
  }

  void _setHoveredIndex(int index) {
    if (_hoveredIndex != index) {
      setState(() => _hoveredIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final cardBorder = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final cardBg = isDark ? AppColors.darkCard : Colors.white;

    final topItems = StatisticsService.calculateTopProductsByQuarter(
      quarterlyProducts: widget.quarterlyProducts,
      quarter: widget.selectedQuarter,
      limit: 5,
      ascending: widget.sortAscending,
    );

    final safeHoveredIndex =
        (_hoveredIndex >= 0 && _hoveredIndex < topItems.length) ? _hoveredIndex : -1;
    final totalTopRevenue =
        topItems.fold<double>(0.0, (sum, item) => sum + item.revenue);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Thanh chuyển Quý 1, 2, 3, 4 (AppToggleGroup Pill Style không viền bao ngoài)
        AppToggleGroup<int>(
          value: widget.selectedQuarter,
          isDark: isDark,
          items: [
            for (int q = 1; q <= 4; q++)
              AppToggleGroupItem<int>(
                key: ValueKey('top_products_quarter_btn_$q'),
                value: q,
                label: 'Quý $q',
                accentColor: AppColors.primary,
              ),
          ],
          onChanged: widget.onQuarterChanged,
        ),
        const SizedBox(height: AppTokens.space16),

        // Nội dung chính: Chia đôi màn hình (Bảng bên trái | Biểu đồ cột bên phải)
        SmoothLoadingWrapper(
          isLoading: widget.isLoading,
          hasData: widget.quarterlyProducts.isNotEmpty,
          initialMinHeight: 360,
          child: topItems.isEmpty
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cardBorder.withValues(alpha: 0.8)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bar_chart_rounded,
                        size: 44,
                        color: textSecondary.withValues(alpha: 0.55),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Chưa có doanh số sản phẩm trong Quý ${widget.selectedQuarter}/${widget.selectedYear}.',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Hãy chọn quý khác hoặc đổi năm thống kê ở góc trên bên phải.',
                        style: TextStyle(fontSize: 12.5, color: textSecondary),
                      ),
                    ],
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 960;

                    final tablePanel = _buildTopProductsTable(
                      items: topItems,
                      totalTopRevenue: totalTopRevenue,
                      hoveredIndex: safeHoveredIndex,
                      isDark: isDark,
                      textPrimary: textPrimary,
                      cardBorder: cardBorder,
                    );

                    final chartPanel = TopProductsQuarterlyBarChart(
                      items: topItems,
                      selectedYear: widget.selectedYear,
                      selectedQuarter: widget.selectedQuarter,
                      sortAscending: widget.sortAscending,
                      hoveredIndex: safeHoveredIndex,
                      onHoverChanged: _setHoveredIndex,
                      isDark: isDark,
                      cardBg: cardBg,
                      borderColor: cardBorder,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    );

                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 1, child: tablePanel),
                          const SizedBox(width: AppTokens.space16),
                          Expanded(flex: 1, child: chartPanel),
                        ],
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        tablePanel,
                        const SizedBox(height: AppTokens.space16),
                        chartPanel,
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildTopProductsTable({
    required List<TopQuarterlyProductItem> items,
    required double totalTopRevenue,
    required int hoveredIndex,
    required bool isDark,
    required Color textPrimary,
    required Color cardBorder,
  }) {
    final highlightBg = isDark
        ? AppColors.primary.withValues(alpha: 0.1)
        : AppColors.infoBg;
    final headerBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
    final footerBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
    final dividerColor = cardBorder.withValues(alpha: isDark ? 0.55 : 0.75);

    return DataTableContainer(
      isScrollableTable: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header bảng (đồng bộ chiều cao 46px & ký hiệu sort tăng/giảm như DataTable)
          Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: headerBg,
              border: Border(bottom: BorderSide(color: dividerColor, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Tên sản phẩm',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                      fontSize: 13,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () {
                    _setHoveredIndex(-1);
                    widget.onSortAscendingChanged(!widget.sortAscending);
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.sortAscending
                              ? Icons.arrow_upward_rounded
                              : Icons.arrow_downward_rounded,
                          size: 15,
                          color: textPrimary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Doanh số (Quý ${widget.selectedQuarter})',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 5 dòng dữ liệu: mỗi dòng có MouseRegion phủ kín 100% chiều ngang & chiều cao (không vùng chết, không giật)
          MouseRegion(
            onExit: (_) => _setHoveredIndex(-1),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(items.length, (idx) {
                final item = items[idx];
                final isHighlighted = hoveredIndex == idx;

                return MouseRegion(
                  key: ValueKey('top_product_row_${item.productCode}'),
                  hitTestBehavior: HitTestBehavior.opaque,
                  cursor: SystemMouseCursors.basic,
                  onEnter: (_) => _setHoveredIndex(idx),
                  child: Container(
                    height: 54,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: isHighlighted ? highlightBg : Colors.transparent,
                      border: Border(
                        bottom: BorderSide(color: dividerColor, width: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        // Đường nhấn mảnh cố định 3px (không làm xô lệch chữ khi hover)
                        Container(
                          width: 3,
                          height: 32,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: BoxDecoration(
                            color: isHighlighted
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                          child: Container(
                            width: 34,
                            height: 34,
                            color: isDark
                                ? const Color(0xFF1E293B)
                                : const Color(0xFFF1F5F9),
                            child: item.imageUrl.isNotEmpty
                                ? Image.network(
                                    item.imageUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.inventory_2_outlined,
                                      size: 16,
                                    ),
                                  )
                                : const Icon(
                                    Icons.inventory_2_outlined,
                                    size: 16,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.productName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isHighlighted
                                  ? AppColors.primary
                                  : textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          NumberDisplayFormatter.format(item.revenue),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isHighlighted
                                ? AppColors.primary
                                : textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),

          // Dòng tổng cộng Top 5
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            color: footerBg,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Tổng cộng: ',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                ),
                Text(
                  NumberDisplayFormatter.format(totalTopRevenue),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
