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
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_dropdown.dart';
import '../../core/widgets/app_toast.dart';
import '../../core/widgets/page_header.dart';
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
  int _selectedTabIndex = 0;
  bool _isLoading = true;
  bool _isExportingExcel = false;
  bool _isExportingPdf = false;
  String? _errorMessage;

  StatisticsOverviewData _overview = StatisticsOverviewData.empty();

  int _selectedYear = DateTime.now().year;
  List<int> _selectedProductYears = [
    DateTime.now().year - 2,
    DateTime.now().year - 1,
    DateTime.now().year,
  ];

  @override
  void initState() {
    super.initState();
    _selectedTabIndex =
        widget.initialTabIndex == 4 ? 2 : widget.initialTabIndex.clamp(0, 3);
    _loadData();
  }

  Future<void> _loadData({int? yearOverride, List<int>? compareYearsOverride}) async {
    final targetYear = yearOverride ?? _selectedYear;
    final targetCompareYears = compareYearsOverride ?? _selectedProductYears;
    final compareEndYear =
        targetCompareYears.isNotEmpty ? targetCompareYears.last : targetYear;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _selectedYear = targetYear;
      _selectedProductYears = targetCompareYears;
    });

    final apiService = Provider.of<ApiService>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // Chốt chặn an toàn: Chỉ Quản trị viên (Admin) mới có quyền truy cập dữ liệu Thống kê
    if (!authProvider.isAdmin) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Bạn không có quyền truy cập trang Thống kê (Chỉ dành cho Quản trị viên).';
        });
      }
      return;
    }

    final token = authProvider.token;

    try {
      final overview = await apiService.getStatisticsOverview(
        year: targetYear,
        compareEndYear: compareEndYear,
        token: token,
      );
      if (mounted) {
        setState(() {
          _overview = overview;
          _selectedYear = overview.year;
          _selectedProductYears = overview.compareYears;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Lỗi kết nối máy chủ khi tải dữ liệu thống kê: $e';
          _isLoading = false;
        });
      }
    }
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
      final compareEndYear = _selectedProductYears.isNotEmpty
          ? _selectedProductYears.last
          : _selectedYear;
      final downloaded = await ApiService().downloadStatisticsExport(
        year: _selectedYear,
        compareEndYear: compareEndYear,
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
    final isSelected = _selectedTabIndex == index;
    return InkWell(
      onTap: () => setState(() => _selectedTabIndex = index),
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
    required int selectedYear,
    required bool isDark,
    required Color cardBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final isMedium = constraints.maxWidth >= 550;

        final cards = [
          _StatisticsKpiCard(
            title: 'Doanh thu bán hàng ($selectedYear)',
            value: NumberDisplayFormatter.format(kpi.totalRevenue),
            icon: Icons.payments_outlined,
            iconColor: AppColors.success,
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          _StatisticsKpiCard(
            title: 'Giá vốn hàng bán ($selectedYear)',
            value: NumberDisplayFormatter.format(kpi.totalExpense),
            icon: Icons.inventory_2_outlined,
            iconColor: AppColors.chartCost,
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          _StatisticsKpiCard(
            title: 'Lợi nhuận gộp ($selectedYear)',
            value: NumberDisplayFormatter.format(kpi.netProfit),
            icon: Icons.account_balance_wallet_outlined,
            iconColor: kpi.netProfit >= 0 ? const Color(0xFF2563EB) : AppColors.danger,
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          _StatisticsKpiCard(
            title: 'Biên lợi nhuận gộp',
            value: '${kpi.profitMargin.toStringAsFixed(1)}%',
            icon: Icons.pie_chart_outline_rounded,
            iconColor: const Color(0xFF6366F1),
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
        ];

        if (isWide) {
          return Row(
            children: cards.map((c) => Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: c,
              ),
            )).toList(),
          );
        } else if (isMedium) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: Padding(padding: const EdgeInsets.only(right: 4, bottom: 8), child: cards[0])),
                  Expanded(child: Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: cards[1])),
                ],
              ),
              Row(
                children: [
                  Expanded(child: Padding(padding: const EdgeInsets.only(right: 4), child: cards[2])),
                  Expanded(child: Padding(padding: const EdgeInsets.only(left: 4), child: cards[3])),
                ],
              ),
            ],
          );
        } else {
          return Column(
            children: cards.map((c) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: c,
            )).toList(),
          );
        }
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

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48, color: AppColors.danger),
              const SizedBox(height: 12),
              Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14)),
              const SizedBox(height: 16),
              AppButton(
                label: 'Thử lại',
                icon: Icons.refresh_rounded,
                onPressed: _loadData,
              ),
            ],
          ),
        ),
      );
    }

    // Dữ liệu đã được tổng hợp trực tiếp trên Backend PostgreSQL (GET /api/statistics/overview)
    final financialRows = _overview.financialRows;
    final financialKpi = _overview.financialKpi;
    final staffRows = _overview.staffSales;
    final productQuarterlyRows = _overview.productQuarterlySales;
    final productRows = _overview.productThreeYearSales;
    final categoryRows = _overview.categorySales;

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
                  width: 140,
                  child: AppDropdown<int>(
                    value: _selectedYear,
                    labelText: 'Năm thống kê',
                    items: (_overview.availableYears.contains(_selectedYear)
                            ? _overview.availableYears
                            : [_selectedYear, ..._overview.availableYears])
                        .map((y) => DropdownMenuItem<int>(
                              value: y,
                              child: Text('Năm $y'),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null && val != _selectedYear) {
                        _loadData(yearOverride: val);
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
                  isDisabled: _isLoading || _isExportingPdf,
                  isDark: isDark,
                  onPressed: _exportFullAnnualExcel,
                ),
                _buildExportButton(
                  label: 'Xuất PDF',
                  tooltip: 'Xuất báo cáo tổng hợp cả 4 tab (.pdf)',
                  icon: Icons.picture_as_pdf_outlined,
                  isPrimary: true,
                  isLoading: _isExportingPdf,
                  isDisabled: _isLoading || _isExportingExcel,
                  isDark: isDark,
                  onPressed: _exportFullAnnualPdf,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),

          // 4 Thẻ KPI điều hành luôn nằm phía trên các Tab thống kê
          _buildExecutiveKpiSection(
            kpi: financialKpi,
            selectedYear: _selectedYear,
            isDark: isDark,
            cardBg: isDark ? AppColors.darkCard : Colors.white,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          const SizedBox(height: AppTokens.space16),

          // Thanh chuyển Tab phân hệ thống kê (Pill Segmented Navigation)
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
          const SizedBox(height: AppTokens.space16),

          // Khối nội dung tương ứng của từng Tab
          if (_selectedTabIndex == 0)
            FinancialMatrixView(
              selectedYear: _selectedYear,
              rows: financialRows,
              isLoading: _isLoading,
            )
          else if (_selectedTabIndex == 1)
            StaffSalesMatrixView(
              selectedYear: _selectedYear,
              staffList: staffRows,
              isLoading: _isLoading,
            )
          else if (_selectedTabIndex == 2)
            ProductSalesMatrixView(
              selectedYear: _selectedYear,
              years: _selectedProductYears,
              quarterlyProducts: productQuarterlyRows,
              productList: productRows,
              isLoading: _isLoading,
              onPeriodChanged: (yrs) => _loadData(compareYearsOverride: yrs),
            )
          else
            CategorySalesMatrixView(
              selectedYear: _selectedYear,
              threeYears: _selectedProductYears,
              categoryList: categoryRows,
              isLoading: _isLoading,
              onPeriodChanged: (yrs) => _loadData(compareYearsOverride: yrs),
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
              ],
            ),
          ],
        ),
      ),
    );
  }
}
