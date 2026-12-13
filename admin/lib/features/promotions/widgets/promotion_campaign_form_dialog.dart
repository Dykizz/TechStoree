import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/promotion_campaign.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_toast.dart';

/// Hộp thoại Tạo / Chỉnh sửa Đợt khuyến mãi (Bảng cha - Main).
class PromotionCampaignFormDialog extends StatefulWidget {
  final PromotionCampaign? existingCampaign;
  final ValueChanged<PromotionCampaign?> onSaved;

  const PromotionCampaignFormDialog({
    super.key,
    this.existingCampaign,
    required this.onSaved,
  });

  bool get isEditing => existingCampaign != null;

  @override
  State<PromotionCampaignFormDialog> createState() =>
      _PromotionCampaignFormDialogState();
}

class _PromotionCampaignFormDialogState
    extends State<PromotionCampaignFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _dateFormat = DateFormat('dd/MM/yyyy');

  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 30));
  bool _isActive = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingCampaign;
    if (existing != null) {
      _nameCtrl.text = existing.name;
      _descCtrl.text = existing.description;
      _startDate = existing.startDate;
      _endDate = existing.endDate;
      _isActive = existing.isActive;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2023),
      lastDate: DateTime(2035),
      helpText: isStart ? 'Chọn ngày bắt đầu đợt' : 'Chọn ngày kết thúc đợt',
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = DateTime(picked.year, picked.month, picked.day, 0, 0);
        if (!_endDate.isAfter(_startDate)) {
          _endDate = _startDate.add(const Duration(days: 7));
        }
      } else {
        _endDate = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
      }
    });
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_endDate.isAfter(_startDate)) {
      AppToast.warning(context, 'Ngày kết thúc phải sau ngày bắt đầu.');
      return;
    }

    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    setState(() => _isSubmitting = true);

    try {
      final existing = widget.existingCampaign;
      final payload = PromotionCampaign(
        campaignId: existing?.campaignId ?? 0,
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        startDate: _startDate,
        endDate: _endDate,
        isActive: _isActive,
        createdAt: existing?.createdAt ?? DateTime.now(),
      );

      final res = existing != null
          ? await apiService.updatePromotionCampaign(
              existing.campaignId,
              payload,
              token: token,
            )
          : await apiService.createPromotionCampaign(payload, token: token);

      if (!mounted) return;
      if (res.success) {
        AppToast.success(
          context,
          res.message.isNotEmpty
              ? res.message
              : (existing != null
                  ? 'Cập nhật đợt khuyến mãi thành công!'
                  : 'Tạo đợt khuyến mãi thành công!'),
        );
        final saved = res.data is PromotionCampaign
            ? res.data as PromotionCampaign
            : null;
        widget.onSaved(saved);
        Navigator.of(context).pop(true);
      } else {
        AppToast.error(
          context,
          res.message.isNotEmpty ? res.message : 'Lưu đợt khuyến mãi thất bại.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : Colors.white;
    final borderColor =
        isDark ? AppColors.darkCardBorder : const Color(0xFFE2E8F0);
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final existing = widget.existingCampaign;
    final isExpired = existing != null &&
        existing.status.toUpperCase() == 'EXPIRED';
    final isStarted = existing != null &&
        existing.status.toUpperCase() != 'UPCOMING';

    return Dialog(
      key: const ValueKey('promotion_campaign_form_dialog'),
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: borderColor),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isEditing
                              ? 'Chỉnh sửa đợt khuyến mãi'
                              : 'Tạo đợt khuyến mãi mới',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Thời gian và trạng thái kích hoạt đợt sẽ áp dụng cho toàn bộ ưu đãi con bên trong.',
                          style: TextStyle(fontSize: 12.5, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed:
                        _isSubmitting ? null : () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: textSecondary, size: 20),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: borderColor),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isExpired) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: isDark ? 0.16 : 0.10),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.warning.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.lock_outline_rounded,
                                size: 17,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Đợt khuyến mãi đã kết thúc nên toàn bộ thông tin chỉ xem, không thể chỉnh sửa.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: textPrimary,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      Text(
                        'Tên đợt khuyến mãi',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        key: const ValueKey('campaign_name_field'),
                        controller: _nameCtrl,
                        enabled: !isExpired,
                        style: TextStyle(fontSize: 13.5, color: textPrimary),
                        decoration: _inputDecoration(
                          hint: 'VD: Siêu Sale Hè 2026',
                          isDark: isDark,
                          borderColor: borderColor,
                          textSecondary: textSecondary,
                        ),
                        validator: (val) => (val == null || val.trim().isEmpty)
                            ? 'Vui lòng nhập tên đợt khuyến mãi.'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Mô tả ngắn (tùy chọn)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        key: const ValueKey('campaign_desc_field'),
                        controller: _descCtrl,
                        enabled: !isExpired,
                        maxLines: 2,
                        style: TextStyle(fontSize: 13.5, color: textPrimary),
                        decoration: _inputDecoration(
                          hint: 'Ghi chú mục tiêu đợt khuyến mãi...',
                          isDark: isDark,
                          borderColor: borderColor,
                          textSecondary: textSecondary,
                          radius: 14,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ngày bắt đầu',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                _buildDatePill(
                                  value: _dateFormat.format(_startDate),
                                  onTap: isStarted
                                      ? null
                                      : () => _pickDate(isStart: true),
                                  isDark: isDark,
                                  borderColor: borderColor,
                                  textPrimary: textPrimary,
                                  textSecondary: textSecondary,
                                ),
                                if (isStarted && !isExpired) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Đã bắt đầu — không thể dời ngày',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ngày kết thúc',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                _buildDatePill(
                                  value: _dateFormat.format(_endDate),
                                  onTap: isExpired
                                      ? null
                                      : () => _pickDate(isStart: false),
                                  isDark: isDark,
                                  borderColor: borderColor,
                                  textPrimary: textPrimary,
                                  textSecondary: textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        value: _isActive,
                        activeThumbColor: AppColors.primary,
                        title: Text(
                          'Kích hoạt đợt khuyến mãi',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          'Khi tắt, toàn bộ ưu đãi con trong đợt sẽ tạm ngừng áp dụng.',
                          style: TextStyle(fontSize: 11.5, color: textSecondary),
                        ),
                        onChanged: isExpired
                            ? null
                            : (v) => setState(() => _isActive = v),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: borderColor)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AppButton(
                    label: isExpired ? 'Đóng' : 'Hủy',
                    variant: AppButtonVariant.outline,
                    onPressed:
                        _isSubmitting ? null : () => Navigator.of(context).pop(),
                  ),
                  if (!isExpired) ...[
                    const SizedBox(width: 10),
                    AppButton(
                      key: const ValueKey('campaign_submit_btn'),
                      label: widget.isEditing ? 'Lưu thay đổi' : 'Tạo đợt',
                      variant: AppButtonVariant.primary,
                      isLoading: _isSubmitting,
                      onPressed: _isSubmitting ? null : _handleSubmit,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required bool isDark,
    required Color borderColor,
    required Color textSecondary,
    double radius = 24,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: textSecondary.withValues(alpha: 0.7),
        fontSize: 13.5,
      ),
      filled: true,
      fillColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    );
  }

  Widget _buildDatePill({
    required String value,
    required VoidCallback? onTap,
    required bool isDark,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final disabled = onTap == null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Opacity(
        opacity: disabled ? 0.6 : 1.0,
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: disabled
                ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9))
                : (isDark ? const Color(0xFF0F172A) : Colors.white),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_today_outlined, size: 16, color: textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(fontSize: 13.5, color: textPrimary),
                ),
              ),
              Icon(
                disabled ? Icons.lock_outline_rounded : Icons.keyboard_arrow_down_rounded,
                size: disabled ? 15 : 18,
                color: textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
