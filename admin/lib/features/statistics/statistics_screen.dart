import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_tokens.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/advanced_filter_widgets.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_dropdown.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/app_toast.dart';
import '../../core/widgets/app_toggle_group.dart';
import '../../core/widgets/page_header.dart';
import 'controllers/statistics_controller.dart';
import 'models/statistics_models.dart';
import 'widgets/category_sales_matrix_view.dart';
import 'widgets/financial_matrix_view.dart';
import 'widgets/product_sales_matrix_view.dart';
import 'widgets/staff_sales_matrix_view.dart';

/// Màn hình Thống kê Kinh doanh Đa chiều (Multi-dimensional Pivot Statistics)
/// Hoàn toàn loại bỏ mock data, tính toán 100% từ Database thực tế (PostgreSQL 17)
class StatisticsScreen extends StatefulWidget {
  final int initialTabIndex;

  const StatisticsScreen({super.key, this.initialTabIndex = 0});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late final StatisticsController _controller;
  bool _isExportingExcel = false;
  bool _isExportingPdf = false;
  bool _hasInitialized = false;

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _minAmountController = TextEditingController();
  final TextEditingController _maxAmountController = TextEditingController();
  Timer? _searchDebounce;
  bool _isAdvancedFilterOpen = false;

  @override
  void initState() {
    super.initState();
    final initialTab =
        widget.initialTabIndex == 4 ? 2 : widget.initialTabIndex.clamp(0, 3);
    _controller = StatisticsController(apiService: ApiService());
    _controller.addListener(_onControllerChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.isAdmin && !_hasInitialized) {
        _hasInitialized = true;
        _controller.initialize(
          initialTabIndex: initialTab,
          token: authProvider.token,
        );
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _minAmountController.dispose();
    _maxAmountController.dispose();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _triggerSearch(
    String? token, {
    String? category,
    String? matchMode,
    bool immediate = false,
  }) {
    _searchDebounce?.cancel();
    void run() {
      if (!mounted) return;
      _controller.searchStatistics(
        searchQuery: _searchController.text,
        category: category ?? _controller.selectedCategory,
        matchMode: matchMode ?? _controller.matchMode,
        minAmount: _parseAmount(_minAmountController.text),
        maxAmount: _parseAmount(_maxAmountController.text),
        updateMin: true,
        updateMax: true,
        token: token,
      );
    }

    if (immediate) {
      run();
    } else {
      _searchDebounce = Timer(const Duration(milliseconds: 350), run);
    }
  }

  double? _parseAmount(String text) {
    final clean = text.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(clean);
  }

  bool get _hasAmountFilter =>
      _minAmountController.text.trim().isNotEmpty ||
      _maxAmountController.text.trim().isNotEmpty;

  bool _hasActiveFilters(int tabIndex) =>
      _searchController.text.isNotEmpty ||
      _hasAmountFilter ||
      (tabIndex == 2 && _controller.selectedCategory != 'ALL');

  int _activeFilterCount(int tabIndex) {
    int count = 0;
    if (tabIndex == 2 && _controller.selectedCategory != 'ALL') count++;
    if (_hasAmountFilter) count++;
    return count;
  }

  void _resetFilters() {
    _searchDebounce?.cancel();
    setState(() {
      _searchController.clear();
      _minAmountController.clear();
      _maxAmountController.clear();
    });
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    _controller.resetSearch(token: token);
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  Future<String?> _saveExportBytes(
    Uint8List bytes,
    String fileName,
    String extension,
  ) async {
    try {
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Lưu báo cáo thống kê',
        fileName: fileName,
        bytes: bytes,
        type: FileType.custom,
        allowedExtensions: [extension],
      );
      if (savedUri == null) return null;
      final file = File.fromUri(savedUri);
      if (!await file.exists() || await file.length() == 0) {
        await file.writeAsBytes(bytes, flush: true);
      }
      return file.path;
    } catch (_) {
      final home = Platform.environment['USERPROFILE'] ??
          Platform.environment['HOME'] ??
          '.';
      final sep = Platform.pathSeparator;
      final file = File('$home${sep}Downloads$sep$fileName');
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    }
  }

  Future<void> _exportFromBackend({
    required String format,
    required String successPrefix,
    required String errorPrefix,
  }) async {
    if (_isExportingExcel || _isExportingPdf) return;
    setState(() {
      if (format == 'xlsx') {
        _isExportingExcel = true;
      } else {
        _isExportingPdf = true;
      }
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final downloaded = await ApiService().downloadStatisticsExport(
        year: _controller.toYear,
        compareEndYear: _controller.toYear,
        format: format,
        token: authProvider.token,
      );

      final path = await _saveExportBytes(
        downloaded.bytes,
        downloaded.fileName,
        format,
      );
      if (mounted && path != null) {
        AppToast.success(context, '$successPrefix: $path');
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, '$errorPrefix: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          if (format == 'xlsx') {
            _isExportingExcel = false;
          } else {
            _isExportingPdf = false;
          }
        });
      }
    }
  }

