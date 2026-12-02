import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../providers/theme_provider.dart';

/// Một lựa chọn trong [AppSelect].
class AppSelectOption<T> {
  final T value;
  final String label;
  final Widget? child;
  final bool enabled;

  const AppSelectOption({
    required this.value,
    this.label = '',
    this.child,
    this.enabled = true,
  });
}

/// Nút Select hiện đại theo phong cách shadcn/ui Select:
/// - Trigger bo tròn Pill (hoặc bo mềm) có viền focus ring tinh tế khi mở/hover.
/// - Popover menu bo tròn tách rời, có tiêu đề nhóm (groupLabel) và dấu tick ✓ bên phải mục đang chọn.
/// - Hỗ trợ Light/Dark Mode, tự động lật lên trên / căn phải nếu gần mép màn hình,
///   đóng khi click ngoài hoặc nhấn Esc, và an toàn trong cả layout bị giới hạn lẫn không giới hạn chiều rộng.
class AppSelect<T> extends StatefulWidget {
  final T? value;
  final List<AppSelectOption<T>> options;
  final ValueChanged<T>? onChanged;
  final String? placeholder;
  final String? groupLabel;
  final double height;
  final double? width;
  final bool isPill;
  final double maxMenuHeight;
  final bool enabled;
  final bool allowReselect;
  final IconData? leadingIcon;

  const AppSelect({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.placeholder,
    this.groupLabel,
    this.height = 40,
    this.width,
    this.isPill = true,
    this.maxMenuHeight = 280,
    this.enabled = true,
    this.allowReselect = false,
    this.leadingIcon,
  });

  @override
  State<AppSelect<T>> createState() => _AppSelectState<T>();
}

class _AppSelectState<T> extends State<AppSelect<T>> {
  final OverlayPortalController _overlayController = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();
  final FocusNode _focusNode = FocusNode();

