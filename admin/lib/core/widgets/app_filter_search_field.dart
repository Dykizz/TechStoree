import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../providers/theme_provider.dart';

/// Ô nhập tìm kiếm dùng chung cho các thanh bộ lọc, không có autocomplete popup,
/// hỗ trợ viền focus, trạng thái đang tìm và nút xóa nhanh từ khóa.
class AppFilterSearchField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onCleared;
  final bool isSearching;
  final double height;
  final double borderRadius;

  const AppFilterSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    required this.onSubmitted,
    required this.onCleared,
    this.isSearching = false,
    this.height = 40,
    this.borderRadius = 999,
  });

  @override
  State<AppFilterSearchField> createState() => _AppFilterSearchFieldState();
}

class _AppFilterSearchFieldState extends State<AppFilterSearchField> {
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final borderColor =
        isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final inputBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFFFFFFF);

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        return AnimatedBuilder(
          animation: _focusNode,
          builder: (context, _) {
            final isFocused = _focusNode.hasFocus;
            return Container(
              height: widget.height,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: inputBg,
                borderRadius: BorderRadius.circular(widget.borderRadius),
                border: Border.all(
                  color: isFocused ? AppColors.primary : borderColor,
                  width: isFocused ? 1.5 : 1,
                ),
              ),
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                textAlignVertical: TextAlignVertical.center,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                style: TextStyle(color: textPrimary, fontSize: 12.5),
                decoration: InputDecoration(
                  isDense: true,
                  isCollapsed: true,
                  hintText: widget.hintText,
                  hintStyle: TextStyle(
                    color: textSecondary.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 16,
                    color: textSecondary,
                  ),
                  prefixIconConstraints:
                      const BoxConstraints(minWidth: 38, minHeight: 24),
                  suffixIconConstraints:
                      const BoxConstraints(minWidth: 36, minHeight: 24),
                  suffixIcon: widget.isSearching
                      ? const Padding(
                          padding: EdgeInsets.only(right: 10),
                          child: SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : (value.text.isNotEmpty
                          ? IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                              tooltip: 'Xóa từ khóa',
                              icon: Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: textSecondary,
                              ),
                              onPressed: () {
                                widget.controller.clear();
                                widget.onCleared();
                              },
                            )
                          : null),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
