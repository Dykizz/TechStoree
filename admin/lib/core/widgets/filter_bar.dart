import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../providers/theme_provider.dart';
import 'advanced_filter_widgets.dart';

class FilterBar extends StatelessWidget {
  final Widget searchField;
  final List<Widget> filters;
  final Widget? secondaryRow;
  final bool showResetButton;
  final VoidCallback? onResetFilters;

  const FilterBar({
    super.key,
    required this.searchField,
    this.filters = const [],
    this.secondaryRow,
    this.showResetButton = false,
    this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final backgroundColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;

    return Container(
      padding: const EdgeInsets.all(8),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final realFilters = filters.where((f) => f is! SizedBox).toList();
              final hasReset = showResetButton && onResetFilters != null;

              if (constraints.maxWidth < 800) {
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Row(
                      children: [
                        Expanded(child: searchField),
                        if (hasReset) ...[
                          const SizedBox(width: 8),
                          FilterResetIconButton(onPressed: onResetFilters!),
                        ],
                      ],
                    ),
                    for (final filter in realFilters)
                      SizedBox(
                        width: constraints.maxWidth > 500
                            ? (constraints.maxWidth / 2) - 4
                            : constraints.maxWidth,
                        child: filter,
                      ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(flex: 3, child: searchField),
                  for (final filter in realFilters) ...[
                    const SizedBox(width: 8),
                    Expanded(flex: 2, child: filter),
                  ],
                  if (hasReset) ...[
                    const SizedBox(width: 8),
                    FilterResetIconButton(onPressed: onResetFilters!),
                  ],
                ],
              );
            },
          ),
          if (secondaryRow != null) ...[
            const SizedBox(height: 8),
            secondaryRow!,
          ],
        ],
      ),
    );
  }
}
