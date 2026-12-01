import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_tokens.dart';
import '../../core/models/survey.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/utils/app_date_formatter.dart';
import '../../core/utils/search_debounce.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_dropdown.dart';
import '../../core/widgets/app_filter_search_field.dart';
import '../../core/widgets/app_toast.dart';
import '../../core/widgets/app_pagination.dart';
import '../../core/widgets/data_table_container.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_bar.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/scrollable_table_wrapper.dart';
import '../../core/widgets/smooth_loading_wrapper.dart';
import 'survey_helpers.dart';

class SurveyListView extends StatefulWidget {
  final Function(SurveyAdminList survey) onViewDetail;
  final Function(SurveyAdminDetail survey) onEdit;
  final Function(SurveyAdminList survey) onAssign;
  final Function(int surveyId) onViewStats;
  final VoidCallback onCreateNew;
  final int refreshTrigger;

  const SurveyListView({
    super.key,
    required this.onViewDetail,
    required this.onEdit,
    required this.onAssign,
    required this.onViewStats,
    required this.onCreateNew,
    this.refreshTrigger = 0,
  });

  @override
  State<SurveyListView> createState() => _SurveyListViewState();
}

class _SurveyListViewState extends State<SurveyListView> {
  final TextEditingController _searchCtrl = TextEditingController();
  final SearchDebounce _searchDebounce = SearchDebounce();
  String _searchQuery = '';
  bool? _isActiveFilter; // null = Tất cả, true = Đang mở, false = Tạm dừng
  bool? _hasRewardFilter; // null = Tất cả, true = Có thưởng, false = Không thưởng
  int _currentPage = 1;
  int _itemsPerPage = 10;
  bool _isActionBusy = false;

  late Future<SurveyPagedResult> _surveysFuture;

  @override
  void initState() {
    super.initState();
    _loadSurveys();
  }

