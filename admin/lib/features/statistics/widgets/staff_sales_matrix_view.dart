import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/advanced_filter_widgets.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_pagination.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/data_table_container.dart';
import '../../../core/widgets/scrollable_table_wrapper.dart';
import '../../../core/widgets/smooth_loading_wrapper.dart';
import '../models/statistics_models.dart';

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
  String _targetPeriod = 'TOTAL'; // TOTAL, Q1, Q2, Q3, Q4

  // Đề xuất 4: Sắp xếp theo cột (Mặc định: Top doanh số cao nhất lên đầu)
  int _sortColumnIndex = 5; // Cột 5 là Tổng cộng (TC)
  bool _sortAscending = false; // false = Giảm dần

  // Phân trang & PageSize đồng nhất với toàn bộ hệ thống
  int _currentPage = 1;
  int _itemsPerPage = 10;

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
      _targetPeriod = 'TOTAL';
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

  int get _activeFilterCount {
    int count = 0;
    if (_searchQuery.isNotEmpty) count++;
    if (_hasAmountFilter) count++;
    return count;
  }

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

      // Lọc theo khoảng tiền Min - Max
      if (!isRangeInvalid && (minAmt != null || maxAmt != null)) {
        double val = s.total;
        if (_targetPeriod == 'Q1') val = s.q1;
        if (_targetPeriod == 'Q2') val = s.q2;
        if (_targetPeriod == 'Q3') val = s.q3;
        if (_targetPeriod == 'Q4') val = s.q4;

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

    // 3. Tính tổng lũy kế từ toàn bộ danh sách đã lọc
    double totalQ1 = 0;
    double totalQ2 = 0;
    double totalQ3 = 0;
    double totalQ4 = 0;
    for (final s in filtered) {
      totalQ1 += s.q1;
      totalQ2 += s.q2;
      totalQ3 += s.q3;
      totalQ4 += s.q4;
    }
    final grandTotal = totalQ1 + totalQ2 + totalQ3 + totalQ4;

    // 4. Phân trang dữ liệu (Pagination Slice)
    final totalItems = filtered.length;
    final totalPages = (totalItems / _itemsPerPage).ceil().clamp(1, 99999);
    final safePage = _currentPage.clamp(1, totalPages);
    final paginatedList = filtered.skip((safePage - 1) * _itemsPerPage).take(_itemsPerPage).toList();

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
          ],
        ),

        // Panel Lọc Nâng Cao (Collapsible mượt mà)
        CollapsibleFilterSection(
          isOpen: _isAdvancedFilterOpen,
          openPadding: const EdgeInsets.only(top: AppTokens.space12),
          child: AdvancedFilterContainer(
            title: 'Bộ lọc nâng cao',
            activeCount: _activeFilterCount,
            canReset: _hasActiveFilters,
            onReset: _resetFilters,
            onClose: () => setState(() => _isAdvancedFilterOpen = false),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final periodDropdown = AppDropdown<String>(
                      value: _targetPeriod,
                      labelText: 'Chỉ tiêu so sánh',
                      items: const [
                        DropdownMenuItem(value: 'TOTAL', child: Text('Cả năm')),
                        DropdownMenuItem(value: 'Q1', child: Text('Quý 1')),
                        DropdownMenuItem(value: 'Q2', child: Text('Quý 2')),
                        DropdownMenuItem(value: 'Q3', child: Text('Quý 3')),
                        DropdownMenuItem(value: 'Q4', child: Text('Quý 4')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _targetPeriod = val;
                            _currentPage = 1;
                          });
                        }
                      },
                    );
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

                    if (constraints.maxWidth >= 680) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: periodDropdown),
                          const SizedBox(width: 12),
                          Expanded(child: minField),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text('–', style: TextStyle(color: textSecondary, fontWeight: FontWeight.w600)),
                          ),
                          Expanded(child: maxField),
                        ],
                      );
                    }

                    return Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(width: constraints.maxWidth, child: periodDropdown),
                        Row(
                          children: [
                            Expanded(child: minField),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text('–', style: TextStyle(color: textSecondary, fontWeight: FontWeight.w600)),
                            ),
                            Expanded(child: maxField),
                          ],
                        ),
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

        // Bảng Ma trận Doanh số Nhân viên (Bảng b - Có Quick Sort & Phân trang AppPagination)
        SmoothLoadingWrapper(
          isLoading: widget.isLoading,
          hasData: widget.staffList.isNotEmpty,
          initialMinHeight: 360,
          child: filtered.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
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
                ScrollableTableWrapper(
                  child: DataTable(
                    showCheckboxColumn: false,
                    headingRowHeight: 46,
                    dataRowMinHeight: 54,
                    dataRowMaxHeight: 54,
                    columnSpacing: 28,
                    sortColumnIndex: _sortColumnIndex,
                    sortAscending: _sortAscending,
                    headingRowColor: WidgetStateProperty.all(
                      isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                    ),
                    columns: [
                      DataColumn(
                        label: Text('Nhân viên bán hàng', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13)),
                        onSort: _onSort,
                      ),
                      DataColumn(
                        numeric: true,
                        label: Text('Quý 1', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13)),
                        onSort: _onSort,
                      ),
                      DataColumn(
                        numeric: true,
                        label: Text('Quý 2', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13)),
                        onSort: _onSort,
                      ),
                      DataColumn(
                        numeric: true,
                        label: Text('Quý 3', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13)),
                        onSort: _onSort,
                      ),
                      DataColumn(
                        numeric: true,
                        label: Text('Quý 4', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13)),
                        onSort: _onSort,
                      ),
                      DataColumn(
                        numeric: true,
                        label: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                        return DataRow(
                          color: WidgetStateProperty.resolveWith<Color?>((states) {
                            if (states.contains(WidgetState.hovered)) {
                              return isDark ? const Color(0xFF1E293B).withValues(alpha: 0.5) : const Color(0xFFF1F5F9);
                            }
                            return null;
                          }),
                          cells: [
                            // Cột lồng ghép Tên nhân viên và Mã/Chức vụ bên dưới
                            DataCell(
                              SizedBox(
                                width: 260,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      s.staffName,
                                      style: TextStyle(
                                        color: textPrimary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Mã: ${s.staffCode}  •  ${s.roleTitle}',
                                      style: TextStyle(
                                        color: textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w400,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                NumberDisplayFormatter.format(s.q1),
                                style: TextStyle(fontSize: 13, color: textPrimary),
                              ),
                            ),
                            DataCell(
                              Text(
                                NumberDisplayFormatter.format(s.q2),
                                style: TextStyle(fontSize: 13, color: textPrimary),
                              ),
                            ),
                            DataCell(
                              Text(
                                NumberDisplayFormatter.format(s.q3),
                                style: TextStyle(fontSize: 13, color: textPrimary),
                              ),
                            ),
                            DataCell(
                              Text(
                                NumberDisplayFormatter.format(s.q4),
                                style: TextStyle(fontSize: 13, color: textPrimary),
                              ),
                            ),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: cardBorder, width: 0.8),
                                ),
                                child: Text(
                                  NumberDisplayFormatter.format(s.total),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                      // Dòng Tổng cộng (Grand Total Row - Expanded chống tràn)
                      DataRow(
                        color: WidgetStateProperty.all(
                          isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                        ),
                        cells: [
                          DataCell(
                            SizedBox(
                              width: 260,
                              child: Row(
                                children: [
                                  const Icon(Icons.functions_rounded, size: 18, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Tổng cộng',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: textPrimary,
                                        fontSize: 13,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              NumberDisplayFormatter.format(totalQ1),
                              style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13),
                            ),
                          ),
                          DataCell(
                            Text(
                              NumberDisplayFormatter.format(totalQ2),
                              style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13),
                            ),
                          ),
                          DataCell(
                            Text(
                              NumberDisplayFormatter.format(totalQ3),
                              style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13),
                            ),
                          ),
                          DataCell(
                            Text(
                              NumberDisplayFormatter.format(totalQ4),
                              style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13),
                            ),
                          ),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: AppColors.primary, width: 1),
                              ),
                              child: Text(
                                NumberDisplayFormatter.format(grandTotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Thanh phân trang AppPagination chuẩn hệ thống
                if (totalItems > 0)
                  AppPagination(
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
              ],
            ),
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