  Future<void> _exportFullAnnualExcel() => _exportFromBackend(
        format: 'xlsx',
        successPrefix: 'Đã xuất Excel tổng hợp 4 sheet thành công',
        errorPrefix: 'Xuất báo cáo Excel tổng hợp thất bại',
      );

  Future<void> _exportFullAnnualPdf() => _exportFromBackend(
        format: 'pdf',
        successPrefix: 'Đã xuất PDF tổng hợp 4 mục thành công',
        errorPrefix: 'Xuất báo cáo PDF tổng hợp thất bại',
      );

  Widget _buildExportButton({
    required String label,
    required String tooltip,
    required IconData icon,
    required bool isPrimary,
    required bool isLoading,
    required bool isDisabled,
    required bool isDark,
    required VoidCallback onPressed,
  }) {
    final bgColor = isPrimary
        ? (isDisabled ? AppColors.primary.withValues(alpha: 0.45) : AppColors.primary)
        : (isDark ? AppColors.darkCard : Colors.white);
    final fgColor = isPrimary
        ? Colors.white
        : (isDisabled
            ? (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary)
                .withValues(alpha: 0.5)
            : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary));
    final borderSideColor = isPrimary
        ? Colors.transparent
        : (isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: (!isDisabled && !isLoading) ? onPressed : null,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: borderSideColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLoading)
                  SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: fgColor,
                    ),
                  )
                else
                  Icon(icon, size: 16, color: fgColor),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: fgColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton({
    required int index,
    required String label,
    required IconData icon,
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final isSelected = _controller.selectedTabIndex == index;
    return InkWell(
      onTap: () {
        final token = Provider.of<AuthProvider>(context, listen: false).token;
        _controller.selectTab(index, token: token);
      },
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF0F172A) : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? AppColors.primary : textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primary : textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExecutiveKpiSection({
    required FinancialSummaryKpi kpi,
    required int fromYear,
    required int toYear,
    required bool isDark,
    required Color cardBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final yearSuffix = fromYear == toYear ? '$toYear' : '$fromYear - $toYear';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 780;

        final cards = [
          _StatisticsKpiCard(
            title: 'Doanh thu bán hàng ($yearSuffix)',
            value: NumberDisplayFormatter.format(kpi.totalRevenue),
            subtitle: kpi.revenueGrowthRate != null
                ? 'So với năm ${toYear - 1}: ${kpi.revenueGrowthRate! >= 0 ? '+' : ''}${kpi.revenueGrowthRate!.toStringAsFixed(1)}%'
                : 'Đơn hàng hoàn thành',
            icon: Icons.payments_outlined,
            iconColor: AppColors.success,
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          _StatisticsKpiCard(
            title: 'Giá vốn hàng bán ($yearSuffix)',
            value: NumberDisplayFormatter.format(kpi.cogs),
            subtitle: 'Giá vốn của hàng đã bán',
            icon: Icons.receipt_long_outlined,
            iconColor: AppColors.chartCost,
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          _StatisticsKpiCard(
            title: 'Chi phí nhập hàng ($yearSuffix)',
            value: NumberDisplayFormatter.format(kpi.totalImportCost),
            subtitle: 'Phiếu nhập kho hoàn tất',
            icon: Icons.inventory_2_outlined,
            iconColor: const Color(0xFFF59E0B),
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          _StatisticsKpiCard(
            title: 'Lợi nhuận gộp ($yearSuffix)',
            value: NumberDisplayFormatter.format(kpi.grossProfit),
            subtitle: 'Biên lợi nhuận gộp: ${kpi.profitMargin.toStringAsFixed(1)}%',
            icon: Icons.account_balance_wallet_outlined,
            iconColor: kpi.grossProfit >= 0 ? const Color(0xFF2563EB) : AppColors.danger,
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
        ];

        if (isWide) {
          return Row(
            children: cards
                .map(
                  (c) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: c,
                    ),
                  ),
                )
                .toList(),
          );
        }

        return Column(
          children: cards
              .map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: c,
                ),
              )
              .toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    if (!authProvider.isAdmin) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline_rounded, size: 48, color: AppColors.warning),
              SizedBox(height: 12),
              Text(
                'Truy cập bị từ chối: Chỉ Quản trị viên (Admin) mới có quyền xem Thống kê.',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    }
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderColor = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final tabBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);

    final selectedTabIndex = _controller.selectedTabIndex;
    final fromYear = _controller.fromYear;
    final toYear = _controller.toYear;
    final groupBy = _controller.groupBy;
    final periodLabels = _controller.periodLabels;
    final availableYears = _controller.availableYears;
    final yearOptions = (<int>{...availableYears, fromYear, toYear}.toList()
      ..sort((a, b) => b.compareTo(a)));
    final isCurrentLoading = _controller.isCurrentTabLoading;
    final currentTabError = _controller.tabError(selectedTabIndex);

    final financialRows = _controller.financialRows;
    final financialKpi = _controller.financialKpi;
    final staffRows = _controller.staffRows;
    final productQuarterlyRows = _controller.productQuarterlyRows;
    final categoryRows = _controller.categoryRows;
    final token = authProvider.token;

    final productCategories = (_controller.availableCategories.isNotEmpty
            ? _controller.availableCategories
            : <String>{
                for (final p in productQuarterlyRows)
                  if (p.categoryName.trim().isNotEmpty && p.categoryName.trim() != 'ALL')
                    p.categoryName.trim(),
              }.toList())
        .toList()
      ..sort((a, b) => a.compareTo(b));
    final categoryOptions = ['ALL', ...productCategories];
    final effectiveCategory =
        categoryOptions.contains(_controller.selectedCategory)
            ? _controller.selectedCategory
            : 'ALL';
    final minAmt = _parseAmount(_minAmountController.text);
    final maxAmt = _parseAmount(_maxAmountController.text);
    final isRangeInvalid =
        minAmt != null && maxAmt != null && minAmt > maxAmt;
    final searchHint = switch (selectedTabIndex) {
      1 => 'Tìm theo mã hoặc tên nhân viên...',
      2 => 'Tìm theo tên, SKU...',
      3 => 'Tìm loại sản phẩm, mã...',
      _ => 'Tìm kiếm...',
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tiêu đề trang đồng nhất hoàn toàn với toàn bộ hệ thống (PageHeader)
          PageHeader(
            title: 'Quản lý thống kê',
            subtitle: 'Theo dõi, phân tích báo cáo ma trận kinh doanh, nhân viên, sản phẩm và ngành hàng',
            action: Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 112,
                  child: AppDropdown<int>(
                    value: fromYear,
                    labelText: 'Từ năm',
                    items: yearOptions
                        .map((y) => DropdownMenuItem<int>(
                              value: y,
                              child: Text('$y'),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        _controller.updatePeriod(fromYear: val, token: token);
                      }
                    },
                  ),
                ),
                SizedBox(
                  width: 112,
                  child: AppDropdown<int>(
                    value: toYear,
                    labelText: 'Đến năm',
                    items: yearOptions
                        .map((y) => DropdownMenuItem<int>(
                              value: y,
                              child: Text('$y'),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        _controller.updatePeriod(toYear: val, token: token);
                      }
                    },
                  ),
                ),
                SizedBox(
                  width: 122,
                  child: AppDropdown<String>(
                    value: groupBy,
                    labelText: 'Gộp theo',
                    items: const [
                      DropdownMenuItem(value: 'year', child: Text('Năm')),
                      DropdownMenuItem(value: 'quarter', child: Text('Quý')),
                      DropdownMenuItem(value: 'month', child: Text('Tháng')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        _controller.updatePeriod(groupBy: val, token: token);
                      }
                    },
                  ),
                ),
                _buildExportButton(
                  label: 'Xuất Excel',
                  tooltip: 'Xuất báo cáo tổng hợp cả 4 tab (.xlsx)',
                  icon: Icons.table_chart_outlined,
                  isPrimary: false,
                  isLoading: _isExportingExcel,
                  isDisabled: isCurrentLoading || _isExportingPdf,
                  isDark: isDark,
                  onPressed: _exportFullAnnualExcel,
                ),
                _buildExportButton(
                  label: 'Xuất PDF',
                  tooltip: 'Xuất báo cáo tổng hợp cả 4 tab (.pdf)',
                  icon: Icons.picture_as_pdf_outlined,
                  isPrimary: true,
                  isLoading: _isExportingPdf,
                  isDisabled: isCurrentLoading || _isExportingExcel,
                  isDark: isDark,
                  onPressed: _exportFullAnnualPdf,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),

          // 3 Thẻ KPI điều hành luôn nằm phía trên các Tab thống kê
          _buildExecutiveKpiSection(
            kpi: financialKpi,
            fromYear: fromYear,
            toYear: toYear,
            isDark: isDark,
            cardBg: isDark ? AppColors.darkCard : Colors.white,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          const SizedBox(height: AppTokens.space16),

          // Thanh chuyển Tab phân hệ thống kê + Tìm kiếm & Bộ lọc nâng cao ngay phía sau
          Wrap(
            spacing: AppTokens.space12,
            runSpacing: AppTokens.space12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: tabBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: borderColor, width: 0.8),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildTabButton(
                        index: 0,
                        label: 'Hoạt động kinh doanh',
                        icon: Icons.account_balance_wallet_rounded,
                        isDark: isDark,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                      _buildTabButton(
                        index: 1,
                        label: 'Doanh số nhân viên',
                        icon: Icons.badge_rounded,
                        isDark: isDark,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                      _buildTabButton(
                        index: 2,
                        label: 'Doanh số sản phẩm',
                        icon: Icons.inventory_2_rounded,
                        isDark: isDark,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                      _buildTabButton(
                        index: 3,
                        label: 'Doanh số loại sản phẩm',
                        icon: Icons.category_rounded,
                        isDark: isDark,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              if (selectedTabIndex != 0) ...[
                SizedBox(
                  width: 250,
                  height: 40,
                  child: TextField(
                    controller: _searchController,
                    style: TextStyle(color: textPrimary, fontSize: 13),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: searchHint,
                      hintStyle: TextStyle(
                        color: textSecondary.withValues(alpha: 0.75),
                        fontSize: 13,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: textSecondary,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 16),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                                _triggerSearch(token, immediate: true);
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF0F172A)
                          : const Color(0xFFFFFFFF),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.4,
                        ),
                      ),
                    ),
                    onChanged: (_) {
                      setState(() {});
                      _triggerSearch(token);
                    },
                  ),
                ),
                FilterToggleButton(
                  isOpen: _isAdvancedFilterOpen,
                  activeCount: _activeFilterCount(selectedTabIndex),
                  onPressed: () => setState(
                    () => _isAdvancedFilterOpen = !_isAdvancedFilterOpen,
                  ),
                ),
                if (_hasActiveFilters(selectedTabIndex))
                  FilterResetIconButton(onPressed: _resetFilters),
              ],
            ],
          ),
          if (selectedTabIndex != 0)
            CollapsibleFilterSection(
              isOpen: _isAdvancedFilterOpen,
              openPadding: const EdgeInsets.only(top: AppTokens.space12),
              child: AdvancedFilterContainer(
                title: 'Bộ lọc nâng cao',
                activeCount: _activeFilterCount(selectedTabIndex),
                canReset: _activeFilterCount(selectedTabIndex) > 0,
                onReset: _resetFilters,
                onClose: () => setState(() => _isAdvancedFilterOpen = false),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    Widget buildAmountPill({
                      required TextEditingController controller,
                      required String hintText,
                    }) {
                      return Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkBackground
                              : AppColors.lightCard,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: isRangeInvalid ? AppColors.danger : borderColor,
                            width: 1.1,
                          ),
                        ),
                        child: TextField(
                          controller: controller,
                          keyboardType: TextInputType.number,
                          inputFormatters: [CurrencyInputFormatter()],
                          textAlignVertical: TextAlignVertical.center,
                          style: TextStyle(color: textPrimary, fontSize: 13),
                          decoration: InputDecoration(
                            isCollapsed: true,
                            hintText: hintText,
                            hintStyle: TextStyle(
                              color: textSecondary,
                              fontSize: 12.5,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                          ),
                          onChanged: (_) {
                            setState(() {});
                            _triggerSearch(token);
                          },
                        ),
                      );
                    }

                    final minField = buildAmountPill(
                      controller: _minAmountController,
                      hintText: 'Từ mức (VNĐ)',
                    );
                    final maxField = buildAmountPill(
                      controller: _maxAmountController,
                      hintText: 'Đến mức (VNĐ)',
                    );

                    final categoryDropdown = selectedTabIndex == 2
                        ? AppDropdown<String>(
                            value: effectiveCategory,
                            labelText: 'Loại sản phẩm',
                            items: categoryOptions
                                .map(
                                  (cat) => DropdownMenuItem<String>(
                                    value: cat,
                                    child: Text(
                                      cat == 'ALL'
                                          ? 'Tất cả loại sản phẩm'
                                          : cat,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                _triggerSearch(
                                  token,
                                  category: val,
                                  immediate: true,
                                );
                              }
                            },
                          )
                        : null;

                    final matchModePill = selectedTabIndex == 2
                        ? AppToggleGroup<String>(
                            value: _controller.matchMode,
                            isDark: isDark,
                            compact: true,
                            items: const [
                              AppToggleGroupItem<String>(
                                value: 'AND',
                                label: 'AND',
                                accentColor: AppColors.primary,
                              ),
                              AppToggleGroupItem<String>(
                                value: 'OR',
                                label: 'OR',
                                accentColor: AppColors.warning,
                              ),
                            ],
                            onChanged: (nextMode) {
                              _triggerSearch(
                                token,
                                matchMode: nextMode,
                                immediate: true,
                              );
                            },
                          )
                        : null;

                    if (constraints.maxWidth >= 680) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (categoryDropdown != null) ...[
                            Expanded(child: categoryDropdown),
                            if (matchModePill != null) ...[
                              const SizedBox(width: 10),
                              matchModePill,
                              const SizedBox(width: 10),
                            ] else
                              const SizedBox(width: 12),
                          ],
                          Expanded(child: minField),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              '–',
                              style: TextStyle(
                                color: textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(child: maxField),
                        ],
                      );
                    }

                    return Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (categoryDropdown != null)
                          SizedBox(width: 240, child: categoryDropdown),
                        ?matchModePill,
                        SizedBox(width: 220, child: minField),
                        SizedBox(width: 220, child: maxField),
                      ],
                    );
                  },
                ),
              ),
            ),
          const SizedBox(height: AppTokens.space16),

          // Khối nội dung tương ứng của từng Tab (hỗ trợ lỗi & retry độc lập từng tab)
          if (currentTabError != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 42, color: AppColors.danger),
                    const SizedBox(height: 10),
                    Text(currentTabError, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5)),
                    const SizedBox(height: 14),
                    AppButton(
                      label: 'Thử lại',
                      icon: Icons.refresh_rounded,
                      onPressed: () => _controller.retryCurrentTab(token: token),
                    ),
                  ],
                ),
              ),
            )
          else if (selectedTabIndex == 0)
            FinancialMatrixView(
              fromYear: fromYear,
              toYear: toYear,
              groupBy: groupBy,
              periodLabels: periodLabels,
              rows: financialRows,
              isLoading: _controller.isTabLoading(0),
            )
          else if (selectedTabIndex == 1)
            StaffSalesMatrixView(
              periodLabels: periodLabels,
              groupBy: groupBy,
              staffList: staffRows,
              isLoading: _controller.isTabLoading(1),
            )
          else if (selectedTabIndex == 2)
            ProductSalesMatrixView(
              periodLabels: periodLabels,
              groupBy: groupBy,
              quarterlyProducts: productQuarterlyRows,
              isLoading: _controller.isTabLoading(2),
            )
          else
            CategorySalesMatrixView(
              periodLabels: periodLabels,
              groupBy: groupBy,
              categoryList: categoryRows,
              isLoading: _controller.isTabLoading(3),
            ),
        ],
      ),
    );
  }
}