  @override
  void didUpdateWidget(covariant SurveyListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      setState(_loadSurveys);
    }
  }

  void _loadSurveys() {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    _surveysFuture = apiService.getSurveys(
      search: _searchQuery,
      isActive: _isActiveFilter,
      hasReward: _hasRewardFilter,
      page: _currentPage,
      pageSize: _itemsPerPage,
      token: token,
      throwOnError: true,
    );
  }

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _isActiveFilter != null ||
      _hasRewardFilter != null;

  void _resetFilters() {
    _searchDebounce.cancel();
    setState(() {
      _searchCtrl.clear();
      _searchQuery = '';
      _isActiveFilter = null;
      _hasRewardFilter = null;
      _currentPage = 1;
      _loadSurveys();
    });
  }

  void _applySearchQuery(String query) {
    if (!mounted) return;
    setState(() {
      _searchQuery = query;
      _currentPage = 1;
      _loadSurveys();
    });
  }

  @override
  void dispose() {
    _searchDebounce.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return CachedFutureBuilder<SurveyPagedResult>(
      future: _surveysFuture,
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        final hasData = snapshot.hasData;

        final result = snapshot.data ?? SurveyPagedResult(items: [], totalItems: 0, page: 1, pageSize: 10, totalPages: 0);
        final surveys = result.items;

        return Padding(
          padding: const EdgeInsets.all(AppTokens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                title: 'Quản lý khảo sát',
                subtitle: 'Tạo biểu mẫu thăm dò ý kiến, gắn voucher phần thưởng và phân tích tỷ lệ phản hồi khách hàng',
                action: authProvider.can('Surveys.Create')
                    ? AppButton(
                        label: 'Tạo khảo sát mới',
                        icon: Icons.add_rounded,
                        onPressed: widget.onCreateNew,
                      )
                    : null,
              ),

              FilterBar(
                showResetButton: _hasActiveFilters,
                onResetFilters: _resetFilters,
                searchField: AppFilterSearchField(
                  controller: _searchCtrl,
                  hintText: 'Tìm theo tiêu đề bài khảo sát...',
                  onChanged: (val) => _searchDebounce.onChanged(
                    val,
                    currentQuery: _searchQuery,
                    onSearch: _applySearchQuery,
                  ),
                  onSubmitted: (val) => _searchDebounce.submit(
                    val,
                    currentQuery: _searchQuery,
                    onSearch: _applySearchQuery,
                  ),
                  onCleared: () => _searchDebounce.submit(
                    '',
                    currentQuery: _searchQuery,
                    onSearch: _applySearchQuery,
                  ),
                ),
                filters: [
                  AppDropdown<bool?>(
                    height: 40,
                    value: _isActiveFilter,
                    items: const [
                      DropdownMenuItem(value: null, child: Text('Tất cả trạng thái', overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: true, child: Text('Đang mở nộp bài', overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: false, child: Text('Đã tạm dừng', overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (val) {
                      setState(() {
                        _isActiveFilter = val;
                        _currentPage = 1;
                        _loadSurveys();
                      });
                    },
                  ),
                  AppDropdown<bool?>(
                    height: 40,
                    value: _hasRewardFilter,
                    items: const [
                      DropdownMenuItem(value: null, child: Text('Tất cả phần thưởng', overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: true, child: Text('Có voucher thưởng', overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: false, child: Text('Không có phần thưởng', overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (val) {
                      setState(() {
                        _hasRewardFilter = val;
                        _currentPage = 1;
                        _loadSurveys();
                      });
                    },
                  ),
                ],
              ),

              Flexible(
                fit: FlexFit.loose,
                child: SmoothLoadingWrapper(
                  isLoading: isLoading || _isActionBusy,
                  hasData: hasData,
                  blockInteraction: _isActionBusy,
                  initialMinHeight: 380,
                  child: DataTableContainer(
                    child: snapshot.hasError && !hasData
                        ? EmptyState(
                            icon: Icons.error_outline_rounded,
                            title: 'Không thể tải danh sách khảo sát',
                            message: extractFriendlySurveyError(snapshot.error),
                            action: AppButton(
                              label: 'Thử lại',
                              icon: Icons.refresh_rounded,
                              onPressed: () => setState(_loadSurveys),
                            ),
                          )
                        : surveys.isEmpty
                            ? const EmptyState(
                                icon: Icons.poll_outlined,
                                title: 'Không tìm thấy bài khảo sát nào',
                                message: 'Thử thay đổi từ khóa tìm kiếm hoặc các bộ lọc trạng thái mở/tạm dừng.',
                              )
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (snapshot.hasError)
                                    buildSurveyErrorBanner(
                                      error: snapshot.error,
                                      onRetry: () => setState(_loadSurveys),
                                      actionLabel: 'Thử lại',
                                      fullBorder: false,
                                      maxLines: 1,
                                    ),
                                  ScrollableTableWrapper(
                                child: DataTable(
                                      showCheckboxColumn: false,
                                      headingRowHeight: 40,
                                      dataRowMinHeight: 52,
                                      dataRowMaxHeight: 56,
                                      columnSpacing: 14,
                                      horizontalMargin: 14,
                                      headingRowColor: WidgetStateProperty.all(
                                        isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                                      ),
                                      columns: [
                                        DataColumn(label: Text('Tiêu đề khảo sát', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                        DataColumn(label: Text('Voucher thưởng', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                        DataColumn(label: Text('Trạng thái', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                        DataColumn(label: Text('Đã phát', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                        DataColumn(label: Text('Đã nộp bài', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                        DataColumn(label: Text('Tỷ lệ phản hồi', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                        DataColumn(label: Text('Ngày tạo', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                        DataColumn(label: Text('Thao tác', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                      ],
                                      rows: surveys.map((s) {
                                        return DataRow(
                                          onSelectChanged: (_) => widget.onViewDetail(s),
                                          mouseCursor: WidgetStateProperty.all(SystemMouseCursors.click),
                                          color: WidgetStateProperty.resolveWith<Color?>((Set<WidgetState> states) {
                                            if (states.contains(WidgetState.pressed)) {
                                              return isDark ? AppColors.primary.withValues(alpha: 0.22) : const Color(0xFFDBEAFE);
                                            }
                                            if (states.contains(WidgetState.hovered)) {
                                              return isDark ? const Color(0xFF1E293B).withValues(alpha: 0.6) : const Color(0xFFF8FAFC);
                                            }
                                            return null;
                                          }),
                                          cells: [
                                            // Title & Description Preview
                                            DataCell(
                                              SizedBox(
                                                width: 240,
                                                child: Column(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      s.title,
                                                      style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold, fontSize: 12),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    if (s.description != null && s.description!.isNotEmpty)
                                                      Text(
                                                        s.description!,
                                                        style: TextStyle(color: textSecondary, fontSize: 10),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),

                                            // Reward Voucher
                                            DataCell(_buildVoucherCell(s, isDark)),

                                            // Active Status
                                            DataCell(
                                              StatusBadge(
                                                label: s.isExpired
                                                    ? 'Hết hạn'
                                                    : (!s.isActive
                                                        ? 'Tạm dừng'
                                                        : (s.isUpcoming ? 'Chờ mở' : 'Đang mở')),
                                                isSuccess: !s.isExpired && s.isActive && !s.isUpcoming,
                                                isDanger: s.isExpired,
                                                isWarning: !s.isExpired && !s.isActive,
                                                isInfo: s.isUpcoming,
                                              ),
                                            ),

                                            // Total Assigned
                                            DataCell(Text('${s.totalAssigned}', style: TextStyle(color: textPrimary, fontWeight: FontWeight.w600, fontSize: 12))),

                                            // Total Completed
                                            DataCell(Text('${s.totalCompleted}', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 12))),

                                            // Response Rate & Progress Bar
                                            DataCell(_buildResponseRateCell(s, textPrimary, textSecondary)),

                                              // Created & Expiry At
                                              DataCell(
                                                Column(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      AppDateFormatter.formatDate(s.createdAt),
                                                      style: TextStyle(color: textPrimary, fontSize: 11, fontWeight: FontWeight.w600),
                                                    ),
                                                    if (s.startAt != null)
                                                      Text(
                                                        'Mở: ${AppDateFormatter.formatDateTime(s.startAt!)}',
                                                        style: TextStyle(
                                                          color: s.isUpcoming ? AppColors.info : textSecondary,
                                                          fontSize: 10,
                                                          fontWeight: FontWeight.w500,
                                                        ),
                                                      ),
                                                    if (s.expiredAt != null)
                                                      Text(
                                                        'Hạn: ${AppDateFormatter.formatDate(s.expiredAt!)}',
                                                        style: TextStyle(
                                                          color: s.isExpired ? AppColors.danger : AppColors.warning,
                                                          fontSize: 10,
                                                          fontWeight: FontWeight.w500,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),

                                              // Compact Actions: [⋯] (nhấn trực tiếp vào dòng để xem chi tiết)
                                              DataCell(
                                                PopupMenuButton<String>(
                                                  icon: const Icon(Icons.more_vert_rounded, size: 16),
                                                  tooltip: 'Thao tác',
                                                  enabled: !_isActionBusy,
                                                  padding: EdgeInsets.zero,
                                                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                                  onSelected: (val) => _handleRowAction(val, s, apiService, authProvider.token),
                                                  itemBuilder: (ctx) => [
                                                      if (authProvider.can('Surveys.Update'))
                                                        const PopupMenuItem(
                                                          value: 'EDIT',
                                                          child: Row(
                                                            children: [
                                                              Icon(Icons.edit_outlined, size: 14),
                                                              SizedBox(width: 8),
                                                              Text('Chỉnh sửa', style: TextStyle(fontSize: 12)),
                                                            ],
                                                          ),
                                                        ),
                                                      if (authProvider.can('Surveys.Assign'))
                                                        const PopupMenuItem(
                                                          value: 'ASSIGN',
                                                          child: Row(
                                                            children: [
                                                              Icon(Icons.send_rounded, size: 14),
                                                              SizedBox(width: 8),
                                                              Text('Phát khảo sát', style: TextStyle(fontSize: 12)),
                                                            ],
                                                          ),
                                                        ),
                                                      const PopupMenuItem(
                                                        value: 'STATS',
                                                        child: Row(
                                                          children: [
                                                            Icon(Icons.bar_chart_rounded, size: 14),
                                                            SizedBox(width: 8),
                                                            Text('Xem thống kê', style: TextStyle(fontSize: 12)),
                                                          ],
                                                        ),
                                                      ),
                                                      const PopupMenuItem(
                                                        value: 'EXPORT',
                                                        child: Row(
                                                          children: [
                                                            Icon(Icons.download_rounded, size: 14),
                                                            SizedBox(width: 8),
                                                            Text('Xuất báo cáo (CSV)', style: TextStyle(fontSize: 12)),
                                                          ],
                                                        ),
                                                      ),
                                                      if (authProvider.can('Surveys.Create'))
                                                        const PopupMenuItem(
                                                          value: 'CLONE',
                                                          child: Row(
                                                            children: [
                                                              Icon(Icons.copy_rounded, size: 14),
                                                              SizedBox(width: 8),
                                                              Text('Nhân bản', style: TextStyle(fontSize: 12)),
                                                            ],
                                                          ),
                                                        ),
                                                      if (authProvider.can('Surveys.Update'))
                                                        PopupMenuItem(
                                                          value: 'TOGGLE',
                                                          child: Row(
                                                            children: [
                                                              Icon(s.isActive ? Icons.pause_circle_outline : Icons.play_circle_outline, size: 14),
                                                              const SizedBox(width: 8),
                                                              Text(s.isActive ? 'Tạm dừng nhận bài' : 'Mở lại nộp bài', style: const TextStyle(fontSize: 12)),
                                                            ],
                                                          ),
                                                        ),
                                                      if (authProvider.can('Surveys.Delete'))
                                                        PopupMenuItem(
                                                          value: 'DELETE',
                                                          enabled: !s.hasResponses,
                                                          child: Row(
                                                            children: [
                                                              Icon(Icons.delete_outline_rounded, size: 14, color: !s.hasResponses ? AppColors.danger : Colors.grey),
                                                              const SizedBox(width: 8),
                                                              Text(
                                                                !s.hasResponses ? 'Xóa khảo sát' : 'Xóa (Đã có phản hồi)',
                                                                style: TextStyle(fontSize: 12, color: !s.hasResponses ? AppColors.danger : Colors.grey),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                              ),
                                          ],
                                        );
                                      }).toList(),
                                     ),
                             ),

                            if (result.totalItems > 0)
                              AppPagination(
                                currentPage: _currentPage,
                                totalPages: result.totalPages,
                                totalItems: result.totalItems,
                                itemsPerPage: _itemsPerPage,
                                onPageChanged: (page) {
                                  setState(() {
                                    _currentPage = page;
                                    _loadSurveys();
                                  });
                                },
                                onItemsPerPageChanged: (items) {
                                  setState(() {
                                    _itemsPerPage = items;
                                    _currentPage = 1;
                                    _loadSurveys();
                                  });
                                },
                              ),
                          ],
                        ),
                      ),
              ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildVoucherCell(SurveyAdminList s, bool isDark) {
    if (s.rewardVoucherId == null || (s.rewardVoucherCode == null || s.rewardVoucherCode!.isEmpty)) {
      return Text('Không có phần thưởng', style: TextStyle(color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary, fontSize: 11, fontStyle: FontStyle.italic));
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.confirmation_number_outlined, size: 12, color: AppColors.success),
          const SizedBox(width: 4),
          Text(
            '${s.rewardVoucherCode}',
            style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildResponseRateCell(SurveyAdminList s, Color textPrimary, Color textSecondary) {
    final double rate = s.responseRatePercent.clamp(0.0, 100.0);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${s.responseRatePercent}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.primary)),
            const SizedBox(width: 6),
            Text('(${s.totalCompleted}/${s.totalAssigned})', style: TextStyle(fontSize: 10, color: textSecondary)),
          ],
        ),
        const SizedBox(height: 3),
        SizedBox(
          width: 90,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: rate / 100,
              minHeight: 4,
              backgroundColor: Colors.grey.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(
                rate >= 75 ? AppColors.success : (rate >= 40 ? AppColors.primary : AppColors.warning),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleRowAction(String action, SurveyAdminList s, ApiService apiService, String? token) async {
    if (_isActionBusy) return;

    switch (action) {
      case 'ASSIGN':
        widget.onAssign(s);
        return;
      case 'STATS':
        widget.onViewStats(s.surveyId);
        return;
      case 'DELETE':
        if (s.hasResponses) {
          AppToast.warning(context, 'Không thể xóa khảo sát đã có phản hồi!');
          return;
        }
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Xác nhận xóa bài khảo sát', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            content: Text('Bạn có chắc muốn xóa khảo sát "${s.title}" không?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Xóa Khảo Sát', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
        if (confirm != true || !mounted) return;
        setState(() => _isActionBusy = true);
        try {
          final res = await apiService.deleteSurvey(s.surveyId, token: token);
          if (!mounted) return;
          setState(_loadSurveys);
          if (res.success) {
            AppToast.success(context, res.message.isNotEmpty ? res.message : 'Xóa khảo sát thành công!');
          } else {
            AppToast.error(context, res.message.isNotEmpty ? res.message : 'Xóa khảo sát thất bại!');
          }
        } finally {
          if (mounted) setState(() => _isActionBusy = false);
        }
        return;
      case 'EDIT':
        setState(() => _isActionBusy = true);
        try {
          final detail = await apiService.getSurveyById(s.surveyId, token: token);
          if (!mounted) return;
          if (detail != null) {
            widget.onEdit(detail);
          } else {
            final errMsg = apiService.lastErrorMessage.isNotEmpty
                ? apiService.lastErrorMessage
                : 'Không thể tải chi tiết bài khảo sát để chỉnh sửa.';
            AppToast.error(context, errMsg);
          }
        } finally {
          if (mounted) setState(() => _isActionBusy = false);
        }
        return;
      case 'EXPORT':
        setState(() => _isActionBusy = true);
        try {
          await exportSurveyCsvReport(
            context: context,
            surveyId: s.surveyId,
            apiService: apiService,
            token: token,
          );
        } finally {
          if (mounted) setState(() => _isActionBusy = false);
        }
        return;
      case 'CLONE':
        setState(() => _isActionBusy = true);
        try {
          final res = await apiService.cloneSurvey(s.surveyId, token: token);
          if (!mounted) return;
          setState(_loadSurveys);
          if (res.success) {
            AppToast.success(context, res.message.isNotEmpty ? res.message : 'Nhân bản khảo sát thành công!');
          } else {
            AppToast.error(context, res.message.isNotEmpty ? res.message : 'Nhân bản khảo sát thất bại!');
          }
        } finally {
          if (mounted) setState(() => _isActionBusy = false);
        }
        return;
      case 'TOGGLE':
        setState(() => _isActionBusy = true);
        try {
          final res = await apiService.toggleSurveyActive(s.surveyId, token: token);
          if (!mounted) return;
          if (res) {
            setState(_loadSurveys);
            AppToast.success(context, 'Đã đổi trạng thái khảo sát!');
          } else {
            final errMsg = apiService.lastErrorMessage.isNotEmpty
                ? apiService.lastErrorMessage
                : 'Đổi trạng thái thất bại!';
            AppToast.error(context, errMsg);
          }
        } finally {
          if (mounted) setState(() => _isActionBusy = false);
        }
        return;
    }
  }
}
