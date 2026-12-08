import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../models/statistics_models.dart';

class _ChartProductSeries {
  final String name;
  final List<double> values; // Q1..Q4 hoặc y1..y3
  final double total;
  final Color color;

  const _ChartProductSeries({
    required this.name,
    required this.values,
    required this.total,
    required this.color,
  });
}

/// Thẻ biểu đồ Top 5 sản phẩm nằm bên phải trong bố cục chia đôi của tab Doanh số sản phẩm.
/// - Hỗ trợ chế độ 4 Quý (Grouped Bar Chart cả 4 quý hoặc Bar Chart từng quý Q1–Q4) và So sánh 3 năm.
/// - Khi người dùng chọn 1 dòng trên bảng trái hoặc bấm 1 mục chú thích (Legend), biểu đồ cô lập sản phẩm đó;
///   bấm lại chính dòng/chú thích đó sẽ quay về xem toàn bộ Top 5.
class ProductTop5ChartPanel extends StatelessWidget {
  final List<String> periodLabels;
  final String groupBy;
  final List<ProductQuarterlySalesMatrixRow> quarterlyRows;
  final String? selectedProductName;
  final ValueChanged<String?> onProductToggle;
  final bool isDark;
  final String entityLabel;

  static const List<Color> _palette = [
    Color(0xFF0EA5E9), // Sky Blue
    Color(0xFFF59E0B), // Amber
    Color(0xFF10B981), // Emerald
    Color(0xFF8B5CF6), // Violet
    Color(0xFFEF4444), // Coral Red
  ];

  const ProductTop5ChartPanel({
    super.key,
    this.periodLabels = const ['Q1', 'Q2', 'Q3', 'Q4'],
    this.groupBy = 'quarter',
    required this.quarterlyRows,
    required this.selectedProductName,
    required this.onProductToggle,
    required this.isDark,
    this.entityLabel = 'sản phẩm',
  });

  ({double divisor, String unitLabel}) _resolveScale(double maxVal) {
    if (maxVal >= 1000000) {
      return (divisor: 1000000.0, unitLabel: 'Triệu VNĐ');
    }
    if (maxVal >= 1000) {
      return (divisor: 1000.0, unitLabel: 'Nghìn VNĐ');
    }
    return (divisor: 1.0, unitLabel: 'VNĐ');
  }

  String _formatAxisTick(double scaled) {
    if (scaled == 0) return '0';
    if (scaled == scaled.roundToDouble()) return scaled.toInt().toString();
    return scaled.toStringAsFixed(1);
  }

  String _shortName(String name, {int maxLen = 16}) {
    if (name.length <= maxLen) return name;
    return '${name.substring(0, maxLen - 1)}…';
  }

