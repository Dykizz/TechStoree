import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../models/statistics_models.dart';

/// Biểu đồ cột Top 5 sản phẩm bán chạy nhất theo quý.
/// - Trục X: Tên sản phẩm nằm nghiêng.
/// - Trục Y: Doanh số bán được trong quý.
/// - Đồng bộ hover nhẹ nhàng với bảng bên trái.
class TopProductsQuarterlyBarChart extends StatelessWidget {
  final List<TopQuarterlyProductItem> items;
  final int selectedYear;
  final int selectedQuarter;
  final bool sortAscending;
  final int hoveredIndex;
  final ValueChanged<int> onHoverChanged;
  final bool isDark;
  final Color cardBg;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;

  const TopProductsQuarterlyBarChart({
    super.key,
    required this.items,
    required this.selectedYear,
    required this.selectedQuarter,
    required this.sortAscending,
    required this.hoveredIndex,
    required this.onHoverChanged,
    required this.isDark,
    required this.cardBg,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
  });

  String _truncateLabel(String name) {
    final trimmed = name.trim();
    if (trimmed.length <= 22) return trimmed;
    return '${trimmed.substring(0, 20).trimRight()}…';
  }

  ({double divisor, String unitLabel}) _resolveUnit(double maxRevenue) {
    if (maxRevenue >= 1000000) {
      return (divisor: 1000000.0, unitLabel: 'Triệu VNĐ');
    }
    if (maxRevenue >= 1000) {
      return (divisor: 1000.0, unitLabel: 'Nghìn VNĐ');
    }
    return (divisor: 1.0, unitLabel: 'VNĐ');
  }

  ({double maxY, double interval}) _calculateYAxisScale(double maxVal) {
    if (maxVal <= 0) {
      return (maxY: 10.0, interval: 2.0);
    }

    const targetDivisions = 4.0;
    final rawInterval = (maxVal * 1.15) / targetDivisions;
    final exponent = (math.log(rawInterval) / math.ln10).floor();
    final magnitude = math.pow(10, exponent).toDouble();
    final residual = rawInterval / magnitude;

    double step;
    if (residual <= 1.2) {
      step = 1.0 * magnitude;
    } else if (residual <= 2.5) {
      step = 2.0 * magnitude;
    } else if (residual <= 5.0) {
      step = 5.0 * magnitude;
    } else {
      step = 10.0 * magnitude;
    }

    if (step <= 0) step = 1.0;

    double niceMax = (maxVal / step).ceil() * step;
    if (niceMax - maxVal < step * 0.12) {
      niceMax += step;
    }
    if (niceMax <= 0) niceMax = step;

    return (maxY: niceMax, interval: step);
  }

  String _formatAxisTick(double val) {
    if ((val - val.roundToDouble()).abs() < 0.01) {
      return val.round().toString();
    }
    return val.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final maxRawRevenue = items.fold<double>(
      0.0,
      (prev, item) => item.revenue > prev ? item.revenue : prev,
    );
    final unit = _resolveUnit(maxRawRevenue);
    final scaledValues = items.map((e) => e.revenue / unit.divisor).toList();
    final maxScaled = scaledValues.fold<double>(0.0, (a, b) => a > b ? a : b);
    final scale = _calculateYAxisScale(maxScaled);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: borderColor.withValues(alpha: isDark ? 0.6 : 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.25)
                : const Color(0xFF64748B).withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Đơn vị: ${unit.unitLabel}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            height: 310,
            child: BarChart(
              BarChartData(
                minY: 0,
                maxY: scale.maxY,
                alignment: BarChartAlignment.spaceAround,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipColor: (_) =>
                        isDark ? const Color(0xFF1E293B) : const Color(0xFF0F172A),
                    tooltipBorder: BorderSide(
                      color: borderColor.withValues(alpha: 0.4),
                      width: 1,
                    ),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      if (groupIndex < 0 || groupIndex >= items.length) {
                        return null;
                      }
                      final item = items[groupIndex];
                      return BarTooltipItem(
                        '${item.productName}\n',
                        const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                        children: [
                          TextSpan(
                            text: NumberDisplayFormatter.format(item.revenue),
                            style: const TextStyle(
                              color: Color(0xFF93C5FD),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  touchCallback: (event, response) {
                    if (!event.isInterestedForInteractions ||
                        response == null ||
                        response.spot == null) {
                      if (hoveredIndex != -1) {
                        onHoverChanged(-1);
                      }
                      return;
                    }
                    final idx = response.spot!.touchedBarGroupIndex;
                    if (idx >= 0 && idx < items.length && idx != hoveredIndex) {
                      onHoverChanged(idx);
                    }
                  },
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: scale.interval,
                  getDrawingHorizontalLine: (val) {
                    final isZero = val.abs() < 0.01;
                    return FlLine(
                      color: isZero
                          ? (isDark ? Colors.white38 : const Color(0xFF94A3B8))
                          : borderColor.withValues(alpha: 0.4),
                      strokeWidth: isZero ? 1.2 : 0.8,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 46,
                      interval: scale.interval,
                      getTitlesWidget: (val, meta) {
                        final remainder =
                            (val / scale.interval).roundToDouble() * scale.interval - val;
                        if (remainder.abs() > 0.05 || val < 0 || val > scale.maxY) {
                          return const SizedBox.shrink();
                        }
                        return Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(
                              _formatAxisTick(val),
                              style: TextStyle(
                                fontSize: 10.5,
                                color: textSecondary,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 84,
                      getTitlesWidget: (val, meta) {
                        final idx = val.toInt();
                        if (idx < 0 || idx >= items.length) {
                          return const SizedBox.shrink();
                        }
                        final item = items[idx];
                        final isHighlighted = hoveredIndex == idx;

                        return SideTitleWidget(
                          meta: meta,
                          space: 8,
                          child: Transform.rotate(
                            angle: -0.52, // ~ -30 độ (nhãn trục X nằm nghiêng)
                            alignment: Alignment.topRight,
                            child: SizedBox(
                              width: 96,
                              child: Text(
                                _truncateLabel(item.productName),
                                textAlign: TextAlign.right,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  height: 1.2,
                                  fontWeight: isHighlighted
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: isHighlighted
                                      ? AppColors.primary
                                      : textSecondary,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(items.length, (i) {
                  final isHighlighted = hoveredIndex == i;
                  final isDimmed = hoveredIndex != -1 && !isHighlighted;

                  return BarChartGroupData(
                    x: i,
                    showingTooltipIndicators: isHighlighted ? [0] : const [],
                    barRods: [
                      BarChartRodData(
                        toY: scaledValues[i],
                        width: 26,
                        color: isHighlighted
                            ? const Color(0xFF1D4ED8)
                            : (isDimmed
                                ? AppColors.chartRevenue.withValues(alpha: 0.45)
                                : AppColors.chartRevenue),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                        ),
                      ),
                    ],
                  );
                }),
              ),
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
            ),
          ),
        ],
      ),
    );
  }
}
