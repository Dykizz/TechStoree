import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/supplier.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/utils/date_preset_helper.dart';
import '../../../core/widgets/advanced_filter_widgets.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_filter_search_field.dart';

class PurchaseOrderFilterBar extends StatelessWidget {
  final TextEditingController searchController;
  final List<Supplier> suppliers;
  final int selectedSupplierId;
  final String selectedStatus;
  final String selectedDatePreset;
  final DateTimeRange? selectedDateRange;
  final bool hasActiveFilters;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onSearchCleared;
  final ValueChanged<int?> onSupplierChanged;
  final ValueChanged<String?> onStatusChanged;
  final ValueChanged<String?> onDatePresetChanged;
  final VoidCallback onPickDateRange;
  final VoidCallback onResetFilters;

  const PurchaseOrderFilterBar({
    super.key,
    required this.searchController,
    required this.suppliers,
    required this.selectedSupplierId,
    required this.selectedStatus,
    this.selectedDatePreset = 'ALL',
    this.selectedDateRange,
    this.hasActiveFilters = false,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
    required this.onSearchCleared,
    required this.onSupplierChanged,
    required this.onStatusChanged,
    required this.onDatePresetChanged,
    required this.onPickDateRange,
    required this.onResetFilters,
  });

  Widget _buildSearchField() {
    return AppFilterSearchField(
      controller: searchController,
      hintText: 'Tìm kiếm mã PO, nhà cung cấp, ghi chú...',
      onChanged: onSearchChanged,
      onSubmitted: onSearchSubmitted,
      onCleared: onSearchCleared,
    );
  }

  Widget _buildDateDropdown() {
    return AppDropdown<String>(
      height: 40,
      value: selectedDatePreset,
      items: DatePresetHelper.buildRecentRangeDropdownItems(
        selectedDateRange: selectedDateRange,
        selectedDatePreset: selectedDatePreset,
      ),
      onChanged: (val) {
        if (val == 'CUSTOM') {
          onPickDateRange();
        } else {
          onDatePresetChanged(val);
        }
      },
    );
  }

  Widget _buildSupplierDropdown() {
    return AppDropdown<int>(
      height: 40,
      value: selectedSupplierId,
      items: [
        const DropdownMenuItem(
          value: 0,
          child: Text('Tất cả nhà cung cấp', overflow: TextOverflow.ellipsis),
        ),
        ...suppliers.map((s) {
          final sId = int.tryParse(s.id) ?? 0;
          final label = s.isActive ? s.name : '${s.name} (Ngưng HT)';
          return DropdownMenuItem(
            value: sId,
            child: Text(label, overflow: TextOverflow.ellipsis),
          );
        }),
      ],
      onChanged: onSupplierChanged,
    );
  }

  Widget _buildStatusDropdown() {
    return AppDropdown<String>(
      height: 40,
      value: selectedStatus,
      items: const [
        DropdownMenuItem(
          value: 'Tất cả',
          child: Text('Tất cả trạng thái', overflow: TextOverflow.ellipsis),
        ),
        DropdownMenuItem(
          value: 'DRAFT',
          child: Text('Bản nháp', overflow: TextOverflow.ellipsis),
        ),
        DropdownMenuItem(
          value: 'COMPLETED',
          child: Text('Đã hoàn thành', overflow: TextOverflow.ellipsis),
        ),
      ],
      onChanged: onStatusChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final backgroundColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;

    final searchField = _buildSearchField();

    return Container(
      padding: const EdgeInsets.all(8),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 900) {
            return Row(
              children: [
                Expanded(flex: 3, child: searchField),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _buildDateDropdown()),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _buildSupplierDropdown()),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _buildStatusDropdown()),
                if (hasActiveFilters) ...[
                  const SizedBox(width: 8),
                  FilterResetIconButton(onPressed: onResetFilters),
                ],
              ],
            );
          }

          if (constraints.maxWidth >= 560) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(child: searchField),
                    if (hasActiveFilters) ...[
                      const SizedBox(width: 8),
                      FilterResetIconButton(onPressed: onResetFilters),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _buildDateDropdown()),
                    const SizedBox(width: 8),
                    Expanded(child: _buildSupplierDropdown()),
                    const SizedBox(width: 8),
                    Expanded(child: _buildStatusDropdown()),
                  ],
                ),
              ],
            );
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: searchField),
                  if (hasActiveFilters) ...[
                    const SizedBox(width: 8),
                    FilterResetIconButton(onPressed: onResetFilters),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              _buildDateDropdown(),
              const SizedBox(height: 8),
              _buildSupplierDropdown(),
              const SizedBox(height: 8),
              _buildStatusDropdown(),
            ],
          );
        },
      ),
    );
  }
}
