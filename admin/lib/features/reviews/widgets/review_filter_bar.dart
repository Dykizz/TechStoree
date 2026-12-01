import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_filter_search_field.dart';
import '../../../core/widgets/filter_bar.dart';

/// Thanh tìm kiếm và bộ lọc số sao, ảnh đính kèm và sản phẩm đang lọc cho màn hình đánh giá.
class ReviewFilterBar extends StatelessWidget {
  final TextEditingController searchController;
  final double? selectedRating;
  final bool onlyWithImages;
  final int? filteredProductId;
  final String? filteredProductName;
  final bool hasActiveFilters;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onSearchSubmitted;
  final ValueChanged<double?> onRatingChanged;
  final ValueChanged<bool> onOnlyWithImagesChanged;
  final VoidCallback onClearProductFilter;
  final VoidCallback onResetFilters;

  const ReviewFilterBar({
    super.key,
    required this.searchController,
    required this.selectedRating,
    required this.onlyWithImages,
    required this.filteredProductId,
    required this.filteredProductName,
    this.hasActiveFilters = false,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSearchSubmitted,
    required this.onRatingChanged,
    required this.onOnlyWithImagesChanged,
    required this.onClearProductFilter,
    required this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final cardBorder = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FilterBar(
          showResetButton: hasActiveFilters,
          onResetFilters: onResetFilters,
          searchField: AppFilterSearchField(
            controller: searchController,
            hintText: 'Tìm theo tên khách, sản phẩm, nhận xét...',
            onChanged: onSearchChanged,
            onSubmitted: onSearchSubmitted,
            onCleared: onClearSearch,
          ),
          filters: [
            AppDropdown<double?>(
              height: 40,
              value: selectedRating,
              items: const [
                DropdownMenuItem(value: null, child: Text('Tất cả số sao', overflow: TextOverflow.ellipsis)),
                DropdownMenuItem(value: 5.0, child: Text('5 sao', overflow: TextOverflow.ellipsis)),
                DropdownMenuItem(value: 4.0, child: Text('4 sao', overflow: TextOverflow.ellipsis)),
                DropdownMenuItem(value: 3.0, child: Text('3 sao', overflow: TextOverflow.ellipsis)),
                DropdownMenuItem(value: 2.0, child: Text('2 sao', overflow: TextOverflow.ellipsis)),
                DropdownMenuItem(value: 1.0, child: Text('1 sao', overflow: TextOverflow.ellipsis)),
              ],
              onChanged: onRatingChanged,
            ),
            InkWell(
              onTap: () => onOnlyWithImagesChanged(!onlyWithImages),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: onlyWithImages
                      ? AppColors.primary.withValues(alpha: 0.12)
                      : cardBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: onlyWithImages ? AppColors.primary : cardBorder,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      onlyWithImages
                          ? Icons.check_circle_rounded
                          : Icons.image_outlined,
                      size: 16,
                      color: onlyWithImages ? AppColors.primary : textPrimary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Có ảnh đính kèm',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: onlyWithImages ? FontWeight.w600 : FontWeight.w500,
                          color: onlyWithImages ? AppColors.primary : textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        // Hiển thị Chip đang lọc theo sản phẩm cụ thể (nếu có)
        if (filteredProductId != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                const Text('Đang lọc đánh giá của: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                Flexible(
                  child: Chip(
                    label: Text(
                      filteredProductName ?? 'Sản phẩm #$filteredProductId',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    deleteIcon: const Icon(Icons.close, size: 14),
                    onDeleted: onClearProductFilter,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
