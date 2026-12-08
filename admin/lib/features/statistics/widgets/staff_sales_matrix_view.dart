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

class StaffSalesMatrixView extends StatefulWidget {
  final List<String> periodLabels;
  final String groupBy;
  final List<StaffSalesMatrixRow> staffList;
  final bool isLoading;

  const StaffSalesMatrixView({
    super.key,
    this.periodLabels = const ['Q1', 'Q2', 'Q3', 'Q4'],
    this.groupBy = 'quarter',
    required this.staffList,
    this.isLoading = false,
  });

  @override
  State<StaffSalesMatrixView> createState() => _StaffSalesMatrixViewState();
}

class _StaffSalesMatrixViewState extends State<StaffSalesMatrixView> {
  int _sortColumnIndex = 5;
  bool _sortAscending = false;

  int _currentPage = 1;
  int _itemsPerPage = 10;

  int _topLimit = 0; // 0 = Tất cả, 5 = Top 5, 10 = Top 10
  String? _selectedStaffName;

  @override
  void didUpdateWidget(covariant StaffSalesMatrixView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.staffList != widget.staffList) {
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

    // Dữ liệu đã được BE lọc sẵn qua /api/statistics/staff-sales
    final filtered = List<StaffSalesMatrixRow>.from(widget.staffList);

    final activeLabels = widget.periodLabels.isNotEmpty
        ? widget.periodLabels
        : const ['Quý 1', 'Quý 2', 'Quý 3', 'Quý 4'];
    final int totalColIndex = activeLabels.length + 1;
    final int safeSortCol = _sortColumnIndex.clamp(0, totalColIndex);

    List<double> staffValues(StaffSalesMatrixRow s) {
      if (s.periodValues.length == activeLabels.length) {
        return s.periodValues;
      }
      return [s.q1, s.q2, s.q3, s.q4];
    }

    // 2. Sắp xếp động theo cột được chọn
    filtered.sort((a, b) {
      int cmp = 0;
      if (safeSortCol == 0) {
        cmp = a.staffName.compareTo(b.staffName);
      } else if (safeSortCol == totalColIndex) {
        cmp = a.total.compareTo(b.total);
      } else {
        final av = staffValues(a);
        final bv = staffValues(b);
        final idx = safeSortCol - 1;
        final valA = idx < av.length ? av[idx] : 0.0;
        final valB = idx < bv.length ? bv[idx] : 0.0;
        cmp = valA.compareTo(valB);
      }
      return _sortAscending ? cmp : -cmp;
    });

    final List<StaffSalesMatrixRow> tableItems = _topLimit > 0
        ? filtered.take(_topLimit).toList()
        : filtered;

    // 3. Tính tổng lũy kế theo từng kỳ từ tập đang hiển thị ở bảng
    final periodTotals = List<double>.filled(activeLabels.length, 0.0);
    double grandTotal = 0;
    for (final s in tableItems) {
      final vals = staffValues(s);
      for (int i = 0; i < activeLabels.length; i++) {
        if (i < vals.length) periodTotals[i] += vals[i];
      }
      grandTotal += s.total;
    }

    // 4. Phân trang dữ liệu (Pagination Slice)
    final totalItems = tableItems.length;
    final totalPages = (totalItems / _itemsPerPage).ceil().clamp(1, 99999);
    final safePage = _currentPage.clamp(1, totalPages);
    final paginatedList = tableItems.skip((safePage - 1) * _itemsPerPage).take(_itemsPerPage).toList();

    final chartQuarterlyRows = filtered
        .map(
          (s) => ProductQuarterlySalesMatrixRow(
            productCode: s.staffCode,
            productName: s.staffName,
            sku: s.staffCode,
            categoryName: '',
            imageUrl: '',
            q1: s.q1,
            q2: s.q2,
            q3: s.q3,
            q4: s.q4,
            periodValues: staffValues(s),
          ),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Nội dung chính chia đôi 2 cột ngang (55% Bảng nhân viên | 45% Biểu đồ Top 5)
        SmoothLoadingWrapper(
          isLoading: widget.isLoading,
          hasData: widget.staffList.isNotEmpty,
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
                            Icon(Icons.person_search_outlined, size: 40, color: textSecondary.withValues(alpha: 0.6)),
                            const SizedBox(height: 8),
                            Text(
                              'Không tìm thấy nhân viên phù hợp với điều kiện tìm kiếm/lọc hiện tại.',
                              style: TextStyle(color: textSecondary, fontSize: 13),
                            ),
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
                              dataRowMinHeight: 52,
                              dataRowMaxHeight: 52,
                              columnSpacing: 18,
                              sortColumnIndex: safeSortCol,
                              sortAscending: _sortAscending,
                              headingRowColor: WidgetStateProperty.all(
                                isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                              ),
                              columns: [
                                DataColumn(
                                  label: Text('Nhân viên bán hàng', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)),
                                  onSort: _onSort,
                                ),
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
                                    decoration: BoxDecoration(
                                      color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text('Tổng cộng', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12)),
                                  ),
                                  onSort: _onSort,
                                ),
                              ],
                              rows: [
                                ...paginatedList.map((s) {
                                  final bool isRowSelected = _selectedStaffName == s.staffName;
                                  return DataRow(
                                    selected: isRowSelected,
                                    onSelectChanged: (_) {
                                      setState(() {
                                        _selectedStaffName = isRowSelected ? null : s.staffName;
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
                                        SizedBox(
                                          width: 190,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                s.staffName,
                                                style: TextStyle(
                                                  color: isRowSelected ? AppColors.primary : textPrimary,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 12.5,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Mã: ${s.staffCode}',
                                                style: TextStyle(
                                                  color: textSecondary,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w400,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      ...staffValues(s).map(
                                        (val) => DataCell(
                                          Text(
                                            NumberDisplayFormatter.format(val),
                                            style: TextStyle(fontSize: 12.5, color: textPrimary),
                                          ),
                                        ),
                                      ),
                                      DataCell(
                                        Text(
                                          NumberDisplayFormatter.format(s.total),
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12.5,
                                            color: textPrimary,
                                          ),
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
                                    DataCell(
                                      Text(
                                        'Tổng cộng (${tableItems.length} NV)',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: textPrimary,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ),
                                    ...periodTotals.map(
                                      (val) => DataCell(
                                        Text(
                                          NumberDisplayFormatter.format(val),
                                          style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        NumberDisplayFormatter.format(grandTotal),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (_topLimit == 0 && totalItems > 0)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: AppPagination(
                                currentPage: safePage,
                                totalPages: totalPages,
                                totalItems: totalItems,
                                itemsPerPage: _itemsPerPage,
                                itemsPerPageOptions: const [5, 10, 20, 50],
                                onPageChanged: (page) => setState(() => _currentPage = page),
                                onItemsPerPageChanged: (items) {
                                  setState(() {
                                    _itemsPerPage = items;
                                    _currentPage = 1;
                                  });
                                },
                              ),
                            ),
                        ],
                      ),
                    );

              final Widget rightChartPanel = ProductTop5ChartPanel(
                periodLabels: activeLabels,
                groupBy: widget.groupBy,
                quarterlyRows: chartQuarterlyRows,
                selectedProductName: _selectedStaffName,
                onProductToggle: (name) => setState(() => _selectedStaffName = name),
                isDark: isDark,
                entityLabel: 'nhân viên',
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
        const SizedBox(height: AppTokens.space16),
        // Chú thích phương pháp thống kê
        Text(
          '* Ghi chú: Dữ liệu được tính toán 100% từ Database thực tế. Doanh số ghi nhận theo nhân viên phụ trách/xác nhận đơn hàng. Đơn vị tiền tệ: VNĐ (đ). Click tiêu đề cột để sắp xếp nhanh.',
          style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: textSecondary),
        ),
      ],
    );
  }
}
