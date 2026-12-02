import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/models/review.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/app_toggle_group.dart';

/// Thanh Toggle Group lọc trạng thái đánh giá kèm badge số lượng chính xác.
class ReviewStatusTabBar extends StatelessWidget {
  final ReviewStatistics? stats;
  final String selectedStatusTab;
  final ValueChanged<String> onTabSelected;

  const ReviewStatusTabBar({
    super.key,
    required this.stats,
    required this.selectedStatusTab,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final stats = this.stats;
    final int? allCount = stats?.totalReviews;
    // Backend ReviewStatistics đếm totalReviews và totalReplied gồm cả đánh giá đã ẩn,
    // trong khi tab Chờ phản hồi / Đã phản hồi lọc isHidden = false nên chỉ hiển thị số chính xác khi không có bài ẩn.
    final bool exactVisibleCounts = stats != null && stats.totalHidden == 0;
    final int? repliedCount = exactVisibleCounts ? stats.totalReplied : null;
    final int? pendingCount = exactVisibleCounts
        ? (stats.totalReviews - stats.totalReplied).clamp(0, stats.totalReviews)
        : null;
    final int? hiddenCount = stats?.totalHidden;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space12),
      child: AppToggleGroup<String>(
        value: selectedStatusTab,
        isDark: isDark,
        items: [
          AppToggleGroupItem<String>(
            value: 'all',
            label: 'Tất cả',
            count: allCount,
            accentColor: AppColors.primary,
          ),
          AppToggleGroupItem<String>(
            value: 'pending',
            label: 'Chờ phản hồi',
            count: pendingCount,
            accentColor: AppColors.warning,
          ),
          AppToggleGroupItem<String>(
            value: 'replied',
            label: 'Đã phản hồi',
            count: repliedCount,
            accentColor: AppColors.success,
          ),
          const AppToggleGroupItem<String>(
            value: 'negative',
            label: 'Đánh giá thấp (1-2★)',
            accentColor: AppColors.danger,
          ),
          AppToggleGroupItem<String>(
            value: 'hidden',
            label: 'Đã ẩn',
            count: hiddenCount,
            accentColor: textSecondary,
          ),
        ],
        onChanged: onTabSelected,
      ),
    );
  }
}
