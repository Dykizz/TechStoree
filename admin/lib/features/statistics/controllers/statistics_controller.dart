import 'package:flutter/foundation.dart';
import '../../../core/services/api_service.dart';
import '../models/statistics_models.dart';

/// Quản lý state, lazy-load và cache theo từng tab cho màn hình Thống kê.
class StatisticsController extends ChangeNotifier {
  final ApiService _apiService;

  StatisticsController({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  int _selectedTabIndex = 0;
  int _selectedYear = DateTime.now().year;
  List<int> _selectedCompareYears = [
    DateTime.now().year - 2,
    DateTime.now().year - 1,
    DateTime.now().year,
  ];
  List<int> _availableYears = [
    DateTime.now().year,
    DateTime.now().year - 1,
    DateTime.now().year - 2,
  ];

  FinancialStatisticsData _financial = FinancialStatisticsData.empty();
  List<StaffSalesMatrixRow> _staffRows = const [];
  List<ProductQuarterlySalesMatrixRow> _productQuarterlyRows = const [];
  List<ProductSalesMatrixRow> _productThreeYearRows = const [];
  List<CategorySalesMatrixRow> _categoryRows = const [];

  final List<bool> _tabLoading = [false, false, false, false];
  final List<String?> _tabErrors = [null, null, null, null];
  final Map<String, bool> _loadedTabKeys = {};

  int get selectedTabIndex => _selectedTabIndex;
  int get selectedYear => _selectedYear;
  List<int> get selectedCompareYears => _selectedCompareYears;
  List<int> get availableYears => _availableYears;

  FinancialSummaryKpi get financialKpi => _financial.kpi;
  List<FinancialMatrixRow> get financialRows => _financial.rows;
  List<StaffSalesMatrixRow> get staffRows => _staffRows;
  List<ProductQuarterlySalesMatrixRow> get productQuarterlyRows => _productQuarterlyRows;
  List<ProductSalesMatrixRow> get productThreeYearRows => _productThreeYearRows;
  List<CategorySalesMatrixRow> get categoryRows => _categoryRows;

  bool isTabLoading(int tabIndex) => _tabLoading[tabIndex];
  String? tabError(int tabIndex) => _tabErrors[tabIndex];
  bool get isCurrentTabLoading => _tabLoading[_selectedTabIndex];

  int get compareEndYear =>
      _selectedCompareYears.isNotEmpty ? _selectedCompareYears.last : _selectedYear;

  String _cacheKey(int tabIndex) {
    if (tabIndex <= 1) return '$tabIndex:$_selectedYear';
    return '$tabIndex:$_selectedYear:$compareEndYear';
  }

  Future<void> initialize({required int initialTabIndex, String? token}) async {
    _selectedTabIndex = initialTabIndex;
    _loadedTabKeys.clear();
    notifyListeners();

    await Future.wait([
      _fetchAvailableYears(token: token),
      _loadTab(0, token: token, force: true),
      if (_selectedTabIndex != 0) _loadTab(_selectedTabIndex, token: token, force: true),
    ]);
  }

  Future<void> selectTab(int tabIndex, {String? token}) async {
    if (_selectedTabIndex == tabIndex && _loadedTabKeys.containsKey(_cacheKey(tabIndex))) {
      return;
    }
    _selectedTabIndex = tabIndex;
    notifyListeners();

    await _loadTab(tabIndex, token: token);
  }

  Future<void> changeYear(int newYear, {String? token}) async {
    if (newYear == _selectedYear) return;
    _selectedYear = newYear;
    _loadedTabKeys.clear();
    notifyListeners();

    await Future.wait([
      _loadTab(0, token: token, force: true),
      if (_selectedTabIndex != 0) _loadTab(_selectedTabIndex, token: token, force: true),
    ]);
  }

  Future<void> changeCompareYears(List<int> compareYears, {String? token}) async {
    _selectedCompareYears = compareYears;
    _loadedTabKeys.removeWhere((k, _) => k.startsWith('2:') || k.startsWith('3:'));
    notifyListeners();

    if (_selectedTabIndex == 2 || _selectedTabIndex == 3) {
      await _loadTab(_selectedTabIndex, token: token, force: true);
    }
  }

  Future<void> retryCurrentTab({String? token}) async {
    await _loadTab(_selectedTabIndex, token: token, force: true);
  }

  Future<void> _fetchAvailableYears({String? token}) async {
    try {
      final data = await _apiService.getAvailableStatisticsYears(token: token);
      if (data.availableYears.isNotEmpty) {
        _availableYears = data.availableYears;
        notifyListeners();
      }
    } catch (_) {
      // Giữ danh sách năm mặc định nếu API years lỗi tạm thời
    }
  }

  Future<void> _loadTab(int tabIndex, {String? token, bool force = false}) async {
    final key = _cacheKey(tabIndex);
    if (!force && _loadedTabKeys[key] == true) return;

    _tabLoading[tabIndex] = true;
    _tabErrors[tabIndex] = null;
    notifyListeners();

    try {
      switch (tabIndex) {
        case 0:
          _financial = await _apiService.getFinancialStatistics(year: _selectedYear, token: token);
          _selectedYear = _financial.year;
          break;
        case 1:
          final staff = await _apiService.getStaffSalesStatistics(year: _selectedYear, token: token);
          _staffRows = staff.rows;
          break;
        case 2:
          final products = await _apiService.getProductStatistics(
            year: _selectedYear,
            compareEndYear: compareEndYear,
            token: token,
          );
          _selectedCompareYears = products.compareYears;
          _productQuarterlyRows = products.quarterlySales;
          _productThreeYearRows = products.threeYearSales;
          break;
        case 3:
          final categories = await _apiService.getCategoryStatistics(
            year: _selectedYear,
            compareEndYear: compareEndYear,
            token: token,
          );
          _selectedCompareYears = categories.compareYears;
          _categoryRows = categories.rows;
          break;
      }
      _loadedTabKeys[key] = true;
    } catch (e) {
      _tabErrors[tabIndex] = 'Lỗi kết nối máy chủ khi tải dữ liệu thống kê: $e';
    } finally {
      _tabLoading[tabIndex] = false;
      notifyListeners();
    }
  }
}
