import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_tokens.dart';
import '../../core/models/app_user.dart';
import '../../core/models/role.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/utils/app_date_formatter.dart';
import '../../core/utils/search_debounce.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_dropdown.dart';
import '../../core/widgets/app_filter_search_field.dart';
import '../../core/widgets/app_pagination.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/app_toast.dart';
import '../../core/widgets/data_table_container.dart';
import '../../core/widgets/scrollable_table_wrapper.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_bar.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/smooth_loading_wrapper.dart';
import '../../core/widgets/status_badge.dart';

class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final SearchDebounce _searchDebounce = SearchDebounce();
  String _searchQuery = '';
  String _selectedRole = 'Tất cả';
  String _selectedStatus = 'Tất cả';
  int _currentPage = 1;
  int _itemsPerPage = 10;
  late Future<List<AppUser>> _staffFuture;
  List<RoleModel> _availableRoles = [];

  static const Map<String, String> roleLabels = {
    'ADMIN': 'Quản trị viên',
    'WAREHOUSE_STAFF': 'Thủ kho',
    'SALES_STAFF': 'Nhân viên bán hàng',
    'SURVEY_STAFF': 'Nhân viên khảo sát & CRM',
  };

  @override
  void initState() {
    super.initState();
    _loadStaff();
    _loadAssignableRoles();
  }

  void _loadAssignableRoles() {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    apiService.getAssignableRoles(token: token).then((roles) {
      if (mounted && roles.isNotEmpty) {
        setState(() => _availableRoles = roles);
      }
    }).catchError((_) {});
  }

  void _loadStaff() {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    _staffFuture = apiService.getAllEmployees(
      token: token,
      search: _searchQuery,
      throwOnError: true,
    );
  }

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _selectedRole != 'Tất cả' ||
      _selectedStatus != 'Tất cả';

  void _resetFilters() {
    _searchDebounce.cancel();
    final hadSearch = _searchQuery.isNotEmpty;
    setState(() {
      _searchCtrl.clear();
      _searchQuery = '';
      _selectedRole = 'Tất cả';
      _selectedStatus = 'Tất cả';
      _currentPage = 1;
      if (hadSearch) _loadStaff();
    });
  }

  void _applySearchQuery(String query) {
    if (!mounted) return;
    setState(() {
      _searchQuery = query;
      _currentPage = 1;
      _loadStaff();
    });
  }

  @override
  void dispose() {
    _searchDebounce.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _isStaff(AppUser u) {
    return u.role.toUpperCase() != 'USER' || u.roles.any((r) => r.toUpperCase() != 'USER');
  }

  @override
  Widget build(BuildContext context) {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return CachedFutureBuilder<List<AppUser>>(
      future: _staffFuture,
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        final hasData = snapshot.hasData;

        var allUsers = snapshot.data ?? [];
        // Lọc chắc chắn chỉ lấy nhân viên nội bộ
        var staffList = allUsers.where(_isStaff).toList();

        // Lọc vai trò
        if (_selectedRole != 'Tất cả') {
          staffList = staffList.where((u) =>
            u.role.toUpperCase() == _selectedRole.toUpperCase() ||
            u.roles.contains(_selectedRole.toUpperCase())
          ).toList();
        }

        // Lọc trạng thái khóa
        if (_selectedStatus != 'Tất cả') {
          if (_selectedStatus == 'active') {
            staffList = staffList.where((u) => !u.isLocked).toList();
          } else if (_selectedStatus == 'locked') {
            staffList = staffList.where((u) => u.isLocked).toList();
          }
        }

        final totalItems = staffList.length;
        final totalPages = (totalItems / _itemsPerPage).ceil();
        final safePage = _currentPage > totalPages ? (totalPages > 0 ? totalPages : 1) : _currentPage;
        final startIndex = (safePage - 1) * _itemsPerPage;
        final paginatedStaff = totalItems == 0
            ? <AppUser>[]
            : staffList.skip(startIndex).take(_itemsPerPage).toList();

        return Padding(
          padding: const EdgeInsets.all(AppTokens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                title: 'Quản lý nhân viên',
                subtitle: 'Quản lý tài khoản nhân sự nội bộ, phân quyền vai trò (Admin, Sales, Thủ kho, CRM) và bảo mật hệ thống',
                action: authProvider.can('Employees.Create') ? AppButton(
                  label: 'Thêm nhân viên',
                  icon: Icons.person_add_outlined,
                  onPressed: () => _showFormDialog(context, apiService, authProvider.token, null),
                ) : null,
              ),

              FilterBar(
                showResetButton: _hasActiveFilters,
                onResetFilters: _resetFilters,
                searchField: AppFilterSearchField(
                  controller: _searchCtrl,
                  hintText: 'Tìm theo tên nhân viên, username, email, SĐT...',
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
                  AppDropdown<String>(
                    height: 40,
                    value: _selectedRole,
                    items: [
                      const DropdownMenuItem(value: 'Tất cả', child: Text('Tất cả vai trò', overflow: TextOverflow.ellipsis)),
                      if (_availableRoles.isNotEmpty)
                        ..._availableRoles
                            .where((r) => r.roleId.toUpperCase() != 'USER' && r.roleName.toUpperCase() != 'USER')
                            .map((r) {
                              final roleId = r.roleId.toUpperCase();
                              final display = roleLabels[roleId] ?? (r.roleName.isNotEmpty ? r.roleName : roleId);
                              return DropdownMenuItem(
                                value: roleId,
                                child: Text(display, overflow: TextOverflow.ellipsis),
                              );
                            })
                      else
                        ...roleLabels.entries.map((e) => DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value, overflow: TextOverflow.ellipsis),
                            )),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedRole = val;
                          _currentPage = 1;
                        });
                      }
                    },
                  ),
                  AppDropdown<String>(
                    height: 40,
                    value: _selectedStatus,
                    items: const [
                      DropdownMenuItem(value: 'Tất cả', child: Text('Tất cả trạng thái', overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: 'active', child: Text('Đang làm việc / Hoạt động', overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: 'locked', child: Text('Đã khóa tài khoản', overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedStatus = val;
                          _currentPage = 1;
                        });
                      }
                    },
                  ),
                ],
              ),

              Flexible(
                fit: FlexFit.loose,
                child: SmoothLoadingWrapper(
                  isLoading: isLoading,
                  hasData: hasData,
                  initialMinHeight: 380,
                  child: DataTableContainer(
                  child: snapshot.hasError && !hasData
                      ? EmptyState(
                          icon: Icons.error_outline_rounded,
                          title: 'Không thể tải danh sách nhân viên',
                          message: snapshot.error.toString().replaceFirst('Exception: ', ''),
                          action: AppButton(
                            label: 'Thử lại',
                            icon: Icons.refresh_rounded,
                            onPressed: () => setState(() => _loadStaff()),
                          ),
                        )
                      : staffList.isEmpty
                      ? const EmptyState(
                          icon: Icons.badge_outlined,
                          title: 'Không tìm thấy nhân viên nào',
                          message: 'Thử thay đổi từ khóa tìm kiếm hoặc bộ lọc vai trò công tác.',
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ScrollableTableWrapper(
                              child: DataTable(
                                showCheckboxColumn: false,
                                headingRowHeight: 40,
                                dataRowMinHeight: 46,
                                dataRowMaxHeight: 46,
                                columnSpacing: 14,
                                horizontalMargin: 14,
                                headingRowColor: WidgetStateProperty.all(
                                  isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                                ),
                                columns: [
                                  DataColumn(label: Text('Mã NV', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                  DataColumn(label: Text('Họ tên / Tài khoản', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                  DataColumn(label: Text('Email công vụ / Số điện thoại', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                  DataColumn(label: Text('Vai trò & Phân quyền', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                  DataColumn(label: Text('Ngày gia nhập', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                  DataColumn(label: Text('Trạng thái', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                  DataColumn(label: Text('Thao tác', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                                ],
                                rows: paginatedStaff.map((u) {
                                  return DataRow(
                                    onSelectChanged: (_) => _showDetailDialog(context, u),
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
                                      DataCell(Text('NV#${u.id}', style: TextStyle(color: textSecondary, fontWeight: FontWeight.bold, fontSize: 11))),
                                      DataCell(
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            CircleAvatar(
                                              radius: 12,
                                              backgroundColor: u.isLocked
                                                  ? AppColors.danger.withValues(alpha: 0.15)
                                                  : _getPrimaryRoleColor(u).withValues(alpha: 0.15),
                                              child: Text(
                                                u.fullName.isNotEmpty ? u.fullName[0].toUpperCase() : 'S',
                                                style: TextStyle(
                                                  color: u.isLocked ? AppColors.danger : _getPrimaryRoleColor(u),
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Text(u.fullName, style: TextStyle(color: textPrimary, fontWeight: FontWeight.w600, fontSize: 12)),
                                                    if (u.isLocked) ...[
                                                      const SizedBox(width: 4),
                                                      const Tooltip(
                                                        message: 'Tài khoản đang bị khóa',
                                                        child: Icon(Icons.lock_rounded, size: 12, color: AppColors.danger),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                Text('@${u.userName}', style: TextStyle(color: textSecondary, fontSize: 10)),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      DataCell(
                                        Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(u.email, style: TextStyle(color: textPrimary, fontSize: 12)),
                                            if (u.phone.isNotEmpty)
                                              Text(u.phone, style: TextStyle(color: textSecondary, fontSize: 11)),
                                          ],
                                        ),
                                      ),
                                      DataCell(_buildRolesBadges(u)),
                                      DataCell(
                                        Text(AppDateFormatter.formatDate(u.createdAt), style: TextStyle(color: textSecondary, fontSize: 11)),
                                      ),
                                      DataCell(
                                        StatusBadge(
                                          label: u.isLocked ? 'Đã khóa' : 'Hoạt động',
                                          isSuccess: !u.isLocked,
                                          isDanger: u.isLocked,
                                        ),
                                      ),
                                      DataCell(
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: Icon(Icons.visibility_outlined, size: 15, color: textSecondary),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                                              tooltip: 'Xem thông tin nhân viên',
                                              onPressed: () => _showDetailDialog(context, u),
                                            ),                                            if (authProvider.can('Employees.Update') || authProvider.can('Employees.AssignRoles'))
                                              IconButton(
                                                icon: Icon(Icons.manage_accounts_outlined, size: 15, color: textSecondary),
                                                padding: EdgeInsets.zero,
                                                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                                                tooltip: authProvider.can('Employees.Update') && authProvider.can('Employees.AssignRoles')
                                                    ? 'Phân quyền & Sửa thông tin'
                                                    : (authProvider.can('Employees.AssignRoles') ? 'Phân vai trò nhân viên' : 'Sửa thông tin nhân viên'),
                                                onPressed: () => _showFormDialog(context, apiService, authProvider.token, u),
                                              ),
                                            if (authProvider.can('Employees.Lock'))
                                              IconButton(
                                                icon: Icon(
                                                  u.isLocked ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                                                  size: 15,
                                                  color: u.isLocked ? AppColors.success : AppColors.danger,
                                                ),
                                                padding: EdgeInsets.zero,
                                                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                                                tooltip: u.isLocked ? 'Mở khóa tài khoản' : 'Khóa tài khoản nhân viên',
                                                onPressed: () => _confirmToggleActive(context, apiService, authProvider.token, u),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                }).toList(),
                              ),
                            ),
                            if (totalItems > 0)
                              AppPagination(
                                currentPage: safePage,
                                totalPages: totalPages,
                                totalItems: totalItems,
                                itemsPerPage: _itemsPerPage,
                                onPageChanged: (page) => setState(() => _currentPage = page),
                                onItemsPerPageChanged: (items) {
                                  setState(() {
                                    _itemsPerPage = items;
                                    _currentPage = 1;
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

  Color _getPrimaryRoleColor(AppUser u) {
    if (u.roles.contains('ADMIN') || u.role == 'ADMIN') return AppColors.danger;
    if (u.roles.contains('WAREHOUSE_STAFF') || u.role == 'WAREHOUSE_STAFF') return Colors.blue;
    if (u.roles.contains('SALES_STAFF') || u.role == 'SALES_STAFF') return AppColors.success;
    if (u.roles.contains('SURVEY_STAFF') || u.role == 'SURVEY_STAFF') return Colors.purple;
    return AppColors.primary;
  }

  String _getRolesDisplay(AppUser u) {
    final list = u.roles.isNotEmpty ? u.roles : [u.role];
    return list.map((r) {
      final found = _availableRoles.where((ar) => ar.roleId.toUpperCase() == r.toUpperCase()).firstOrNull;
      if (found != null && found.roleName.isNotEmpty) return found.roleName;
      return roleLabels[r] ?? r;
    }).join(', ');
  }

  Widget _buildRolesBadges(AppUser u) {
    final rolesList = u.roles.isNotEmpty ? u.roles : [u.role];
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: rolesList.map((r) {
        Color badgeColor = AppColors.primary;
        String label = r;

        switch (r.toUpperCase()) {
          case 'ADMIN':
            badgeColor = AppColors.danger;
            label = 'Quản trị viên';
            break;
          case 'WAREHOUSE_STAFF':
            badgeColor = Colors.blue;
            label = 'Thủ kho';
            break;
          case 'SALES_STAFF':
            badgeColor = AppColors.success;
            label = 'Bán hàng';
            break;
          case 'SURVEY_STAFF':
            badgeColor = Colors.purple;
            label = 'Khảo sát & CRM';
            break;
          default:
            label = r;
        }

        return StatusBadge(
          label: label,
          color: badgeColor,
          backgroundColor: badgeColor.withValues(alpha: 0.12),
        );
      }).toList(),
    );
  }

  void _showDetailDialog(BuildContext context, AppUser user) {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
        final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
        final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

        return AlertDialog(
          backgroundColor: cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          title: Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: _getPrimaryRoleColor(user).withValues(alpha: 0.15),
                child: Text(
                  user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'S',
                  style: TextStyle(color: _getPrimaryRoleColor(user), fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Hồ Sơ Nhân Sự: ${user.fullName}',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow(Icons.badge_outlined, 'Mã nhân viên', 'NV#${user.id}', textPrimary, textSecondary),
                const SizedBox(height: 10),
                _buildDetailRow(Icons.account_circle_outlined, 'Tên tài khoản', '@${user.userName}', textPrimary, textSecondary),
                const SizedBox(height: 10),
                _buildDetailRow(Icons.email_outlined, 'Email công vụ', user.email, textPrimary, textSecondary),
                const SizedBox(height: 10),
                _buildDetailRow(Icons.phone_outlined, 'Số điện thoại', user.phone.isNotEmpty ? user.phone : 'Chưa cập nhật', textPrimary, textSecondary),
                const SizedBox(height: 10),
                _buildDetailRow(
                  Icons.admin_panel_settings_outlined,
                  'Vai trò đảm nhiệm',
                  _getRolesDisplay(user),
                  _getPrimaryRoleColor(user),
                  textSecondary,
                  isBoldValue: true,
                ),
                const SizedBox(height: 10),
                _buildDetailRow(Icons.calendar_today_outlined, 'Ngày gia nhập', AppDateFormatter.formatDate(user.createdAt), textPrimary, textSecondary),
                const SizedBox(height: 10),
                _buildDetailRow(Icons.shield_outlined, 'Trạng thái', user.isLocked ? 'Đã bị tạm khóa' : 'Đang làm việc', user.isLocked ? AppColors.danger : AppColors.success, textSecondary),
              ],
            ),
          ),
          actions: [
            AppButton(label: 'Đóng', variant: AppButtonVariant.outline, onPressed: () => Navigator.pop(ctx)),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, Color valueColor, Color labelColor, {bool isBoldValue = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: labelColor),
        const SizedBox(width: 10),
        SizedBox(width: 140, child: Text(label, style: TextStyle(fontSize: 12, color: labelColor, fontWeight: FontWeight.w500))),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 12, color: valueColor, fontWeight: isBoldValue ? FontWeight.bold : FontWeight.w600),
          ),
        ),
      ],
    );
  }

  void _showFormDialog(BuildContext context, ApiService apiService, String? token, AppUser? existing) {
    final isEditing = existing != null;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final canUpdateInfo = !isEditing || authProvider.can('Employees.Update');
    final canAssignRoles = !isEditing || authProvider.can('Employees.AssignRoles');
    final canLock = isEditing && authProvider.can('Employees.Lock');

    final formKey = GlobalKey<FormState>();
    final fullNameCtrl = TextEditingController(text: isEditing ? existing.fullName : '');
    final userNameCtrl = TextEditingController(text: isEditing ? existing.userName : '');
    final emailCtrl = TextEditingController(text: isEditing ? existing.email : '');
    final phoneCtrl = TextEditingController(text: isEditing ? existing.phone : '');
    final passwordCtrl = TextEditingController();
    final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    final phoneRegex = RegExp(r'^[0-9+\-\s()]{8,15}$');

    final List<String> originalRoles = isEditing
        ? (existing.roles.isNotEmpty ? List<String>.from(existing.roles) : [existing.role])
        : const [];
    final List<String> selectedRoles = isEditing
        ? List<String>.from(originalRoles)
        : ['SALES_STAFF'];

    bool isLocked = isEditing ? existing.isLocked : false;

    final Map<String, String> availableStaffRoles = {
      'SALES_STAFF': 'Nhân viên bán hàng (SALES_STAFF)',
      'WAREHOUSE_STAFF': 'Thủ kho (WAREHOUSE_STAFF)',
      'SURVEY_STAFF': 'Nhân viên khảo sát & CRM (SURVEY_STAFF)',
      'ADMIN': 'Quản trị viên toàn hệ thống (ADMIN)',
    };

    for (final r in _availableRoles) {
      if (r.roleId.toUpperCase() != 'USER' && !availableStaffRoles.containsKey(r.roleId)) {
        availableStaffRoles[r.roleId] = '${r.roleName} (${r.roleId})';
      }
    }
    for (final r in selectedRoles) {
      if (!availableStaffRoles.containsKey(r)) {
        availableStaffRoles[r] = r;
      }
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final isDark = Provider.of<ThemeProvider>(dialogCtx).isDarkMode;
          final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
          final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

          return AlertDialog(
            backgroundColor: cardBg,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            title: Text(
              isEditing
                  ? (canUpdateInfo && canAssignRoles
                      ? 'Sửa & phân quyền: ${existing.fullName}'
                      : (canAssignRoles ? 'Phân vai trò: ${existing.fullName}' : 'Sửa nhân viên: ${existing.fullName}'))
                  : 'Thêm nhân viên mới',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: textPrimary),
            ),
            content: SizedBox(
              width: 560,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AppTextField(
                              controller: fullNameCtrl,
                              labelText: 'Họ và tên nhân viên (*)',
                              readOnly: !canUpdateInfo,
                              validator: (val) {
                                final v = val?.trim() ?? '';
                                if (v.isEmpty) return 'Họ và tên không được để trống.';
                                if (v.length > 100) return 'Họ và tên tối đa 100 ký tự.';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppTextField(
                              controller: userNameCtrl,
                              labelText: 'Tên đăng nhập / Username (*)',
                              readOnly: isEditing,
                              validator: (val) {
                                final v = val?.trim() ?? '';
                                if (v.isEmpty) return 'Tên đăng nhập không được để trống.';
                                if (v.length < 3 || v.length > 50) return 'Tên đăng nhập từ 3 đến 50 ký tự.';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AppTextField(
                              controller: emailCtrl,
                              labelText: 'Email công vụ (*)',
                              readOnly: !canUpdateInfo,
                              keyboardType: TextInputType.emailAddress,
                              validator: (val) {
                                final v = val?.trim() ?? '';
                                if (v.isEmpty) return 'Email không được để trống.';
                                if (v.length > 100) return 'Email tối đa 100 ký tự.';
                                if (!emailRegex.hasMatch(v)) return 'Định dạng email không hợp lệ.';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppTextField(
                              controller: phoneCtrl,
                              labelText: 'Số điện thoại liên lạc',
                              readOnly: !canUpdateInfo,
                              keyboardType: TextInputType.phone,
                              validator: (val) {
                                final v = val?.trim() ?? '';
                                if (v.isEmpty) return null;
                                if (v.length > 15) return 'Số điện thoại tối đa 15 ký tự.';
                                if (!phoneRegex.hasMatch(v)) return 'Số điện thoại không đúng định dạng.';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      if (!isEditing) ...[
                        const SizedBox(height: 12),
                        AppTextField(
                          controller: passwordCtrl,
                          labelText: 'Mật khẩu khởi tạo (*)',
                          obscureText: true,
                          validator: (val) {
                            final v = val?.trim() ?? '';
                            if (v.isEmpty) return 'Mật khẩu không được để trống.';
                            if (v.length < 6) return 'Mật khẩu phải từ 6 ký tự trở lên.';
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        'Phân Quyền Vai Trò (Được chọn nhiều vai trò):',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textPrimary),
                      ),
                      if (isEditing && !canAssignRoles) ...[
                        const SizedBox(height: 4),
                        const Text(
                          'Bạn không có quyền Phân vai trò nhân viên (Employees.AssignRoles) nên không thể thay đổi danh sách vai trò.',
                          style: TextStyle(fontSize: 11, color: AppColors.warning),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Column(
                          children: availableStaffRoles.entries.map((e) {
                            final isChecked = selectedRoles.contains(e.key);
                            return CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                e.value,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: e.key == 'ADMIN' ? FontWeight.bold : FontWeight.normal,
                                  color: e.key == 'ADMIN' ? AppColors.danger : textPrimary,
                                ),
                              ),
                              value: isChecked,
                              activeColor: e.key == 'ADMIN' ? AppColors.danger : AppColors.primary,
                              onChanged: canAssignRoles
                                  ? (val) {
                                      setDialogState(() {
                                        if (val == true) {
                                          selectedRoles.add(e.key);
                                        } else {
                                          if (selectedRoles.length > 1) {
                                            selectedRoles.remove(e.key);
                                          } else {
                                            AppToast.warning(context, 'Nhân viên phải có ít nhất 1 vai trò');
                                          }
                                        }
                                      });
                                    }
                                  : null,
                            );
                          }).toList(),
                        ),
                      ),
                      if (canLock) ...[
                        const SizedBox(height: 10),
                        SwitchListTile(
                          title: const Text('Khóa tài khoản này', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                          subtitle: const Text('Nhân viên bị khóa sẽ không thể đăng nhập trang quản trị', style: TextStyle(fontSize: 11)),
                          value: isLocked,
                          activeThumbColor: AppColors.danger,
                          onChanged: (val) => setDialogState(() => isLocked = val),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              AppButton(label: 'Hủy', variant: AppButtonVariant.outline, onPressed: () => Navigator.pop(ctx)),
              AppButton(
                label: isEditing ? 'Lưu thay đổi' : 'Thêm nhân viên',
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;

                  final user = AppUser(
                    id: isEditing ? existing.id : DateTime.now().millisecondsSinceEpoch.toString(),
                    userName: userNameCtrl.text.trim(),
                    fullName: fullNameCtrl.text.trim(),
                    email: emailCtrl.text.trim(),
                    role: selectedRoles.first,
                    roles: selectedRoles,
                    status: isLocked ? 'Tạm khóa' : 'Hoạt động',
                    isLocked: isLocked,
                    phone: phoneCtrl.text.trim(),
                    createdAt: isEditing ? existing.createdAt : DateTime.now(),
                  );

                  ApiResult res;
                  if (!isEditing) {
                    res = await apiService.createEmployee(user, passwordCtrl.text.trim(), token: token);
                  } else {
                    String lastMsg = 'Cập nhật nhân viên thành công!';
                    bool allOk = true;

                    if (canUpdateInfo) {
                      final infoRes = await apiService.updateEmployee(user, token: token);
                      if (!infoRes.success) {
                        allOk = false;
                        lastMsg = infoRes.message;
                      } else if (infoRes.message.isNotEmpty) {
                        lastMsg = infoRes.message;
                      }
                    }

                    if (allOk && canAssignRoles) {
                      final oldSet = originalRoles.map((e) => e.trim().toUpperCase()).toSet();
                      final newSet = selectedRoles.map((e) => e.trim().toUpperCase()).toSet();
                      if (oldSet.length != newSet.length || !oldSet.containsAll(newSet)) {
                        final roleRes = await apiService.updateEmployeeRoles(existing.id, selectedRoles, token: token);
                        if (!roleRes.success) {
                          allOk = false;
                          lastMsg = roleRes.message;
                        } else if (!canUpdateInfo && roleRes.message.isNotEmpty) {
                          lastMsg = roleRes.message;
                        }
                      }
                    }

                    if (allOk && canLock && isLocked != existing.isLocked) {
                      final lockOk = await apiService.toggleEmployeeLock(existing.id, isLocked: isLocked, token: token);
                      if (!lockOk) {
                        allOk = false;
                        lastMsg = apiService.lastErrorMessage.isNotEmpty
                            ? apiService.lastErrorMessage
                            : 'Cập nhật trạng thái khóa thất bại!';
                      }
                    }

                    res = ApiResult(success: allOk, message: lastMsg);
                  }

                  if (ctx.mounted) {
                    if (res.success) {
                      Navigator.pop(ctx);
                      if (mounted) {
                        setState(() => _loadStaff());
                        AppToast.success(context, res.message.isNotEmpty ? res.message : 'Thao tác thành công!');
                      }
                    } else {
                      final errMsg = res.message.isNotEmpty
                          ? res.message
                          : (apiService.lastErrorMessage.isNotEmpty
                              ? apiService.lastErrorMessage
                              : 'Thao tác thất bại!');
                      AppToast.error(ctx, errMsg);
                    }
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmToggleActive(BuildContext context, ApiService apiService, String? token, AppUser user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(user.isLocked ? 'Mở khóa tài khoản' : 'Khóa tài khoản'),
        content: Text('Bạn có chắc chắn muốn ${user.isLocked ? 'mở khóa' : 'khóa'} tài khoản nhân viên "${user.fullName}" không?'),
        actions: [
          AppButton(label: 'Hủy', variant: AppButtonVariant.outline, onPressed: () => Navigator.pop(ctx)),
          AppButton(
            label: user.isLocked ? 'Mở khóa' : 'Khóa ngay',
            variant: user.isLocked ? AppButtonVariant.primary : AppButtonVariant.danger,
            onPressed: () async {
              Navigator.pop(ctx);
              final willLock = !user.isLocked;
              final success = await apiService.toggleEmployeeLock(user.id, isLocked: willLock, token: token);
              if (context.mounted) {
                final msg = willLock ? 'Đã khóa tài khoản nhân viên thành công!' : 'Đã mở khóa tài khoản nhân viên thành công!';
                final errMsg = apiService.lastErrorMessage.isNotEmpty ? apiService.lastErrorMessage : 'Thao tác thất bại!';
                if (success) {
                  AppToast.success(context, msg);
                } else {
                  AppToast.error(context, errMsg);
                }
                setState(() => _loadStaff());
              }
            },
          ),
        ],
      ),
    );
  }
}