  @override
  Widget build(BuildContext context) {
    final currencyFmt = NumberFormat.currency(
      locale: 'vi_VN',
      symbol: '₫',
      decimalDigits: 0,
    );
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor =
        isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final List<String> activeGroupLabels = periodLabels.isNotEmpty
        ? periodLabels
        : const ['Q1', 'Q2', 'Q3', 'Q4'];

    List<double> rowValues(ProductQuarterlySalesMatrixRow r) {
      if (r.periodValues.length == activeGroupLabels.length) {
        return r.periodValues;
      }
      return [r.q1, r.q2, r.q3, r.q4];
    }

    // 1. Tính tổng doanh thu của toàn bộ danh sách đang lọc
    final double totalFilteredRevenue =
        quarterlyRows.fold<double>(0.0, (s, r) => s + r.total);

    // 2. Xác định danh sách Top 5 (hoặc mục đơn đang chọn)
    final List<_ChartProductSeries> top5Series = [];
    final sorted = List<ProductQuarterlySalesMatrixRow>.from(quarterlyRows)
      ..sort((a, b) => b.total.compareTo(a.total));
    final top = sorted.where((r) => r.total > 0).take(5).toList();
    for (int i = 0; i < top.length; i++) {
      final r = top[i];
      top5Series.add(
        _ChartProductSeries(
          name: r.productName,
          values: rowValues(r),
          total: r.total,
          color: _palette[i % _palette.length],
        ),
      );
    }

    // Kiểm tra có đang chọn riêng 1 sản phẩm từ bảng trái hay không
    _ChartProductSeries? focusedSeries;
    if (selectedProductName != null) {
      final inTop = top5Series.where((s) => s.name == selectedProductName);
      if (inTop.isNotEmpty) {
        focusedSeries = inTop.first;
      } else {
        final match = quarterlyRows.where((r) => r.productName == selectedProductName);
        if (match.isNotEmpty) {
          final r = match.first;
          focusedSeries = _ChartProductSeries(
            name: r.productName,
            values: rowValues(r),
            total: r.total,
            color: AppColors.primary,
          );
        }
      }
    }

    final List<_ChartProductSeries> displayedSeries =
        focusedSeries != null ? [focusedSeries] : top5Series;

    final double kpiRevenue = displayedSeries.fold<double>(
      0.0,
      (s, item) => s + item.total,
    );
    final double kpiShare = totalFilteredRevenue > 0
        ? (kpiRevenue / totalFilteredRevenue) * 100
        : 0.0;

    final String groupLabelVi = switch (groupBy) {
      'year' => 'Năm',
      'month' => 'Tháng',
      _ => 'Quý',
    };
    final String headerTitle = 'Doanh Thu Top 5 Theo $groupLabelVi';

    return Container(
      key: const ValueKey('product_top5_chart_panel'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Text(
            headerTitle,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          if (focusedSeries != null) ...[
            const SizedBox(height: 3),
            Text(
              'Đang xem riêng: ${focusedSeries.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],

          const SizedBox(height: 14),

          // 2 Thẻ KPI tóm tắt (Doanh thu & Tỷ trọng)
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.primary.withValues(alpha: 0.14)
                        : const Color(0xFFF0F7FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        focusedSeries != null ? 'Doanh thu $entityLabel' : 'Doanh thu Top 5',
                        style: TextStyle(fontSize: 11.5, color: textSecondary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        currencyFmt.format(kpiRevenue),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isDark ? const Color(0xFF93C5FD) : AppColors.info,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.danger.withValues(alpha: 0.14)
                        : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        focusedSeries != null ? 'Tỷ trọng $entityLabel' : 'Tỷ trọng Top 5',
                        style: TextStyle(fontSize: 11.5, color: textSecondary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${kpiShare.toStringAsFixed(1)}%',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isDark ? const Color(0xFFFCA5A5) : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Biểu đồ cột
          if (displayedSeries.isEmpty)
            SizedBox(
              height: 240,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bar_chart_rounded,
                      size: 38,
                      color: textSecondary.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Chưa có doanh số phát sinh cho giai đoạn này.',
                      style: TextStyle(fontSize: 12.5, color: textSecondary),
                    ),
                  ],
                ),
              ),
            )
          else
            _buildGroupedBarChart(
              series: displayedSeries,
              groupLabels: activeGroupLabels,
              currencyFmt: currencyFmt,
              textSecondary: textSecondary,
              borderColor: borderColor,
            ),

          // Chú thích màu (Legend) — bấm vào mục chú thích để xem riêng / bấm lại để quay về Top 5
          if (top5Series.isNotEmpty) ...[
            const SizedBox(height: 14),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 6,
                children: top5Series.map((s) {
                  final isFocused = selectedProductName == s.name;
                  final isDimmed = selectedProductName != null && !isFocused;
                  return InkWell(
                    onTap: () => onProductToggle(isFocused ? null : s.name),
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      child: Opacity(
                        opacity: isDimmed ? 0.42 : 1.0,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: s.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _shortName(s.name, maxLen: 22),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: isFocused ? FontWeight.w700 : FontWeight.w500,
                                color: isFocused ? textPrimary : textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Biểu đồ cột nhóm (Q1–Q4 hoặc 2024–2026), mỗi nhóm gồm tối đa 5 cột màu.
  Widget _buildGroupedBarChart({
    required List<_ChartProductSeries> series,
    required List<String> groupLabels,
    required NumberFormat currencyFmt,
    required Color textSecondary,
    required Color borderColor,
  }) {
    double rawMax = 0;
    for (final s in series) {
      for (final v in s.values) {
        if (v > rawMax) rawMax = v;
      }
    }
    final scale = _resolveScale(rawMax);
    final scaledMax = rawMax > 0 ? (rawMax / scale.divisor) : 1.0;
    final chartMaxY = (scaledMax * 1.18).ceilToDouble().clamp(1.0, double.infinity);
    final interval = math.max(1.0, (chartMaxY / 4).ceilToDouble());

    final double rodWidth = series.length == 1
        ? 26
        : (groupLabels.length <= 3 ? 11 : 9);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            'Đơn vị: ${scale.unitLabel}',
            style: TextStyle(fontSize: 10.5, color: textSecondary),
          ),
        ),
        SizedBox(
          height: 255,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final minChartWidth = groupLabels.length > 5
                  ? math.max(constraints.maxWidth, groupLabels.length * 74.0)
                  : constraints.maxWidth;

              final barChart = SizedBox(
                width: minChartWidth,
                height: 255,
                child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: chartMaxY,
              groupsSpace: 14,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: interval,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: borderColor.withValues(alpha: isDark ? 0.4 : 0.7),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  tooltipBorderRadius: BorderRadius.circular(8),
                  tooltipPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  getTooltipColor: (_) =>
                      isDark ? const Color(0xFF0F172A) : const Color(0xFF1E293B),
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    if (rodIndex < 0 || rodIndex >= series.length) return null;
                    final s = series[rodIndex];
                    final rawVal = groupIndex < s.values.length ? s.values[groupIndex] : 0.0;
                    final period = groupIndex < groupLabels.length ? groupLabels[groupIndex] : '';
                    return BarTooltipItem(
                      '${s.name}\n',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                      children: [
                        TextSpan(
                          text: '$period: ${currencyFmt.format(rawVal)}',
                          style: const TextStyle(
                            color: Color(0xFF93C5FD),
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 38,
                    interval: interval,
                    getTitlesWidget: (val, meta) {
                      if (val > chartMaxY) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text(
                          _formatAxisTick(val),
                          textAlign: TextAlign.right,
                          style: TextStyle(fontSize: 10.5, color: textSecondary),
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (val, meta) {
                      final idx = val.toInt();
                      if (idx < 0 || idx >= groupLabels.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          groupLabels[idx],
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: List.generate(groupLabels.length, (gIdx) {
                return BarChartGroupData(
                  x: gIdx,
                  barsSpace: 3,
                  barRods: List.generate(series.length, (sIdx) {
                    final s = series[sIdx];
                    final val = gIdx < s.values.length ? s.values[gIdx] : 0.0;
                    return BarChartRodData(
                      toY: val / scale.divisor,
                      color: s.color,
                      width: rodWidth,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                    );
                  }),
                );
              }),
            ),
                ),
              );

              if (minChartWidth > constraints.maxWidth) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: barChart,
                );
              }
              return barChart;
            },
          ),
        ),
      ],
    );
  }
}