  bool _isHovered = false;
  bool _isOpen = false;
  bool _openUpward = false;
  bool _alignRight = false;
  double _triggerWidth = 180;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    if (!widget.enabled || widget.onChanged == null) return;
    if (_isOpen) {
      _closeMenu();
    } else {
      _openMenu();
    }
  }

  void _openMenu() {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final size = renderBox.size;
      final offset = renderBox.localToGlobal(Offset.zero);
      final screenSize = MediaQuery.of(context).size;
      final spaceBelow = screenSize.height - (offset.dy + size.height);
      final estimatedMenuHeight =
          (widget.options.length * 40.0 + (widget.groupLabel != null ? 36.0 : 12.0))
              .clamp(80.0, widget.maxMenuHeight + 24.0);
      final targetMenuWidth = size.width < 180 ? 180.0 : size.width;

      _triggerWidth = size.width;
      _openUpward =
          spaceBelow < estimatedMenuHeight && offset.dy > estimatedMenuHeight;
      _alignRight = offset.dx + targetMenuWidth > screenSize.width - 12;
    }

    _focusNode.requestFocus();
    setState(() => _isOpen = true);
    _overlayController.show();
  }

  void _closeMenu() {
    if (!_isOpen) return;
    _overlayController.hide();
    if (mounted) {
      setState(() => _isOpen = false);
    }
  }

  void _selectOption(AppSelectOption<T> option) {
    if (!option.enabled) return;
    _closeMenu();
    if (option.value != widget.value || widget.allowReselect) {
      widget.onChanged?.call(option.value);
    }
  }

  AppSelectOption<T>? get _selectedOption {
    for (final opt in widget.options) {
      if (opt.value == widget.value) return opt;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final bgColor = isDark ? const Color(0xFF0F172A) : Colors.white;
    final borderColor = _isOpen
        ? (isDark ? const Color(0xFF64748B) : const Color(0xFF9CA3AF))
        : (_isHovered
            ? (isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1))
            : (isDark ? AppColors.darkCardBorder : const Color(0xFFD1D5DB)));
    final ringColor = isDark
        ? const Color(0xFF334155).withValues(alpha: 0.65)
        : const Color(0xFFD1D5DB).withValues(alpha: 0.75);

    final selected = _selectedOption;
    final isPlaceholder = selected == null;
    final triggerRadius = widget.isPill ? 999.0 : 12.0;

    final labelStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: isPlaceholder ? textSecondary : textPrimary,
    );

    final Widget displayWidget = selected?.child != null
        ? DefaultTextStyle.merge(
            style: labelStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            child: selected!.child!,
          )
        : Text(
            selected?.label ?? widget.placeholder ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: labelStyle,
          );

    return Focus(
      focusNode: _focusNode,
      onKeyEvent: (_, event) {
        if (_isOpen &&
            event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          _closeMenu();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: OverlayPortal(
        controller: _overlayController,
        overlayChildBuilder: (overlayContext) => _buildOverlay(
          overlayContext: overlayContext,
          isDark: isDark,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
        ),
        child: CompositedTransformTarget(
          link: _layerLink,
          child: Semantics(
            button: true,
            expanded: _isOpen,
            enabled: widget.enabled && widget.onChanged != null,
            label: widget.groupLabel ?? selected?.label ?? widget.placeholder ?? '',
            child: LayoutBuilder(
              builder: (context, constraints) {
                final hasBoundedWidth =
                    widget.width != null || constraints.hasBoundedWidth;
                return MouseRegion(
                  cursor: (widget.enabled && widget.onChanged != null)
                      ? SystemMouseCursors.click
                      : SystemMouseCursors.basic,
                  onEnter: (_) => setState(() => _isHovered = true),
                  onExit: (_) => setState(() => _isHovered = false),
                  child: GestureDetector(
                    onTap: _toggleMenu,
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      curve: Curves.easeOut,
                      width: widget.width,
                      height: widget.height,
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(triggerRadius),
                        border: Border.all(color: borderColor, width: 1.1),
                        boxShadow: _isOpen
                            ? [
                                BoxShadow(
                                  color: ringColor,
                                  blurRadius: 0,
                                  spreadRadius: 3,
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisSize:
                            hasBoundedWidth ? MainAxisSize.max : MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (widget.leadingIcon != null) ...[
                            Icon(
                              widget.leadingIcon,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 7),
                          ],
                          if (hasBoundedWidth)
                            Expanded(child: displayWidget)
                          else
                            Flexible(fit: FlexFit.loose, child: displayWidget),
                          const SizedBox(width: 8),
                          AnimatedRotation(
                            turns: _isOpen ? 0.5 : 0.0,
                            duration: const Duration(milliseconds: 160),
                            curve: Curves.easeOut,
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverlay({
    required BuildContext overlayContext,
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final menuBg = isDark ? AppColors.darkCard : Colors.white;
    final menuBorder =
        isDark ? AppColors.darkCardBorder : const Color(0xFFD1D5DB);
    final outerRing = isDark
        ? Colors.black.withValues(alpha: 0.35)
        : const Color(0xFFE5E7EB).withValues(alpha: 0.9);
    final hoverBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
    final menuWidth = _triggerWidth < 180 ? 180.0 : _triggerWidth;

    final targetAnchor = _openUpward
        ? (_alignRight ? Alignment.topRight : Alignment.topLeft)
        : (_alignRight ? Alignment.bottomRight : Alignment.bottomLeft);
    final followerAnchor = _openUpward
        ? (_alignRight ? Alignment.bottomRight : Alignment.bottomLeft)
        : (_alignRight ? Alignment.topRight : Alignment.topLeft);

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            key: const ValueKey('app_select_barrier'),
            behavior: HitTestBehavior.translucent,
            onTap: _closeMenu,
          ),
        ),
        CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          targetAnchor: targetAnchor,
          followerAnchor: followerAnchor,
          offset: Offset(0, _openUpward ? -6 : 6),
          child: Material(
            color: Colors.transparent,
            child: Container(
              key: const ValueKey('app_select_menu'),
              width: menuWidth,
              constraints: BoxConstraints(maxHeight: widget.maxMenuHeight),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: menuBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: menuBorder, width: 1.1),
                boxShadow: [
                  BoxShadow(
                    color: outerRing,
                    blurRadius: 0,
                    spreadRadius: 1.5,
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.groupLabel != null &&
                        widget.groupLabel!.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                        child: Text(
                          widget.groupLabel!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: textSecondary,
                          ),
                        ),
                      ),
                    ...widget.options.map((opt) {
                      final isSelected = opt.value == widget.value;
                      return _AppSelectMenuItem<T>(
                        option: opt,
                        isSelected: isSelected,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        hoverBg: hoverBg,
                        onTap: () => _selectOption(opt),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AppSelectMenuItem<T> extends StatefulWidget {
  final AppSelectOption<T> option;
  final bool isSelected;
  final Color textPrimary;
  final Color textSecondary;
  final Color hoverBg;
  final VoidCallback onTap;

  const _AppSelectMenuItem({
    required this.option,
    required this.isSelected,
    required this.textPrimary,
    required this.textSecondary,
    required this.hoverBg,
    required this.onTap,
  });

  @override
  State<_AppSelectMenuItem<T>> createState() => _AppSelectMenuItemState<T>();
}

class _AppSelectMenuItemState<T> extends State<_AppSelectMenuItem<T>> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.option.enabled;
    final textStyle = TextStyle(
      fontSize: 13.5,
      fontWeight: widget.isSelected ? FontWeight.w600 : FontWeight.w500,
      color: enabled
          ? widget.textPrimary
          : widget.textSecondary.withValues(alpha: 0.5),
    );

    final content = widget.option.child != null
        ? DefaultTextStyle.merge(
            style: textStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            child: widget.option.child!,
          )
        : Text(
            widget.option.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle,
          );

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (enabled) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      child: GestureDetector(
        onTap: enabled ? widget.onTap : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: _hovered ? widget.hoverBg : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Expanded(child: content),
              if (widget.isSelected) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: widget.textPrimary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
