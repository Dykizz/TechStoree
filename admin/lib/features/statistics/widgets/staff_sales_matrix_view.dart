import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/advanced_filter_widgets.dart';
import '../../../core/widgets/app_pagination.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toggle_group.dart';
import '../../../core/widgets/data_table_container.dart';
import '../../../core/widgets/scrollable_table_wrapper.dart';
import '../../../core/widgets/smooth_loading_wrapper.dart';
import '../models/statistics_models.dart';
import 'product_top5_chart_panel.dart';

class StaffSalesMatrixView extends StatefulWidget {
  final int selectedYear;
  final List<StaffSalesMatrixRow> staffList;
  final bool isLoading;

  const StaffSalesMatrixView({
    super.key,
    required this.selectedYear,
    required this.staffList,
    this.isLoading = false,
  });

  @override
  State<StaffSalesMatrixView> createState() => _StaffSalesMatrixViewState();
}

class _StaffSalesMatrixViewState extends State<StaffSalesMatrixView> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _minAmountController = TextEditingController();
  final TextEditingController _maxAmountController = TextEditingController();

  String _searchQuery = '';
  bool _isAdvancedFilterOpen = false;

  // Đề xuất 4: Sắp xếp theo cột (Mặc định: Top doanh số cao nhất lên đầu)
  int _sortColumnIndex = 5; // Cột 5 là Tổng cộng (TC)
  bool _sortAscending = false; // false = Giảm dần

  // Phân trang & PageSize đồng nhất với toàn bộ hệ thống
  int _currentPage = 1;
  int _itemsPerPage = 10;

  bool _top5Only = false;
  String? _selectedStaffName;
  int _chartQuarterScope = 0; // 0 = 4 Quý, 1..4 = Q1..Q4

  @override
  void dispose() {
    _searchController.dispose();
    _minAmountController.dispose();
    _maxAmountController.dispose();
    super.dispose();
  }

  void _onSort(int columnIndex, bool ascending) {
    setState(() {
      _sortColumnIndex = columnIndex;
      _sortAscending = ascending;
    });
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _minAmountController.clear();
      _maxAmountController.clear();
      _searchQuery = '';
      _currentPage = 1;
    });
  }

  double? _parseAmount(String text) {
    final clean = text.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(clean);
  }

  bool get _hasAmountFilter =>
      _minAmountController.text.trim().isNotEmpty ||
      _maxAmountController.text.trim().isNotEmpty;

  bool get _hasActiveFilters => _searchQuery.isNotEmpty || _hasAmountFilter;

  int get _activeFilterCount => _hasAmountFilter ? 1 : 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final cardBorder = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;

    final minAmt = _parseAmount(_minAmountController.text);
    final maxAmt = _parseAmount(_maxAmountController.text);
    final isRangeInvalid = minAmt != null && maxAmt != null && minAmt > maxAmt;

    // 1. Lọc theo từ khóa tìm kiếm và khoảng tiền (Min - Max)
    final filtered = widget.staffList.where((s) {
      // Lọc từ khóa
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchSearch = s.staffName.toLowerCase().contains(q) || s.staffCode.toLowerCase().contains(q);
        if (!matchSearch) return false;
      }

      // Lọc theo khoảng tiền Min - Max (Tổng doanh số cả năm)
      if (!isRangeInvalid && (minAmt != null || maxAmt != null)) {
        final val = s.total;
        if (minAmt != null && val < minAmt) return false;
        if (maxAmt != null && val > maxAmt) return false;
      }

      return true;
    }).toList();

    // 2. Sắp xếp động theo cột được chọn (Đề xuất 4)
    filtered.sort((a, b) {
      int cmp = 0;
      switch (_sortColumnIndex) {
        case 0:
          cmp = a.staffName.compareTo(b.staffName);
          break;
        case 1:
          cmp = a.q1.compareTo(b.q1);
          break;
        case 2:
          cmp = a.q2.compareTo(b.q2);
          break;
        case 3:
          cmp = a.q3.compareTo(b.q3);
          break;
        case 4:
          cmp = a.q4.compareTo(b.q4);
          break;
        case 5:
        default:
          cmp = a.total.compareTo(b.total);
          break;
      }
      return _sortAscending ? cmp : -cmp;
    });

    final List<StaffSalesMatrixRow> tableItems = _top5Only
        ? filtered.take(5).toList()
        : filtered;

    // 3. Tính tổng lũy kế từ tập đang hiển thị ở bảng
    double totalQ1 = 0;
    double totalQ2 = 0;
    double totalQ3 = 0;
    double totalQ4 = 0;
    for (final s in tableItems) {
      totalQ1 += s.q1;
      totalQ2 += s.q2;
      totalQ3 += s.q3;
      totalQ4 += s.q4;
    }
    final grandTotal = totalQ1 + totalQ2 + totalQ3 + totalQ4;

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
            categoryName: s.roleTitle,
            imageUrl: '',
            q1: s.q1,
            q2: s.q2,
            q3: s.q3,
            q4: s.q4,
          ),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Toolbar ngữ cảnh của Tab 2 (Tìm kiếm & Nút mở Bộ lọc)
        Wrap(
          spacing: AppTokens.space16,
          runSpacing: AppTokens.space12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 320,
              height: 40,
              child: TextField(
                controller: _searchController,
                style: TextStyle(color: textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Tìm theo mã hoặc tên nhân viên...',
                  hintStyle: TextStyle(color: textSecondary, fontSize: 13),
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: textSecondary),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 16),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _currentPage = 1;
                            });
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFFFFFFF),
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
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
                  ),
                ),
                onChanged: (val) => setState(() {
                  _searchQuery = val;
                  _currentPage = 1;
                }),
              ),
            ),
            // Nút "Bộ lọc" (Pill Outline đồng bộ toàn hệ thống)
            FilterToggleButton(
              isOpen: _isAdvancedFilterOpen,
              activeCount: _activeFilterCount,
              onPressed: () {
                setState(() => _isAdvancedFilterOpen = !_isAdvancedFilterOpen);
              },
            ),
            if (_hasActiveFilters)
              FilterResetIconButton(onPressed: _resetFilters),
          ],
        ),

        // Panel Lọc Nâng Cao (Collapsible mượt mà)
        CollapsibleFilterSection(
          isOpen: _isAdvancedFilterOpen,
          openPadding: const EdgeInsets.only(top: AppTokens.space12),
          child: AdvancedFilterContainer(
            title: 'Bộ lọc nâng cao',
            activeCount: _activeFilterCount,
            canReset: _activeFilterCount > 0,
            onReset: _resetFilters,
            onClose: () => setState(() => _isAdvancedFilterOpen = false),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Builder(
                  builder: (context) {
                    Widget buildAmountPill({
                      required TextEditingController controller,
                      required String hintText,
                    }) {
                      return Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkBackground : AppColors.lightCard,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: isRangeInvalid ? AppColors.danger : cardBorder,
                            width: 1.1,
                          ),
                        ),
                        child: TextField(
                          controller: controller,
                          keyboardType: TextInputType.number,
                          inputFormatters: [CurrencyInputFormatter()],
                          textAlignVertical: TextAlignVertical.center,
                          style: TextStyle(color: textPrimary, fontSize: 13),
                          decoration: InputDecoration(
                            isCollapsed: true,
                            hintText: hintText,
                            hintStyle: TextStyle(color: textSecondary, fontSize: 12.5),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                          ),
                          onChanged: (_) => setState(() => _currentPage = 1),
                        ),
                      );
                    }

                    final minField = buildAmountPill(
                      controller: _minAmountController,
                      hintText: 'Từ mức (VNĐ)',
                    );
                    final maxField = buildAmountPill(
                      controller: _maxAmountController,
                      hintText: 'Đến mức (VNĐ)',
                    );

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: minField),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text('–', style: TextStyle(color: textSecondary, fontWeight: FontWeight.w600)),
                        ),
                        Expanded(child: maxField),
                      ],
                    );
                  },
                ),
                if (isRangeInvalid) ...[
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Icon(Icons.error_outline_rounded, size: 14, color: AppColors.danger),
                      SizedBox(width: 4),
                      Text(
                        'Từ mức không được lớn hơn đến mức',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.danger),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppTokens.space16),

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
                                AppToggleGroup<bool>(
                                  value: _top5Only,
                                  isDark: isDark,
                                  compact: true,
                                  items: [
                                    AppToggleGroupItem<bool>(
                                      value: false,
                                      label: 'Tất cả NV',
                                      count: filtered.length,
                                      accentColor: AppColors.primary,
                                    ),
                                    AppToggleGroupItem<bool>(
                                      value: true,
                                      label: 'Top 5',
                                      count: filtered.length >= 5 ? 5 : filtered.length,
                                      accentColor: AppColors.primary,
                                    ),
                                  ],
                                  onChanged: (val) => setState(() {
                                    _top5Only = val;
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
                              sortColumnIndex: _sortColumnIndex,
                              sortAscending: _sortAscending,
                              headingRowColor: WidgetStateProperty.all(
                                isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                              ),
                              columns: [
                                DataColumn(
                                  label: Text('Nhân viên bán hàng', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)),
                                  onSort: _onSort,
                                ),
                                DataColumn(
                                  numeric: true,
                                  label: Text('Quý 1', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)),
                                  onSort: _onSort,
                                ),
                                DataColumn(
                                  numeric: true,
                                  label: Text('Quý 2', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)),
                                  onSort: _onSort,
                                ),
                                DataColumn(
                                  numeric: true,
                                  label: Text('Quý 3', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)),
                                  onSort: _onSort,
                                ),
                                DataColumn(
                                  numeric: true,
                                  label: Text('Quý 4', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)),
                                  onSort: _onSort,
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
                                                'Mã: ${s.staffCode} • ${s.roleTitle}',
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
                                      DataCell(Text(NumberDisplayFormatter.format(s.q1), style: TextStyle(fontSize: 12.5, color: textPrimary))),
                                      DataCell(Text(NumberDisplayFormatter.format(s.q2), style: TextStyle(fontSize: 12.5, color: textPrimary))),
                                      DataCell(Text(NumberDisplayFormatter.format(s.q3), style: TextStyle(fontSize: 12.5, color: textPrimary))),
                                      DataCell(Text(NumberDisplayFormatter.format(s.q4), style: TextStyle(fontSize: 12.5, color: textPrimary))),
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
                                    DataCell(Text(NumberDisplayFormatter.format(totalQ1), style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5))),
                                    DataCell(Text(NumberDisplayFormatter.format(totalQ2), style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5))),
                                    DataCell(Text(NumberDisplayFormatter.format(totalQ3), style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5))),
                                    DataCell(Text(NumberDisplayFormatter.format(totalQ4), style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5))),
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
                          if (!_top5Only && totalItems > 0)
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
                isThreeYears: false,
                selectedYear: widget.selectedYear,
                threeYears: [widget.selectedYear - 2, widget.selectedYear - 1, widget.selectedYear],
                quarterlyRows: chartQuarterlyRows,
                threeYearRows: const [],
                selectedProductName: _selectedStaffName,
                selectedQuarterScope: _chartQuarterScope,
                onQuarterScopeChanged: (q) => setState(() => _chartQuarterScope = q),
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
