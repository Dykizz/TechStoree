import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/advanced_filter_widgets.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_pagination.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toggle_group.dart';
import '../../../core/widgets/data_table_container.dart';
import '../../../core/widgets/scrollable_table_wrapper.dart';
import '../../../core/widgets/smooth_loading_wrapper.dart';
import '../models/statistics_models.dart';
import 'product_top5_chart_panel.dart';

enum ProductMatrixMode { quarterly, threeYears }

class ProductSalesMatrixView extends StatefulWidget {
  final int selectedYear;
  final List<int> years;
  final List<ProductQuarterlySalesMatrixRow> quarterlyProducts;
  final List<ProductSalesMatrixRow> productList;
  final ValueChanged<List<int>> onPeriodChanged;
  final bool isLoading;

  const ProductSalesMatrixView({
    super.key,
    required this.selectedYear,
    required this.years,
    required this.quarterlyProducts,
    required this.productList,
    required this.onPeriodChanged,
    this.isLoading = false,
  });

  @override
  State<ProductSalesMatrixView> createState() => _ProductSalesMatrixViewState();
}

class _ProductSalesMatrixViewState extends State<ProductSalesMatrixView> {
  ProductMatrixMode _mode = ProductMatrixMode.quarterly;
  late String _selectedPeriodLabel;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _minAmountController = TextEditingController();
  final TextEditingController _maxAmountController = TextEditingController();

  String _searchQuery = '';
  bool _isAdvancedFilterOpen = false;
  String _selectedCategory = 'ALL';

  int _sortColumnIndex = 5;
  bool _sortAscending = false;

  int _currentPage = 1;
  int _itemsPerPage = 10;

  bool _top5Only = false;
  String? _selectedProductName;
  int _chartQuarterScope = 0; // 0 = 4 Quý, 1..4 = Q1..Q4

  @override
  void initState() {
    super.initState();
    _selectedPeriodLabel = _buildPeriodLabel(widget.years);
  }

  @override
  void didUpdateWidget(covariant ProductSalesMatrixView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.years != widget.years) {
      _selectedPeriodLabel = _buildPeriodLabel(widget.years);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _minAmountController.dispose();
    _maxAmountController.dispose();
    super.dispose();
  }

