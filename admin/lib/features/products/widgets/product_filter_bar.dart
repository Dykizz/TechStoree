import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_filter_search_field.dart';

/// Thanh tìm kiếm & bộ lọc hợp nhất cho màn hình Quản lý sản phẩm.
class ProductFilterBar extends StatefulWidget {
  static const double _controlHeight = 40;

  final TextEditingController searchController;
  final List<String> categoriesList;
  final Map<String, int> categoryCounts;
  final String selectedCategory;
  final String selectedStatus;
  final String sortBy;
  final bool isAdvancedFilterOpen;
  final int advancedFilterCount;
  final bool hasActiveFilters;
  final bool isGridView;
  final bool isSearching;
  final bool isDark;
  final Color surfaceColor;
  final Color borderColor;
  final Color bgSubtle;
  final Color textPrimary;
  final Color textSecondary;

  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onSearchCleared;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onStatusChanged;
  final ValueChanged<String> onSortChanged;
  final VoidCallback onToggleAdvancedFilter;
  final VoidCallback onClearAllFilters;
  final ValueChanged<bool> onViewModeChanged;

  const ProductFilterBar({
    super.key,
    required this.searchController,
    required this.categoriesList,
    required this.categoryCounts,
    required this.selectedCategory,
    required this.selectedStatus,
    required this.sortBy,
    required this.isAdvancedFilterOpen,
    required this.advancedFilterCount,
    required this.hasActiveFilters,
    required this.isGridView,
    this.isSearching = false,
    required this.isDark,
    required this.surfaceColor,
    required this.borderColor,
    required this.bgSubtle,
    required this.textPrimary,
    required this.textSecondary,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
    required this.onSearchCleared,
    required this.onCategoryChanged,
    required this.onStatusChanged,
    required this.onSortChanged,
    required this.onToggleAdvancedFilter,
    required this.onClearAllFilters,
    required this.onViewModeChanged,
  });

  @override
  State<ProductFilterBar> createState() => _ProductFilterBarState();
}

