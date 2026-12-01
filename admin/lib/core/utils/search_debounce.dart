import 'dart:async';

/// Bộ điều phối tìm kiếm debounce dùng chung cho các màn hình quản lý.
class SearchDebounce {
  final Duration duration;
  Timer? _timer;

  SearchDebounce({this.duration = const Duration(milliseconds: 600)});

  void onChanged(
    String value, {
    required String currentQuery,
    required void Function(String trimmed) onSearch,
  }) {
    _timer?.cancel();
    final trimmed = value.trim();
    if (trimmed == currentQuery) return;
    _timer = Timer(duration, () => onSearch(trimmed));
  }

  void submit(
    String value, {
    required String currentQuery,
    required void Function(String trimmed) onSearch,
  }) {
    _timer?.cancel();
    final trimmed = value.trim();
    if (trimmed == currentQuery) return;
    onSearch(trimmed);
  }

  void cancel() => _timer?.cancel();

  void dispose() => _timer?.cancel();
}