  String _buildPeriodLabel(List<int> years) {
    if (years.isEmpty) return '2024 - 2026';
    return '${years.first} - ${years.last}';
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
      _selectedCategory = 'ALL';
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

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty || _selectedCategory != 'ALL' || _hasAmountFilter;

  int get _activeFilterCount {
    int count = 0;
    if (_selectedCategory != 'ALL') count++;
    if (_hasAmountFilter) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final cardBorder = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final tabBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);

    final y1 = widget.years.isNotEmpty ? widget.years[0] : 2024;
    final y2 = widget.years.length > 1 ? widget.years[1] : 2025;
    final y3 = widget.years.length > 2 ? widget.years[2] : 2026;

    // Thu thập danh sách Loại sản phẩm duy nhất (Loại bỏ 100% trùng lặp giữa 2 danh sách)
    final Set<String> categorySet = {};
    for (final p in widget.quarterlyProducts) {
      final name = p.categoryName.trim();
      if (name.isNotEmpty && name != 'ALL') {
        categorySet.add(name);
      }
    }
    for (final p in widget.productList) {
      final name = p.categoryName.trim();
      if (name.isNotEmpty && name != 'ALL') {
        categorySet.add(name);
      }
    }
    final sortedCategories = categorySet.toList()..sort((a, b) => a.compareTo(b));
    final categories = ['ALL', ...sortedCategories];
    final effectiveCategory = categories.contains(_selectedCategory) ? _selectedCategory : 'ALL';
    final minAmt = _parseAmount(_minAmountController.text);
    final maxAmt = _parseAmount(_maxAmountController.text);
    final isRangeInvalid = minAmt != null && maxAmt != null && minAmt > maxAmt;

    // Filter logic depending on current Mode
    List<dynamic> filteredItems = [];

    if (_mode == ProductMatrixMode.quarterly) {
      filteredItems = widget.quarterlyProducts.where((p) {
        if (_searchQuery.trim().isNotEmpty) {
          final q = _searchQuery.toLowerCase();
          final match = p.productName.toLowerCase().contains(q) ||
              p.sku.toLowerCase().contains(q) ||
              p.productCode.toLowerCase().contains(q);
          if (!match) return false;
        }

        if (effectiveCategory != 'ALL' &&
            p.categoryName.trim().toLowerCase() != effectiveCategory.toLowerCase()) {
          return false;
        }

        if (!isRangeInvalid && (minAmt != null || maxAmt != null)) {
          final val = p.total;
          if (minAmt != null && val < minAmt) return false;
          if (maxAmt != null && val > maxAmt) return false;
        }
        return true;
      }).toList();

      // Sort quarterly
      filteredItems.sort((a, b) {
        final pA = a as ProductQuarterlySalesMatrixRow;
        final pB = b as ProductQuarterlySalesMatrixRow;
        int cmp = 0;
        switch (_sortColumnIndex) {
          case 0:
            cmp = pA.productName.compareTo(pB.productName);
            break;
          case 1:
            cmp = pA.q1.compareTo(pB.q1);
            break;
          case 2:
            cmp = pA.q2.compareTo(pB.q2);
            break;
          case 3:
            cmp = pA.q3.compareTo(pB.q3);
            break;
          case 4:
            cmp = pA.q4.compareTo(pB.q4);
            break;
          case 5:
          default:
            cmp = pA.total.compareTo(pB.total);
            break;
        }
        return _sortAscending ? cmp : -cmp;
      });
    } else {
      // 3-Year mode
      filteredItems = widget.productList.where((p) {
        if (_searchQuery.trim().isNotEmpty) {
          final q = _searchQuery.toLowerCase();
          final match = p.productName.toLowerCase().contains(q) ||
              p.sku.toLowerCase().contains(q) ||
              p.productCode.toLowerCase().contains(q);
          if (!match) return false;
        }

        if (effectiveCategory != 'ALL' &&
            p.categoryName.trim().toLowerCase() != effectiveCategory.toLowerCase()) {
          return false;
        }

        if (!isRangeInvalid && (minAmt != null || maxAmt != null)) {
          final val = p.total;
          if (minAmt != null && val < minAmt) return false;
          if (maxAmt != null && val > maxAmt) return false;
        }
        return true;
      }).toList();

      filteredItems.sort((a, b) {
        final pA = a as ProductSalesMatrixRow;
        final pB = b as ProductSalesMatrixRow;
        int cmp = 0;
        switch (_sortColumnIndex) {
          case 0:
            cmp = pA.productName.compareTo(pB.productName);
            break;
          case 1:
            cmp = pA.y2024.compareTo(pB.y2024);
            break;
          case 2:
            cmp = pA.y2025.compareTo(pB.y2025);
            break;
          case 3:
            cmp = pA.y2026.compareTo(pB.y2026);
            break;
          case 4:
          default:
            cmp = pA.total.compareTo(pB.total);
            break;
        }
        return _sortAscending ? cmp : -cmp;
      });
    }

    // Danh sách hiển thị ở bảng trái (Tất cả SP hoặc Top 5)
    final List<dynamic> tableItems = _top5Only
        ? filteredItems.take(5).toList()
        : filteredItems;

    // Pagination
    final totalItems = tableItems.length;
    final totalPages = (totalItems / _itemsPerPage).ceil().clamp(1, 99999);
    final safePage = _currentPage.clamp(1, totalPages);
    final paginatedList = tableItems.skip((safePage - 1) * _itemsPerPage).take(_itemsPerPage).toList();

    // Calculate Grand Totals (tính trên tập đang hiển thị ở bảng)
    double totalQ1 = 0, totalQ2 = 0, totalQ3 = 0, totalQ4 = 0, grandTotalQ = 0;
    double totalY1 = 0, totalY2 = 0, totalY3 = 0, grandTotal3Y = 0;

    if (_mode == ProductMatrixMode.quarterly) {
      for (final item in tableItems) {
        final p = item as ProductQuarterlySalesMatrixRow;
        totalQ1 += p.q1;
        totalQ2 += p.q2;
        totalQ3 += p.q3;
        totalQ4 += p.q4;
        grandTotalQ += p.total;
      }
    } else {
      for (final item in tableItems) {
        final p = item as ProductSalesMatrixRow;
        totalY1 += p.y2024;
        totalY2 += p.y2025;
        totalY3 += p.y2026;
        grandTotal3Y += p.total;
      }
    }

    final List<ProductQuarterlySalesMatrixRow> chartQuarterlyRows =
        _mode == ProductMatrixMode.quarterly
            ? filteredItems.cast<ProductQuarterlySalesMatrixRow>()
            : widget.quarterlyProducts;
    final List<ProductSalesMatrixRow> chartThreeYearRows =
        _mode == ProductMatrixMode.threeYears
            ? filteredItems.cast<ProductSalesMatrixRow>()
            : widget.productList;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Toolbar: Mode Toggle, Year/Period Dropdown, Search, Advanced Filter Button
        Wrap(
          spacing: AppTokens.space16,
          runSpacing: AppTokens.space12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // Mode Toggle (Theo Quý vs So sánh 3 năm — Pill Segmented Control)
            Container(
              height: 40,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: tabBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: cardBorder, width: 0.8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildToggleBtn('Theo 4 Quý (${widget.selectedYear})', ProductMatrixMode.quarterly, isDark, textPrimary, textSecondary),
                  _buildToggleBtn('So sánh 3 năm', ProductMatrixMode.threeYears, isDark, textPrimary, textSecondary),
                ],
              ),
            ),