class _ProductFilterBarState extends State<ProductFilterBar> {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: widget.surfaceColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: widget.borderColor),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 980) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 4, child: _buildSearchField()),
                const SizedBox(width: 8),
                Expanded(flex: 3, child: _buildCategoryDropdown()),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _buildStatusDropdown()),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _buildSortDropdown()),
                const SizedBox(width: 8),
                _buildAdvancedFilterButton(),
                if (widget.hasActiveFilters) ...[
                  const SizedBox(width: 8),
                  _buildClearFiltersButton(),
                ],
                const SizedBox(width: 8),
                _buildViewModeToggle(),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: _buildSearchField()),
                  const SizedBox(width: 8),
                  _buildAdvancedFilterButton(),
                  if (widget.hasActiveFilters) ...[
                    const SizedBox(width: 8),
                    _buildClearFiltersButton(),
                  ],
                  const SizedBox(width: 8),
                  _buildViewModeToggle(),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(flex: 3, child: _buildCategoryDropdown()),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: _buildStatusDropdown()),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: _buildSortDropdown()),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchField() {
    return AppFilterSearchField(
      controller: widget.searchController,
      hintText: 'Tìm tên sản phẩm, danh mục, SKU...',
      isSearching: widget.isSearching,
      height: ProductFilterBar._controlHeight,
      onChanged: widget.onSearchChanged,
      onSubmitted: widget.onSearchSubmitted,
      onCleared: widget.onSearchCleared,
    );
  }

  Widget _buildCategoryDropdown() {
    final effectiveCategory =
        widget.categoriesList.contains(widget.selectedCategory)
            ? widget.selectedCategory
            : 'Tất cả';

    return AppDropdown<String>(
      height: ProductFilterBar._controlHeight,
      value: effectiveCategory,
      items: widget.categoriesList.map((cat) {
        final count = widget.categoryCounts[cat] ?? 0;
        final label =
            cat == 'Tất cả' ? 'Tất cả danh mục ($count)' : '$cat ($count)';
        return DropdownMenuItem<String>(
          value: cat,
          child: Text(label, overflow: TextOverflow.ellipsis),
        );
      }).toList(),
      onChanged: (val) => widget.onCategoryChanged(val ?? 'Tất cả'),
    );
  }

  Widget _buildStatusDropdown() {
    return AppDropdown<String>(
      height: ProductFilterBar._controlHeight,
      value: widget.selectedStatus,
      items: const [
        DropdownMenuItem(value: 'Tất cả', child: Text('Tất cả trạng thái', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'active', child: Text('Đang kinh doanh', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'inactive', child: Text('Ngừng kinh doanh', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'in_stock', child: Text('Còn hàng (> 20)', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'low_stock', child: Text('Tồn kho thấp (11 - 20)', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'critical_stock', child: Text('Sắp hết (1 - 10)', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'out_of_stock', child: Text('Hết hàng (0)', overflow: TextOverflow.ellipsis)),
      ],
      onChanged: (val) => widget.onStatusChanged(val ?? 'Tất cả'),
    );
  }

  Widget _buildSortDropdown() {
    return AppDropdown<String>(
      height: ProductFilterBar._controlHeight,
      value: widget.sortBy,
      items: const [
        DropdownMenuItem(value: 'default', child: Text('Sắp xếp: Mặc định', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'stock_desc', child: Text('Tồn kho: Cao → Thấp', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'stock_asc', child: Text('Tồn kho: Thấp → Cao', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'price_asc', child: Text('Giá: Thấp → Cao', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'price_desc', child: Text('Giá: Cao → Thấp', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'name_asc', child: Text('Tên: A → Z', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'name_desc', child: Text('Tên: Z → A', overflow: TextOverflow.ellipsis)),
      ],
      onChanged: (val) => widget.onSortChanged(val ?? 'default'),
    );
  }

  Widget _buildAdvancedFilterButton() {
    final isHighlighted =
        widget.isAdvancedFilterOpen || widget.advancedFilterCount > 0;
    return SizedBox(
      height: ProductFilterBar._controlHeight,
      child: OutlinedButton(
        onPressed: widget.onToggleAdvancedFilter,
        style: OutlinedButton.styleFrom(
          backgroundColor: isHighlighted ? AppColors.primary : widget.bgSubtle,
          side: BorderSide(
            color: isHighlighted ? AppColors.primary : widget.borderColor,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.tune_rounded,
              size: 16,
              color: isHighlighted ? Colors.white : widget.textPrimary,
            ),
            const SizedBox(width: 6),
            Text(
              widget.advancedFilterCount > 0
                  ? 'Lọc (${widget.advancedFilterCount})'
                  : 'Bộ lọc',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isHighlighted ? Colors.white : widget.textPrimary,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              widget.isAdvancedFilterOpen
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: isHighlighted ? Colors.white : widget.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClearFiltersButton() {
    return Tooltip(
      message: 'Đặt lại toàn bộ bộ lọc',
      child: SizedBox(
        width: ProductFilterBar._controlHeight,
        height: ProductFilterBar._controlHeight,
        child: OutlinedButton(
          onPressed: widget.onClearAllFilters,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: AppColors.danger.withValues(alpha: 0.08),
            side: BorderSide(color: AppColors.danger.withValues(alpha: 0.35)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
          child: const Icon(
            Icons.filter_alt_off_rounded,
            size: 18,
            color: AppColors.danger,
          ),
        ),
      ),
    );
  }

  Widget _buildViewModeToggle() {
    return Container(
      height: ProductFilterBar._controlHeight,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: widget.bgSubtle,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: widget.borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildViewModeButton(
            icon: Icons.view_list_rounded,
            tooltip: 'Xem dạng bảng',
            selected: !widget.isGridView,
            onTap: () => widget.onViewModeChanged(false),
          ),
          const SizedBox(width: 2),
          _buildViewModeButton(
            icon: Icons.grid_view_rounded,
            tooltip: 'Xem dạng thẻ lưới',
            selected: widget.isGridView,
            onTap: () => widget.onViewModeChanged(true),
          ),
        ],
      ),
    );
  }

  Widget _buildViewModeButton({
    required IconData icon,
    required String tooltip,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          width: 36,
          height: double.infinity,
          decoration: BoxDecoration(
            color: selected
                ? (widget.isDark
                    ? AppColors.primary.withValues(alpha: 0.22)
                    : widget.surfaceColor)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
            boxShadow: selected && !widget.isDark
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Icon(
            icon,
            size: 18,
            color: selected ? AppColors.primary : widget.textSecondary,
          ),
        ),
      ),
    );
  }
}