/// Thẻ KPI điều hành tài chính trang Thống kê
/// Đồng nhất 100% hiệu ứng hover, border glow, shadow và watermark icon với DashboardKpiCard (Trang tổng quan)
class _StatisticsKpiCard extends StatefulWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color iconColor;
  final bool isDark;
  final Color cardBg;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;

  const _StatisticsKpiCard({
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.isDark,
    required this.cardBg,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
  });

  @override
  State<_StatisticsKpiCard> createState() => _StatisticsKpiCardState();
}

class _StatisticsKpiCardState extends State<_StatisticsKpiCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: widget.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _isHovered
                ? widget.iconColor.withValues(alpha: 0.55)
                : widget.borderColor.withValues(alpha: widget.isDark ? 0.6 : 0.8),
            width: _isHovered ? 1.4 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: _isHovered
                  ? widget.iconColor.withValues(alpha: widget.isDark ? 0.20 : 0.12)
                  : (widget.isDark ? Colors.black.withValues(alpha: 0.25) : const Color(0xFF64748B).withValues(alpha: 0.05)),
              blurRadius: _isHovered ? 14 : 7,
              offset: _isHovered ? const Offset(0, 4) : const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.antiAlias,
          children: [
            // Faint decorative watermark icon in bottom-right corner (đồng nhất 100% với Dashboard)
            Positioned(
              right: -6,
              bottom: -8,
              child: IgnorePointer(
                child: Opacity(
                  opacity: widget.isDark ? 0.06 : 0.045,
                  child: Icon(
                    widget.icon,
                    size: 58,
                    color: widget.iconColor,
                  ),
                ),
              ),
            ),

            // Card Content
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Row: Icon badge + Title
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: widget.iconColor.withValues(alpha: widget.isDark ? 0.18 : 0.10),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: widget.iconColor.withValues(alpha: 0.25),
                          width: 1,
                        ),
                      ),
                      child: Icon(widget.icon, size: 14, color: widget.iconColor),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.title.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: widget.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Formatted Value
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Text(
                    widget.value,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: widget.textPrimary,
                      letterSpacing: -0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: Text(
                      widget.subtitle!,
                      style: TextStyle(
                        fontSize: 11,
                        color: widget.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
