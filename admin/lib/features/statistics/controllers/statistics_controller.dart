import 'package:flutter/foundation.dart';
import '../../../core/services/api_service.dart';
import '../models/statistics_models.dart';

/// Quản lý state, lazy-load và cache theo từng tab cho màn hình Thống kê.
class StatisticsController extends ChangeNotifier {
  final ApiService _apiService;

  StatisticsController({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  int _selectedTabIndex = 0;
  int _fromYear = DateTime.now().year;
  int _toYear = DateTime.now().year;
  String _groupBy = 'quarter'; // 'year' | 'quarter' | 'month'
  List<String> _periodLabels = const ['Q1', 'Q2', 'Q3', 'Q4'];
  String _searchQuery = '';
  String _selectedCategory = 'ALL';
  String _matchMode = 'AND'; // 'AND' | 'OR'
  double? _minAmount;
  double? _maxAmount;
  List<String> _availableCategories = const [];
  List<int> _availableYears = [
    DateTime.now().year,
    DateTime.now().year - 1,
    DateTime.now().year - 2,
  ];

  FinancialStatisticsData _financial = FinancialStatisticsData.empty();
  List<StaffSalesMatrixRow> _staffRows = const [];
  List<ProductQuarterlySalesMatrixRow> _productQuarterlyRows = const [];
  List<CategorySalesMatrixRow> _categoryRows = const [];

  final List<bool> _tabLoading = [false, false, false, false];
  final List<String?> _tabErrors = [null, null, null, null];
  final Map<String, bool> _loadedTabKeys = {};

  int get selectedTabIndex => _selectedTabIndex;
  int get fromYear => _fromYear;
  int get toYear => _toYear;
  String get groupBy => _groupBy;
  List<String> get periodLabels => _periodLabels;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  String get matchMode => _matchMode;
  double? get minAmount => _minAmount;
  double? get maxAmount => _maxAmount;
  List<String> get availableCategories => _availableCategories;
  List<int> get availableYears => _availableYears;

  FinancialSummaryKpi get financialKpi => _financial.kpi;
  List<FinancialMatrixRow> get financialRows => _financial.rows;
  List<StaffSalesMatrixRow> get staffRows => _staffRows;
  List<ProductQuarterlySalesMatrixRow> get productQuarterlyRows => _productQuarterlyRows;
  List<CategorySalesMatrixRow> get categoryRows => _categoryRows;

  bool isTabLoading(int tabIndex) => _tabLoading[tabIndex];
  String? tabError(int tabIndex) => _tabErrors[tabIndex];
  bool get isCurrentTabLoading => _tabLoading[_selectedTabIndex];

  String _cacheKey(int tabIndex) =>
      '$tabIndex:$_fromYear:$_toYear:$_groupBy:${tabIndex == 0 ? '' : '$_searchQuery:$_selectedCategory:$_matchMode:$_minAmount:$_maxAmount'}';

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

  Future<void> updatePeriod({
    int? fromYear,
    int? toYear,
    String? groupBy,
    String? token,
  }) async {
    var nextFrom = fromYear ?? _fromYear;
    var nextTo = toYear ?? _toYear;
    if (nextFrom > nextTo) {
      if (fromYear != null) {
        nextTo = nextFrom;
      } else {
        nextFrom = nextTo;
      }
    }
    final nextGroup = groupBy ?? _groupBy;

    if (nextFrom == _fromYear && nextTo == _toYear && nextGroup == _groupBy) {
      return;
    }

    _fromYear = nextFrom;
    _toYear = nextTo;
    _groupBy = nextGroup;
    _loadedTabKeys.clear();
    notifyListeners();

    await Future.wait([
      _loadTab(0, token: token, force: true),
      if (_selectedTabIndex != 0) _loadTab(_selectedTabIndex, token: token, force: true),
    ]);
  }

  Future<void> searchStatistics({
    String? searchQuery,
    String? category,
    String? matchMode,
    double? minAmount,
    double? maxAmount,
    bool updateMin = false,
    bool updateMax = false,
    String? token,
  }) async {
    _searchQuery = searchQuery ?? _searchQuery;
    _selectedCategory = category ?? _selectedCategory;
    _matchMode = matchMode ?? _matchMode;
    if (updateMin) _minAmount = minAmount;
    if (updateMax) _maxAmount = maxAmount;

    if (_selectedTabIndex == 0) {
      notifyListeners();
      return;
    }

    await _loadTab(_selectedTabIndex, token: token, force: true);
  }

  Future<void> resetSearch({String? token}) async {
    _searchQuery = '';
    _selectedCategory = 'ALL';
    _matchMode = 'AND';
    _minAmount = null;
    _maxAmount = null;
    if (_selectedTabIndex == 0) {
      notifyListeners();
      return;
    }
    await _loadTab(_selectedTabIndex, token: token, force: true);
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
          _financial = await _apiService.getFinancialStatistics(
            year: _toYear,
            fromYear: _fromYear,
            toYear: _toYear,
            groupBy: _groupBy,
            token: token,
          );
          _periodLabels = _financial.periodLabels;
          break;
        case 1:
          final staff = await _apiService.searchStaffSales(
            year: _toYear,
            fromYear: _fromYear,
            toYear: _toYear,
            groupBy: _groupBy,
            search: _searchQuery,
            minAmount: _minAmount,
            maxAmount: _maxAmount,
            token: token,
          );
          _staffRows = staff.rows;
          _periodLabels = staff.periodLabels;
          break;
        case 2:
          final products = await _apiService.searchProducts(
            year: _toYear,
            fromYear: _fromYear,
            toYear: _toYear,
            groupBy: _groupBy,
            search: _searchQuery,
            category: _selectedCategory,
            matchMode: _matchMode,
            minAmount: _minAmount,
            maxAmount: _maxAmount,
            token: token,
          );
          _productQuarterlyRows = products.quarterlySales;
          if (products.availableCategories.isNotEmpty) {
            _availableCategories = products.availableCategories;
          }
          _periodLabels = products.periodLabels;
          break;
        case 3:
          final categories = await _apiService.searchCategories(
            year: _toYear,
            fromYear: _fromYear,
            toYear: _toYear,
            groupBy: _groupBy,
            search: _searchQuery,
            minAmount: _minAmount,
            maxAmount: _maxAmount,
            token: token,
          );
          _categoryRows = categories.rows;
          _periodLabels = categories.periodLabels;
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
