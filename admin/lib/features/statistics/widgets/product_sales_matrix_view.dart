import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/app_pagination.dart';
import '../../../core/widgets/app_toggle_group.dart';
import '../../../core/widgets/data_table_container.dart';
import '../../../core/widgets/scrollable_table_wrapper.dart';
import '../../../core/widgets/smooth_loading_wrapper.dart';
import '../models/statistics_models.dart';
import 'product_top5_chart_panel.dart';

class ProductSalesMatrixView extends StatefulWidget {
  final List<String> periodLabels;
  final String groupBy;
  final List<ProductQuarterlySalesMatrixRow> quarterlyProducts;
  final bool isLoading;

  const ProductSalesMatrixView({
    super.key,
    this.periodLabels = const ['Q1', 'Q2', 'Q3', 'Q4'],
    this.groupBy = 'quarter',
    required this.quarterlyProducts,
    this.isLoading = false,
  });

  @override
  State<ProductSalesMatrixView> createState() => _ProductSalesMatrixViewState();
}

class _ProductSalesMatrixViewState extends State<ProductSalesMatrixView> {
  int _sortColumnIndex = 5;
  bool _sortAscending = false;

  int _currentPage = 1;
  int _itemsPerPage = 10;

  int _topLimit = 0; // 0 = Tất cả, 5 = Top 5, 10 = Top 10
  String? _selectedProductName;

