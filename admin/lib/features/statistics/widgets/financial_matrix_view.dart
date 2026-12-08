import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/widgets/data_table_container.dart';
import '../../../core/widgets/smooth_loading_wrapper.dart';
import '../models/statistics_models.dart';
import 'financial_performance_chart.dart';

class FinancialMatrixView extends StatelessWidget {
  final int fromYear;
  final int toYear;
  final String groupBy;
  final List<String> periodLabels;
  final List<FinancialMatrixRow> rows;
  final bool isLoading;

  const FinancialMatrixView({
    super.key,
    required this.fromYear,
    required this.toYear,
    this.groupBy = 'quarter',
    this.periodLabels = const ['Q1', 'Q2', 'Q3', 'Q4'],
    required this.rows,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final cardBorder = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final cardBg = isDark ? AppColors.darkCard : Colors.white;

    final revRow = rows.firstWhere(
      (r) => r.metricType == FinancialMetricType.revenue,
      orElse: () => const FinancialMatrixRow(
        metricType: FinancialMetricType.revenue,
        q1: 0,
        q2: 0,
        q3: 0,
        q4: 0,
      ),
    );
    final profitRow = rows.firstWhere(
      (r) => r.metricType == FinancialMetricType.grossProfit || r.isProfit,
      orElse: () => const FinancialMatrixRow(
        metricType: FinancialMetricType.grossProfit,
        q1: 0,
        q2: 0,
        q3: 0,
        q4: 0,
        isProfit: true,
      ),
    );

    final activeLabels = periodLabels.isNotEmpty
        ? periodLabels
        : const ['Quý 1', 'Quý 2', 'Quý 3', 'Quý 4'];

    List<double> rowValues(FinancialMatrixRow r) {
      if (r.periodValues.length == activeLabels.length) {
        return r.periodValues;
      }
      return [r.q1, r.q2, r.q3, r.q4];
    }

    final revValues = rowValues(revRow);
    final profitValues = rowValues(profitRow);
    final totalRev = revRow.total;
    final netProfit = profitRow.total;
    final marginTotal = totalRev > 0 ? (netProfit / totalRev) * 100 : 0.0;

    final Widget leftTablePanel = DataTableContainer(
      isScrollableTable: true,
      child: DataTable(
            showCheckboxColumn: false,
            headingRowHeight: 46,
            dataRowMinHeight: 52,
            dataRowMaxHeight: 52,
            columnSpacing: 28,
            headingRowColor: WidgetStateProperty.all(
              isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
            ),
            columns: [
              DataColumn(
                label: Text(
                  fromYear == toYear
                      ? 'Chỉ tiêu tài chính (Năm $toYear)'
                      : 'Chỉ tiêu tài chính ($fromYear – $toYear)',
                  style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13),
                ),
              ),
              ...activeLabels.map(
                (label) => DataColumn(
                  numeric: true,
                  label: Text(
                    label,
                    style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13),
                  ),
                ),
              ),
              DataColumn(
                numeric: true,
                label: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Tổng cộng',
                    style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 12),
                  ),
                ),
              ),
            ],
            rows: [
              ...rows.map((row) {
                final isProfit = row.metricType == FinancialMetricType.grossProfit || row.isProfit;
                final isPositive = row.total >= 0;
                final profitColor = isProfit
                    ? (isPositive ? const Color(0xFF15803D) : const Color(0xFFB91C1C))
                    : textPrimary;

                final subtitleText = row.metricType.description;

                final rowBg = isProfit
                    ? (isDark
                        ? (isPositive
                            ? const Color(0xFF0F2E1E).withValues(alpha: 0.5)
                            : const Color(0xFF3B1219).withValues(alpha: 0.5))
                        : (isPositive
                            ? const Color(0xFFF0FDF4)
                            : const Color(0xFFFEF2F2)))
                    : null;

                return DataRow(
                  color: WidgetStateProperty.resolveWith<Color?>((states) {
                    if (states.contains(WidgetState.hovered)) {
                      return isDark ? const Color(0xFF1E293B).withValues(alpha: 0.5) : const Color(0xFFF1F5F9);
                    }
                    return rowBg;
                  }),
                  cells: [
                    DataCell(
                      SizedBox(
                        width: 260,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              row.metricName,
                              style: TextStyle(
                                fontWeight: isProfit ? FontWeight.bold : FontWeight.w600,
                                color: isProfit ? profitColor : textPrimary,
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitleText,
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
                    ...rowValues(row).map(
                      (val) => DataCell(
                        Text(
                          NumberDisplayFormatter.format(val),
                          style: TextStyle(
                            fontWeight: isProfit ? FontWeight.bold : FontWeight.normal,
                            color: profitColor,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isProfit
                              ? (isDark
                                  ? (isPositive ? const Color(0xFF0F2E1E) : const Color(0xFF3B1219))
                                  : (isPositive ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2)))
                              : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isProfit
                                ? (isPositive ? const Color(0xFF15803D) : const Color(0xFFB91C1C))
                                : cardBorder,
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          NumberDisplayFormatter.format(row.total),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isProfit ? profitColor : textPrimary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),

              // Dòng phụ trợ: Tỷ suất lợi nhuận (%)
              DataRow(
                color: WidgetStateProperty.all(
                  isDark ? const Color(0xFF1E293B).withValues(alpha: 0.3) : const Color(0xFFF8FAFC),
                ),
                cells: [
                  DataCell(
                    SizedBox(
                      width: 260,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Tỷ suất lợi nhuận gộp (%)',
                            style: TextStyle(fontWeight: FontWeight.w600, color: textPrimary, fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Biên lãi gộp (Lợi nhuận gộp / Doanh thu)',
                            style: TextStyle(color: textSecondary, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ...List.generate(activeLabels.length, (i) {
                    final rv = i < revValues.length ? revValues[i] : 0.0;
                    final pv = i < profitValues.length ? profitValues[i] : 0.0;
                    final m = rv > 0 ? (pv / rv) * 100 : 0.0;
                    return DataCell(
                      Text(
                        '${m.toStringAsFixed(1)}%',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: textSecondary),
                      ),
                    );
                  }),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFF6366F1).withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        '${marginTotal.toStringAsFixed(1)}%',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF6366F1), fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

    final Widget rightChartPanel = FinancialPerformanceChart(
      rows: rows,
      periodLabels: activeLabels,
      fromYear: fromYear,
      toYear: toYear,
      groupBy: groupBy,
      isDark: isDark,
      cardBg: cardBg,
      borderColor: cardBorder,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Nội dung chính chia đôi 2 cột ngang (55% Bảng ma trận | 45% Biểu đồ)
        SmoothLoadingWrapper(
          isLoading: isLoading,
          hasData: rows.isNotEmpty,
          initialMinHeight: 420,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 11, child: leftTablePanel),
              const SizedBox(width: AppTokens.space16),
              Expanded(flex: 9, child: rightChartPanel),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),

        // Chú thích kế toán
        Text(
          '* Ghi chú: Lợi nhuận gộp = Doanh thu bán hàng (loại CANCELLED/RETURNED) - Giá vốn hàng bán COGS (tính theo giá vốn bình quân gia quyền snapshot trên OrderItem lúc bán). Chi phí nhập kho (PO) phản ánh dòng tiền chi nhập hàng thực tế theo phiếu COMPLETED.',
          style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: textSecondary),
        ),
      ],
    );
  }
}
