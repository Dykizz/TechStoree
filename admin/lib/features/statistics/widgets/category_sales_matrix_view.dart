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

class CategorySalesMatrixView extends StatefulWidget {
  final List<String> periodLabels;
  final String groupBy;
  final List<CategorySalesMatrixRow> categoryList;
  final bool isLoading;

  const CategorySalesMatrixView({
    super.key,
    this.periodLabels = const ['Q1', 'Q2', 'Q3', 'Q4'],
    this.groupBy = 'quarter',
    required this.categoryList,
    this.isLoading = false,
  });

  @override
  State<CategorySalesMatrixView> createState() => _CategorySalesMatrixViewState();
}

class _CategorySalesMatrixViewState extends State<CategorySalesMatrixView> {
  int _sortColumnIndex = 5;
  bool _sortAscending = false;

  int _currentPage = 1;
  int _itemsPerPage = 10;

  int _topLimit = 0; // 0 = Tất cả, 5 = Top 5, 10 = Top 10
  String? _selectedCategoryName;

  @override
  void didUpdateWidget(covariant CategorySalesMatrixView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.categoryList != widget.categoryList) {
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

    // Dữ liệu đã được BE lọc sẵn qua /api/statistics/categories
    final filtered = List<CategorySalesMatrixRow>.from(widget.categoryList);

    final activeLabels = widget.periodLabels.isNotEmpty
        ? widget.periodLabels
        : const ['Quý 1', 'Quý 2', 'Quý 3', 'Quý 4'];
    final int totalColIdx = activeLabels.length + 1;
    final int safeSort = _sortColumnIndex.clamp(0, totalColIdx);

    List<double> categoryPeriodValues(CategorySalesMatrixRow c) {
      if (c.periodValues.length == activeLabels.length) {
        return c.periodValues;
      }
      return [c.q1, c.q2, c.q3, c.q4];
    }

    filtered.sort((a, b) {
      int cmp = 0;
      if (safeSort == 0) {
        cmp = a.categoryName.compareTo(b.categoryName);
      } else if (safeSort == totalColIdx) {
        cmp = a.periodTotal.compareTo(b.periodTotal);
      } else {
        final va = categoryPeriodValues(a);
        final vb = categoryPeriodValues(b);
        final idx = safeSort - 1;
        cmp = (idx < va.length ? va[idx] : 0.0).compareTo(idx < vb.length ? vb[idx] : 0.0);
      }
      return _sortAscending ? cmp : -cmp;
    });

    final List<CategorySalesMatrixRow> tableItems = _topLimit > 0
        ? filtered.take(_topLimit).toList()
        : filtered;

    // Pagination
    final totalItems = tableItems.length;
    final totalPages = (totalItems / _itemsPerPage).ceil().clamp(1, 99999);
    final safePage = _currentPage.clamp(1, totalPages);
    final paginatedList = tableItems.skip((safePage - 1) * _itemsPerPage).take(_itemsPerPage).toList();

    // Summary totals
    final periodTotals = List<double>.filled(activeLabels.length, 0.0);
    double grandTotalQ = 0;
    for (final c in tableItems) {
      final vals = categoryPeriodValues(c);
      for (int i = 0; i < activeLabels.length; i++) {
        if (i < vals.length) periodTotals[i] += vals[i];
      }
      grandTotalQ += c.periodTotal;
    }

    final chartQuarterlyRows = filtered
        .map(
          (c) => ProductQuarterlySalesMatrixRow(
            productCode: c.categoryCode,
            productName: c.categoryName,
            sku: c.categoryCode,
            categoryName: c.categoryName,
            imageUrl: '',
            q1: c.q1,
            q2: c.q2,
            q3: c.q3,
            q4: c.q4,
            periodValues: categoryPeriodValues(c),
          ),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Nội dung chính chia đôi 2 cột ngang (Bảng loại SP | Biểu đồ Top 5)
        SmoothLoadingWrapper(
          isLoading: widget.isLoading,
          hasData: widget.categoryList.isNotEmpty,
          initialMinHeight: 360,
          child: Builder(
            builder: (context) {
              final Widget leftTablePanel = filtered.isEmpty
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
                            Icon(Icons.category_outlined, size: 40, color: textSecondary.withValues(alpha: 0.6)),
                            const SizedBox(height: 8),
                            Text('Không tìm thấy loại sản phẩm phù hợp.', style: TextStyle(color: textSecondary, fontSize: 13)),
                          ],
                        ),
                      ),
                    )
                  : DataTableContainer(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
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
                                      value: 0,
                                      label: 'Tất cả',
                                      count: filtered.length,
                                      accentColor: AppColors.primary,
                                    ),
                                    AppToggleGroupItem<int>(
                                      value: 5,
                                      label: 'Top 5',
                                      count: filtered.length >= 5 ? 5 : filtered.length,
                                      accentColor: AppColors.primary,
                                    ),
                                    AppToggleGroupItem<int>(
                                      value: 10,
                                      label: 'Top 10',
                                      count: filtered.length >= 10 ? 10 : filtered.length,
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
                            child: DataTable(
                              showCheckboxColumn: false,
                              headingRowHeight: 44,
                              dataRowMinHeight: 50,
                              dataRowMaxHeight: 50,
                              columnSpacing: 18,
                              sortColumnIndex: safeSort,
                              sortAscending: _sortAscending,
                              headingRowColor: WidgetStateProperty.all(
                                isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                              ),
                              columns: [
                                DataColumn(label: Text('Tên loại sản phẩm', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)), onSort: _onSort),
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
                                ...paginatedList.map((cat) {
                                  final bool isRowSelected = _selectedCategoryName == cat.categoryName;
                                  return DataRow(
                                    selected: isRowSelected,
                                    onSelectChanged: (_) {
                                      setState(() {
                                        _selectedCategoryName = isRowSelected ? null : cat.categoryName;
                                      });
                                    },
                                    color: WidgetStateProperty.resolveWith<Color?>((states) {
                                      if (states.contains(WidgetState.pressed) || isRowSelected) {
                                        return isDark
                                            ? AppColors.primary.withValues(alpha: 0.22)
                                            : const Color(0xFFDBEAFE);
                                      }
                                      if (states.contains(WidgetState.hovered)) {
                                        return isDark ? const Color(0xFF1E293B).withValues(alpha: 0.5) : const Color(0xFFF1F5F9);
                                      }
                                      return null;
                                    }),
                                    cells: [
                                      DataCell(
                                        Text(
                                          cat.categoryName,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: isRowSelected ? AppColors.primary : textPrimary,
                                          ),
                                        ),
                                      ),
                                      ...categoryPeriodValues(cat).map(
                                        (val) => DataCell(Text(NumberDisplayFormatter.format(val), style: TextStyle(fontSize: 12.5, color: textPrimary))),
                                      ),
                                      DataCell(
                                        Text(
                                          NumberDisplayFormatter.format(cat.periodTotal),
                                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary),
                                        ),
                                      ),
                                    ],
                                  );
                                }),

                                // Dòng Tổng cộng chân bảng
                                DataRow(
                                  color: WidgetStateProperty.all(
                                    isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                                  ),
                                  cells: [
                                    DataCell(Text('Tổng cộng (${tableItems.length} loại)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                    ...periodTotals.map(
                                      (val) => DataCell(Text(NumberDisplayFormatter.format(val), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                    ),
                                    DataCell(Text(NumberDisplayFormatter.format(grandTotalQ), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.primary))),
                                  ],
                                ),
                              ],
                            ),
                          ),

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
                quarterlyRows: chartQuarterlyRows,
                selectedProductName: _selectedCategoryName,
                onProductToggle: (name) => setState(() => _selectedCategoryName = name),
                isDark: isDark,
                entityLabel: 'loại sản phẩm',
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