  @override
  void didUpdateWidget(covariant ProductSalesMatrixView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quarterlyProducts != widget.quarterlyProducts) {
      _currentPage = 1;
    }
  }

  void _onSort(int columnIndex, bool ascending) {
    setState(() {
      _sortColumnIndex = columnIndex;
      _sortAscending = ascending;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final cardBorder = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;

    final activeLabels = widget.periodLabels.isNotEmpty
        ? widget.periodLabels
        : const ['Quý 1', 'Quý 2', 'Quý 3', 'Quý 4'];
    final int activeLen = activeLabels.length;
    final int totalColIdx = activeLen + 1;
    final int safeSort = _sortColumnIndex.clamp(0, totalColIdx);

    List<double> productPeriodValues(ProductQuarterlySalesMatrixRow p) {
      if (p.periodValues.length == activeLen) {
        return p.periodValues;
      }
      return [p.q1, p.q2, p.q3, p.q4];
    }

    // Dữ liệu đã được BE lọc sẵn qua /api/statistics/products
    final List<ProductQuarterlySalesMatrixRow> filteredItems =
        List<ProductQuarterlySalesMatrixRow>.from(widget.quarterlyProducts);

    filteredItems.sort((a, b) {
      int cmp = 0;
      if (safeSort == 0) {
        cmp = a.productName.compareTo(b.productName);
      } else if (safeSort == totalColIdx) {
        cmp = a.total.compareTo(b.total);
      } else {
        final va = productPeriodValues(a);
        final vb = productPeriodValues(b);
        final idx = safeSort - 1;
        cmp = (idx < va.length ? va[idx] : 0.0).compareTo(idx < vb.length ? vb[idx] : 0.0);
      }
      return _sortAscending ? cmp : -cmp;
    });

    // Danh sách hiển thị ở bảng (Tất cả / Top 5 / Top 10)
    final List<ProductQuarterlySalesMatrixRow> tableItems = _topLimit > 0
        ? filteredItems.take(_topLimit).toList()
        : filteredItems;

    // Pagination
    final totalItems = tableItems.length;
    final totalPages = (totalItems / _itemsPerPage).ceil().clamp(1, 99999);
    final safePage = _currentPage.clamp(1, totalPages);
    final paginatedList = tableItems.skip((safePage - 1) * _itemsPerPage).take(_itemsPerPage).toList();

    final periodTotals = List<double>.filled(activeLen, 0.0);
    double grandTotalQ = 0;

    for (final p in tableItems) {
      final vals = productPeriodValues(p);
      for (int i = 0; i < activeLen; i++) {
        if (i < vals.length) periodTotals[i] += vals[i];
      }
      grandTotalQ += p.total;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Nội dung chính chia đôi 2 cột ngang (Bảng doanh số | Biểu đồ Top 5)
        SmoothLoadingWrapper(
          isLoading: widget.isLoading,
          hasData: widget.quarterlyProducts.isNotEmpty,
          initialMinHeight: 360,
          child: Builder(
            builder: (context) {
              final Widget leftTablePanel = filteredItems.isEmpty
                  ? Container(
                      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : AppColors.lightCard,
                        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                        border: Border.all(color: cardBorder),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.inventory_2_outlined, size: 40, color: textSecondary.withValues(alpha: 0.6)),
                            const SizedBox(height: 8),
                            Text('Không tìm thấy sản phẩm phù hợp.', style: TextStyle(color: textSecondary, fontSize: 13)),
                          ],
                        ),
                      ),
                    )
                  : DataTableContainer(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Thanh chuyển nhanh Tất cả SP / Top 5 ngay trên bảng trái
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                AppToggleGroup<int>(
                                  value: _topLimit,
                                  isDark: isDark,
                                  compact: true,
                                  items: [
                                    AppToggleGroupItem<int>(
                                      key: const ValueKey('product_matrix_scope_all'),
                                      value: 0,
                                      label: 'Tất cả',
                                      count: filteredItems.length,
                                      accentColor: AppColors.primary,
                                    ),
                                    AppToggleGroupItem<int>(
                                      key: const ValueKey('product_matrix_scope_top5'),
                                      value: 5,
                                      label: 'Top 5',
                                      count: filteredItems.length >= 5 ? 5 : filteredItems.length,
                                      accentColor: AppColors.primary,
                                    ),
                                    AppToggleGroupItem<int>(
                                      key: const ValueKey('product_matrix_scope_top10'),
                                      value: 10,
                                      label: 'Top 10',
                                      count: filteredItems.length >= 10 ? 10 : filteredItems.length,
                                      accentColor: AppColors.primary,
                                    ),
                                  ],
                                  onChanged: (val) => setState(() {
                                    _topLimit = val;
                                    _currentPage = 1;
                                  }),
                                ),
                                Text(
                                  'Chọn dòng để xem biểu đồ',
                                  style: TextStyle(fontSize: 11.5, color: textSecondary),
                                ),
                              ],
                            ),
                          ),
                          Divider(height: 1, color: cardBorder),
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
                              headingRowHeight: 44,
                              dataRowMinHeight: 52,
                              dataRowMaxHeight: 52,
                              columnSpacing: 18,
                              sortColumnIndex: safeSort,
                              sortAscending: _sortAscending,
                              headingRowColor: WidgetStateProperty.all(
                                isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                              ),
                              columns: [
                                DataColumn(label: Text('Sản phẩm', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)), onSort: _onSort),
                                ...activeLabels.map(
                                  (label) => DataColumn(
                                    numeric: true,
                                    label: Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)),
                                    onSort: _onSort,
                                  ),
                                ),
                                DataColumn(
                                  numeric: true,
                                  label: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(4)),
                                    child: Text('Tổng cộng', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12)),
                                  ),
                                  onSort: _onSort,
                                ),
                              ],
                              rows: [
                                ...paginatedList.map((item) {
                                  final String pName = item.productName;
                                  final String pSku = item.sku;
                                  final bool isRowSelected = _selectedProductName == pName;

                                  return DataRow(
                                    selected: isRowSelected,
                                    onSelectChanged: (_) {
                                      setState(() {
                                        _selectedProductName = isRowSelected ? null : pName;
                                      });
                                    },
                                    color: WidgetStateProperty.resolveWith<Color?>((states) {
                                      if (states.contains(WidgetState.pressed) || isRowSelected) {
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
                                      DataCell(
                                        SizedBox(
                                          width: 185,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                pName,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: isRowSelected ? AppColors.primary : textPrimary,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(pSku, style: TextStyle(fontSize: 10.5, color: textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
                                            ],
                                          ),
                                        ),
                                      ),
                                      ...productPeriodValues(item).map(
                                        (val) => DataCell(Text(NumberDisplayFormatter.format(val), style: TextStyle(fontSize: 12.5, color: textPrimary))),
                                      ),
                                      DataCell(Text(NumberDisplayFormatter.format(item.total), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                    ],
                                  );
                                }),

                                // Dòng Tổng cộng chân bảng
                                DataRow(
                                  color: WidgetStateProperty.all(
                                    isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                                  ),
                                  cells: [
                                    DataCell(Text('Tổng cộng (${tableItems.length} SP)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                    ...periodTotals.map(
                                      (val) => DataCell(Text(NumberDisplayFormatter.format(val), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                    ),
                                    DataCell(Text(NumberDisplayFormatter.format(grandTotalQ), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.primary))),
                                  ],
                                ),
                              ],
                              ),
                            ),
                          ),

                          // Phân trang (ẩn nếu đang xem Top 5 / Top 10)
                          if (_topLimit == 0)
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
                    );

              final Widget rightChartPanel = ProductTop5ChartPanel(
                periodLabels: activeLabels,
                groupBy: widget.groupBy,
                quarterlyRows: filteredItems,
                selectedProductName: _selectedProductName,
                onProductToggle: (name) => setState(() => _selectedProductName = name),
                isDark: isDark,
              );

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 11, child: leftTablePanel),
                  const SizedBox(width: AppTokens.space16),
                  Expanded(flex: 9, child: rightChartPanel),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