            // Khi ở chế độ So sánh 3 năm, hiển thị Dropdown chọn giai đoạn so sánh
            if (_mode == ProductMatrixMode.threeYears)
              SizedBox(
                width: 180,
                child: AppDropdown<String>(
                  value: _selectedPeriodLabel,
                  labelText: 'Giai đoạn so sánh',
                  items: const [
                    DropdownMenuItem(value: '2024 - 2026', child: Text('Năm 2024 - 2026')),
                    DropdownMenuItem(value: '2023 - 2025', child: Text('Năm 2023 - 2025')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedPeriodLabel = val;
                        _currentPage = 1;
                      });
                      if (val == '2024 - 2026') {
                        widget.onPeriodChanged([2024, 2025, 2026]);
                      } else {
                        widget.onPeriodChanged([2023, 2024, 2025]);
                      }
                    }
                  },
                ),
              ),

            // Ô tìm kiếm sản phẩm
            SizedBox(
              width: 240,
              height: 40,
              child: TextField(
                controller: _searchController,
                style: TextStyle(color: textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Tìm theo tên, SKU...',
                  hintStyle: TextStyle(color: textSecondary.withValues(alpha: 0.7), fontSize: 13),
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: textSecondary),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 16),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _currentPage = 1;
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: cardBorder)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: cardBorder)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: AppColors.primary, width: 1.4)),
                ),
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val;
                    _currentPage = 1;
                  });
                },
              ),
            ),

            // Nút Bộ lọc (Pill Outline đồng bộ toàn hệ thống)
            FilterToggleButton(
              isOpen: _isAdvancedFilterOpen,
              activeCount: _activeFilterCount,
              onPressed: () => setState(() => _isAdvancedFilterOpen = !_isAdvancedFilterOpen),
            ),
            if (_hasActiveFilters)
              FilterResetIconButton(onPressed: _resetFilters),
          ],
        ),

        // Khối Bộ lọc (Collapsible mượt mà)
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
                LayoutBuilder(
                  builder: (context, constraints) {
                    final categoryDropdown = AppDropdown<String>(
                      value: effectiveCategory,
                      labelText: 'Loại sản phẩm',
                      items: categories.map((cat) {
                        return DropdownMenuItem<String>(
                          value: cat,
                          child: Text(cat == 'ALL' ? 'Tất cả loại sản phẩm' : cat),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedCategory = val;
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
                            hintStyle: TextStyle(fontSize: 12.5, color: textSecondary),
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
                          Expanded(child: categoryDropdown),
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
                        SizedBox(width: constraints.maxWidth, child: categoryDropdown),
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

        // Nội dung chính chia đôi 2 cột ngang (55% Bảng doanh số | 45% Biểu đồ Top 5)
        SmoothLoadingWrapper(
          isLoading: widget.isLoading,
          hasData: widget.quarterlyProducts.isNotEmpty || widget.productList.isNotEmpty,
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
                                AppToggleGroup<bool>(
                                  value: _top5Only,
                                  isDark: isDark,
                                  compact: true,
                                  items: [
                                    AppToggleGroupItem<bool>(
                                      key: const ValueKey('product_matrix_scope_all'),
                                      value: false,
                                      label: 'Tất cả SP',
                                      count: filteredItems.length,
                                      accentColor: AppColors.primary,
                                    ),
                                    AppToggleGroupItem<bool>(
                                      key: const ValueKey('product_matrix_scope_top5'),
                                      value: true,
                                      label: 'Top 5',
                                      count: filteredItems.length >= 5 ? 5 : filteredItems.length,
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
                              sortColumnIndex: _sortColumnIndex,
                              sortAscending: _sortAscending,
                              headingRowColor: WidgetStateProperty.all(
                                isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                              ),
                              columns: _mode == ProductMatrixMode.quarterly
                                  ? [
                                      DataColumn(label: Text('Sản phẩm', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)), onSort: _onSort),
                                      DataColumn(numeric: true, label: Text('Quý 1', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)), onSort: _onSort),
                                      DataColumn(numeric: true, label: Text('Quý 2', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)), onSort: _onSort),
                                      DataColumn(numeric: true, label: Text('Quý 3', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)), onSort: _onSort),
                                      DataColumn(numeric: true, label: Text('Quý 4', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)), onSort: _onSort),
                                      DataColumn(
                                        numeric: true,
                                        label: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(4)),
                                          child: Text('Tổng cộng', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12)),
                                        ),
                                        onSort: _onSort,
                                      ),
                                    ]
                                  : [
                                      DataColumn(label: Text('Sản phẩm', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)), onSort: _onSort),
                                      DataColumn(numeric: true, label: Text('Năm $y1', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)), onSort: _onSort),
                                      DataColumn(numeric: true, label: Text('Năm $y2', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)), onSort: _onSort),
                                      DataColumn(numeric: true, label: Text('Năm $y3', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12.5)), onSort: _onSort),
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
                                  final isQuarterly = _mode == ProductMatrixMode.quarterly;
                                  final String pName = isQuarterly ? (item as ProductQuarterlySalesMatrixRow).productName : (item as ProductSalesMatrixRow).productName;
                                  final String pSku = isQuarterly ? (item as ProductQuarterlySalesMatrixRow).sku : (item as ProductSalesMatrixRow).sku;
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
                                    cells: isQuarterly
                                        ? [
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
                                            DataCell(Text(NumberDisplayFormatter.format((item as ProductQuarterlySalesMatrixRow).q1), style: TextStyle(fontSize: 12.5, color: textPrimary))),
                                            DataCell(Text(NumberDisplayFormatter.format(item.q2), style: TextStyle(fontSize: 12.5, color: textPrimary))),
                                            DataCell(Text(NumberDisplayFormatter.format(item.q3), style: TextStyle(fontSize: 12.5, color: textPrimary))),
                                            DataCell(Text(NumberDisplayFormatter.format(item.q4), style: TextStyle(fontSize: 12.5, color: textPrimary))),
                                            DataCell(Text(NumberDisplayFormatter.format(item.total), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                          ]
                                        : [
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
                                            DataCell(Text(NumberDisplayFormatter.format((item as ProductSalesMatrixRow).y2024), style: TextStyle(fontSize: 12.5, color: textPrimary))),
                                            DataCell(Text(NumberDisplayFormatter.format(item.y2025), style: TextStyle(fontSize: 12.5, color: textPrimary))),
                                            DataCell(Text(NumberDisplayFormatter.format(item.y2026), style: TextStyle(fontSize: 12.5, color: textPrimary))),
                                            DataCell(Text(NumberDisplayFormatter.format(item.total), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                          ],
                                  );
                                }),

                                // Dòng Tổng cộng chân bảng
                                DataRow(
                                  color: WidgetStateProperty.all(
                                    isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                                  ),
                                  cells: _mode == ProductMatrixMode.quarterly
                                      ? [
                                          DataCell(Text('Tổng cộng (${tableItems.length} SP)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                          DataCell(Text(NumberDisplayFormatter.format(totalQ1), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                          DataCell(Text(NumberDisplayFormatter.format(totalQ2), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                          DataCell(Text(NumberDisplayFormatter.format(totalQ3), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                          DataCell(Text(NumberDisplayFormatter.format(totalQ4), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                          DataCell(Text(NumberDisplayFormatter.format(grandTotalQ), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.primary))),
                                        ]
                                      : [
                                          DataCell(Text('Tổng cộng (${tableItems.length} SP)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                          DataCell(Text(NumberDisplayFormatter.format(totalY1), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                          DataCell(Text(NumberDisplayFormatter.format(totalY2), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                          DataCell(Text(NumberDisplayFormatter.format(totalY3), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary))),
                                          DataCell(Text(NumberDisplayFormatter.format(grandTotal3Y), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.primary))),
                                        ],
                                ),
                              ],
                              ),
                            ),
                          ),

                          // Phân trang (ẩn nếu đang xem Top 5)
                          if (!_top5Only)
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
                isThreeYears: _mode == ProductMatrixMode.threeYears,
                selectedYear: widget.selectedYear,
                threeYears: widget.years,
                quarterlyRows: chartQuarterlyRows,
                threeYearRows: chartThreeYearRows,
                selectedProductName: _selectedProductName,
                selectedQuarterScope: _chartQuarterScope,
                onQuarterScopeChanged: (q) => setState(() => _chartQuarterScope = q),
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

  Widget _buildToggleBtn(String label, ProductMatrixMode mode, bool isDark, Color textPrimary, Color textSecondary) {
    final isSelected = _mode == mode;
    return InkWell(
      onTap: () {
        setState(() {
          _mode = mode;
          _sortColumnIndex = mode == ProductMatrixMode.quarterly ? 5 : 4;
          _sortAscending = false;
          _currentPage = 1;
        });
      },
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? (isDark ? const Color(0xFF0F172A) : Colors.white) : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: isSelected
              ? [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 4, offset: const Offset(0, 1)),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? AppColors.primary : textSecondary,
          ),
        ),
      ),
    );
  }
}
