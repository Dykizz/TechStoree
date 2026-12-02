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
import 'models/statistics_export_report.dart';
import 'models/statistics_models.dart';
import 'services/statistics_pdf_exporter.dart';
import 'services/statistics_service.dart';
import 'widgets/category_sales_matrix_view.dart';
import 'widgets/financial_matrix_view.dart';
import 'widgets/product_sales_matrix_view.dart';
import 'widgets/staff_sales_matrix_view.dart';
import 'widgets/top_products_quarterly_view.dart';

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
  bool _isExportingCsv = false;
  bool _isExportingPdf = false;
  String? _errorMessage;

  StatisticsOverviewData _overview = StatisticsOverviewData.empty();

  int _selectedYear = DateTime.now().year;
  List<int> _selectedProductYears = [
    DateTime.now().year - 2,
    DateTime.now().year - 1,
    DateTime.now().year,
  ];
  int _selectedTopProductsQuarter = ((DateTime.now().month - 1) ~/ 3) + 1;
  bool _topProductsSortAscending = false;

  @override
  void initState() {
    super.initState();
    _selectedTabIndex = widget.initialTabIndex.clamp(0, 4);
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

  /// Tạo báo cáo thống nhất cho Tab đang chọn để đảm bảo Excel (CSV) và PDF luôn trùng khớp 100%.
  StatisticsExportReport _buildActiveTabExportReport() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final exportedBy = authProvider.userName.isNotEmpty
        ? authProvider.userName
        : authProvider.userEmail;

    return StatisticsService.buildExportReportFromOverview(
      overview: _overview,
      tabIndex: _selectedTabIndex,
      selectedQuarter: _selectedTopProductsQuarter,
      topProductsAscending: _topProductsSortAscending,
      exportedBy: exportedBy,
    );
  }

  // Xuất file Excel (CSV) theo Tab đang được chọn
  Future<void> _exportActiveTabCsv() async {
    if (_isExportingCsv || _isExportingPdf) return;
    setState(() => _isExportingCsv = true);

    try {
      final report = _buildActiveTabExportReport();
      final path = await StatisticsService.exportCsvReport(report);
      if (mounted && path != null) {
        AppToast.success(context, 'Đã xuất Excel (CSV) thành công: $path');
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, 'Xuất báo cáo Excel (CSV) thất bại: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingCsv = false);
      }
    }
  }

  // Xuất báo cáo PDF theo Tab đang được chọn
  Future<void> _exportActiveTabPdf() async {
    if (_isExportingPdf || _isExportingCsv) return;
    setState(() => _isExportingPdf = true);

    try {
      final report = _buildActiveTabExportReport();
      final path = await StatisticsPdfExporter.exportPdfReport(report);
      if (mounted && path != null) {
        AppToast.success(context, 'Đã xuất PDF thành công: $path');
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, 'Xuất báo cáo PDF thất bại: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingPdf = false);
      }
    }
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
                AppButton(
                  label: 'Xuất Excel (CSV)',
                  icon: Icons.table_chart_outlined,
                  variant: AppButtonVariant.outline,
                  isLoading: _isExportingCsv,
                  onPressed: (_isLoading || _isExportingPdf) ? null : _exportActiveTabCsv,
                ),
                AppButton(
                  label: 'Xuất PDF',
                  icon: Icons.picture_as_pdf_outlined,
                  variant: AppButtonVariant.primary,
                  isLoading: _isExportingPdf,
                  onPressed: (_isLoading || _isExportingCsv) ? null : _exportActiveTabPdf,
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
                  _buildTabButton(
                    index: 4,
                    label: 'Top 5 SP theo quý',
                    icon: Icons.bar_chart_rounded,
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
          else if (_selectedTabIndex == 3)
            CategorySalesMatrixView(
              selectedYear: _selectedYear,
              threeYears: _selectedProductYears,
              categoryList: categoryRows,
              isLoading: _isLoading,
              onPeriodChanged: (yrs) => _loadData(compareYearsOverride: yrs),
            )
          else
            TopProductsQuarterlyView(
              selectedYear: _selectedYear,
              selectedQuarter: _selectedTopProductsQuarter,
              sortAscending: _topProductsSortAscending,
              quarterlyProducts: productQuarterlyRows,
              isLoading: _isLoading,
              onQuarterChanged: (q) => setState(() => _selectedTopProductsQuarter = q),
              onSortAscendingChanged: (asc) => setState(() => _topProductsSortAscending = asc),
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
