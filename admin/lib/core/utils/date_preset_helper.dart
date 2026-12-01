import 'package:flutter/material.dart';
import 'app_date_formatter.dart';

/// Tiện ích xử lý các mốc thời gian chọn nhanh (Date Presets).
class DatePresetHelper {
  DatePresetHelper._();

  static DateTime _dayStart(DateTime date) => DateTime(date.year, date.month, date.day);

  static DateTime _dayEnd(DateTime date) => DateTime(date.year, date.month, date.day, 23, 59, 59);

  static DateTimeRange _recentRange(DateTime now, int daysBack) => DateTimeRange(
        start: _dayStart(now).subtract(Duration(days: daysBack)),
        end: _dayEnd(now),
      );

  /// Tính toán khoảng DateTimeRange tương ứng với preset đã chọn.
  static DateTimeRange? getRangeForPreset(String preset) {
    final now = DateTime.now();

    switch (preset) {
      case 'TODAY':
      case 'LAST_1_DAY':
        return _recentRange(now, 0);
      case 'YESTERDAY':
        final yesterday = now.subtract(const Duration(days: 1));
        return DateTimeRange(start: _dayStart(yesterday), end: _dayEnd(yesterday));
      case 'LAST_3_DAYS':
        return _recentRange(now, 2);
      case 'LAST_7_DAYS':
        return _recentRange(now, 6);
      case 'LAST_1_MONTH':
        return _recentRange(now, 29);
      case 'THIS_MONTH':
        return DateTimeRange(
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 0, 23, 59, 59),
        );
      case 'ALL':
      default:
        return null;
    }
  }

  static String _customRangeLabel({
    required DateTimeRange? selectedDateRange,
    required String selectedDatePreset,
    required String fallback,
  }) {
    if (selectedDateRange != null && selectedDatePreset == 'CUSTOM') {
      return '${AppDateFormatter.formatDate(selectedDateRange.start)} - ${AppDateFormatter.formatDate(selectedDateRange.end)}';
    }
    return fallback;
  }

  static List<DropdownMenuItem<String>> _toMenuItems(List<(String, String)> entries) {
    return entries
        .map(
          (entry) => DropdownMenuItem(
            value: entry.$1,
            child: Text(entry.$2, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList();
  }

  /// Danh sách mục chọn chuẩn cho Dropdown lọc theo mốc thời gian.
  static List<DropdownMenuItem<String>> buildDropdownItems({
    DateTimeRange? selectedDateRange,
    String selectedDatePreset = 'ALL',
  }) {
    final customLabel = _customRangeLabel(
      selectedDateRange: selectedDateRange,
      selectedDatePreset: selectedDatePreset,
      fallback: 'Tùy chọn ngày...',
    );

    return _toMenuItems([
      ('ALL', 'Thời gian: Tất cả'),
      ('TODAY', 'Hôm nay'),
      ('YESTERDAY', 'Hôm qua'),
      ('LAST_7_DAYS', '7 ngày qua'),
      ('THIS_MONTH', 'Tháng này'),
      ('CUSTOM', customLabel),
    ]);
  }

  /// Danh sách mục chọn lọc theo khoảng thời gian gần đây (1/3/7 ngày, 1 tháng, tùy chọn).
  static List<DropdownMenuItem<String>> buildRecentRangeDropdownItems({
    DateTimeRange? selectedDateRange,
    String selectedDatePreset = 'ALL',
  }) {
    final customLabel = _customRangeLabel(
      selectedDateRange: selectedDateRange,
      selectedDatePreset: selectedDatePreset,
      fallback: 'Tùy chọn khoảng ngày...',
    );

    return _toMenuItems([
      ('ALL', 'Thời gian: Tất cả'),
      ('LAST_1_DAY', '1 ngày gần đây'),
      ('LAST_3_DAYS', '3 ngày gần đây'),
      ('LAST_7_DAYS', '7 ngày gần đây'),
      ('LAST_1_MONTH', '1 tháng gần đây'),
      ('CUSTOM', customLabel),
    ]);
  }
}
