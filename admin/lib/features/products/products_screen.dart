import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_tokens.dart';
import '../../core/models/category.dart';
import '../../core/models/product.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/advanced_filter_widgets.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_toast.dart';
import '../../core/widgets/app_pagination.dart';
import '../../core/widgets/data_table_container.dart';
import '../../core/widgets/scrollable_table_wrapper.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/smooth_loading_wrapper.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/product_price_range.dart';
import '../../core/widgets/promotion_badge.dart';
import 'product_detail_screen.dart';
import 'widgets/admin_product_card.dart';
import 'widgets/create_product_dialog.dart';
import 'widgets/product_advanced_filter_panel.dart';
import 'widgets/product_filter_bar.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0);
  final _currencyFormatter = NumberFormat('#,###', 'en_US');
  final Set<String> _togglingProductIds = {};

  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _minPriceCtrl = TextEditingController();
  final TextEditingController _maxPriceCtrl = TextEditingController();

  String _searchQuery = '';
  String _selectedCategory = 'Tất cả';
  String _selectedStatus = 'Tất cả';
  String _sortBy = 'default';
  String _selectedPromotionFilter = 'ALL'; // 'ALL', 'PROMOTION', 'NO_PROMOTION'
  double? _minPrice;
  double? _maxPrice;
  bool _isAdvancedFilterOpen = false;

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _selectedCategory != 'Tất cả' ||
      _selectedStatus != 'Tất cả' ||
      _minPrice != null ||
      _maxPrice != null ||
      _selectedPromotionFilter != 'ALL' ||
      _sortBy != 'default';

  int get _advancedFilterCount {
    int count = 0;
    if (_minPrice != null || _maxPrice != null) count++;
    if (_selectedPromotionFilter != 'ALL') count++;
    return count;
  }

  bool _isGridView = false; // Default compact table view for desktop admin
  int _currentPage = 1;
  int _itemsPerPage = 10;

  Product? _selectedProductForDetail;
  int _detailInitialTabIndex = 0;

  Timer? _searchDebounce;
  int _productsRequestId = 0;
  bool _isInitialLoading = true;
  bool _hasLoadedData = false;
  bool _isSearching = false;
  List<Product> _products = [];
  List<Category> _dbCategories = [];
  Map<String, int> _catalogCategoryCounts = const {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<ApiService>(context, listen: false).addListener(_onApiServiceChanged);
      }
    });
    _loadProducts(notify: false);
  }

  void _onApiServiceChanged() {
    if (mounted) {
      _loadProducts();
    }
  }

  Future<void> _loadProducts({bool notify = true, bool isSearch = false}) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    final reqId = ++_productsRequestId;
    final search = _searchQuery.trim();

    if (notify && mounted) {
      setState(() {
        if (isSearch && _hasLoadedData) {
          _isSearching = true;
        } else if (!_hasLoadedData) {
          _isInitialLoading = true;
        }
      });
    }

    try {
      final results = await Future.wait([
        apiService
            .getAdminProductsWithVariants(
              token: token,
              search: search.isNotEmpty ? search : null,
            )
            .catchError((_) => <Product>[]),
        if (_dbCategories.isEmpty)
          apiService.getCategories(token: token).catchError((_) => <Category>[])
        else
          Future.value(_dbCategories),
      ]);

      if (!mounted || reqId != _productsRequestId) return;

      final loadedProducts = results[0] as List<Product>;
      final loadedCategories = results[1] as List<Category>;

      setState(() {
        _products = loadedProducts;
        if (loadedCategories.isNotEmpty) {
          _dbCategories = loadedCategories;
        }
        _hasLoadedData = true;
        _isInitialLoading = false;
        _isSearching = false;
        if (search.isEmpty) {
          final catsList = _buildCategoriesList(_dbCategories, loadedProducts);
          _catalogCategoryCounts = _buildCategoryCounts(catsList, loadedProducts);
        }
      });
    } catch (_) {
      if (!mounted || reqId != _productsRequestId) return;
      setState(() {
        _hasLoadedData = true;
        _isInitialLoading = false;
        _isSearching = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed == _searchQuery) return;
    _searchDebounce = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() {
        _searchQuery = trimmed;
        _currentPage = 1;
      });
      _loadProducts(isSearch: true);
    });
  }

  void _triggerImmediateSearch(String value) {
    _searchDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed == _searchQuery && _hasLoadedData) return;
    setState(() {
      _searchQuery = trimmed;
      _currentPage = 1;
    });
    _loadProducts(isSearch: true);
  }

  void _openProductDetail(Product product, int tabIndex) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;

    Product targetProduct = product;
    if (product.variants.isEmpty && product.id.isNotEmpty && product.id != '0') {
      final detailed = await apiService.getAdminProductById(product.id, token: token);
      if (detailed != null) {
        targetProduct = detailed;
      }
    }

    if (mounted) {
      setState(() {
        _selectedProductForDetail = targetProduct;
        _detailInitialTabIndex = tabIndex;
      });
    }
  }

  void _applyPricePreset(double? min, double? max) {
    setState(() {
      _minPrice = min;
      _maxPrice = max;
      _minPriceCtrl.text = min != null ? _currencyFormatter.format(min.toInt()) : '';
      _maxPriceCtrl.text = max != null ? _currencyFormatter.format(max.toInt()) : '';
      _currentPage = 1;
    });
  }

  void _clearAllFilters() {
    _searchDebounce?.cancel();
    final hadSearch = _searchQuery.isNotEmpty;
    setState(() {
      _searchQuery = '';
      _searchCtrl.clear();
      _selectedCategory = 'Tất cả';
      _selectedStatus = 'Tất cả';
      _selectedPromotionFilter = 'ALL';
      _minPrice = null;
      _maxPrice = null;
      _minPriceCtrl.clear();
      _maxPriceCtrl.clear();
      _sortBy = 'default';
      _currentPage = 1;
    });
    if (hadSearch) {
      _loadProducts(isSearch: true);
    }
  }

  List<String> _buildCategoriesList(
    List<Category> dbCategories,
    List<Product> products,
  ) {
    final Set<String> categoryNames = {};
    for (var c in dbCategories) {
      if (c.name.trim().isNotEmpty) categoryNames.add(c.name.trim());
    }
    for (var p in products) {
      if (p.category.trim().isNotEmpty) categoryNames.add(p.category.trim());
    }
    final rawCategories = categoryNames.toList()..sort();
    return ['Tất cả', ...rawCategories];
  }

  Map<String, int> _buildCategoryCounts(
    List<String> categoriesList,
    List<Product> allProducts,
  ) {
    final counts = <String, int>{'Tất cả': allProducts.length};
    for (final cat in categoriesList) {
      if (cat == 'Tất cả') continue;
      final catLow = cat.trim().toLowerCase();
      counts[cat] = allProducts.where((p) {
        final pCat = p.category.trim().toLowerCase();
        return pCat == catLow || pCat.contains(catLow);
      }).length;
    }
    return counts;
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    try {
      Provider.of<ApiService>(context, listen: false).removeListener(_onApiServiceChanged);
    } catch (_) {}
    _searchCtrl.dispose();
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedProductForDetail != null) {
      return ProductDetailScreen(
        product: _selectedProductForDetail!,
        initialTabIndex: _detailInitialTabIndex,
        onBack: () => setState(() => _selectedProductForDetail = null),
        onProductUpdated: _loadProducts,
      );
    }

    final apiService = Provider.of<ApiService>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderColor = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final surfaceColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final bgSubtle = isDark ? AppColors.darkBackground : AppColors.lightBackground;

    var filteredProducts = List<Product>.from(_products);

    if (_selectedCategory != 'Tất cả') {
      final catLow = _selectedCategory.trim().toLowerCase();
      filteredProducts = filteredProducts.where((p) =>
        p.category.trim().toLowerCase() == catLow ||
        p.category.toLowerCase().contains(catLow)
      ).toList();
    }

    if (_selectedStatus != 'Tất cả') {
      if (_selectedStatus == 'active') {
        filteredProducts = filteredProducts.where((p) => p.isActive).toList();
      } else if (_selectedStatus == 'inactive') {
        filteredProducts = filteredProducts.where((p) => !p.isActive).toList();
      } else if (_selectedStatus == 'in_stock') {
        filteredProducts = filteredProducts.where((p) => p.isInStock).toList();
      } else if (_selectedStatus == 'low_stock') {
        filteredProducts = filteredProducts.where((p) => p.isLowStock).toList();
      } else if (_selectedStatus == 'critical_stock') {
        filteredProducts = filteredProducts.where((p) => p.isCriticalStock).toList();
      } else if (_selectedStatus == 'out_of_stock') {
        filteredProducts = filteredProducts.where((p) => p.isOutOfStock).toList();
      } else {
        filteredProducts = filteredProducts.where((p) => p.status == _selectedStatus).toList();
      }
    }

    if (_minPrice != null) {
      filteredProducts = filteredProducts.where((p) => p.effectiveMaxPrice >= _minPrice!).toList();
    }

    if (_maxPrice != null) {
      filteredProducts = filteredProducts.where((p) => p.effectiveMinPrice <= _maxPrice!).toList();
    }

    if (_selectedPromotionFilter == 'PROMOTION') {
      filteredProducts = filteredProducts.where((p) => p.hasPromotion && p.promotion != null && p.promotion!.hasPromotion).toList();
    } else if (_selectedPromotionFilter == 'NO_PROMOTION') {
      filteredProducts = filteredProducts.where((p) => !p.hasPromotion || p.promotion == null || !p.promotion!.hasPromotion).toList();
    }

    if (_sortBy == 'stock_desc') {
      filteredProducts.sort((a, b) => b.totalStock.compareTo(a.totalStock));
    } else if (_sortBy == 'stock_asc') {
      filteredProducts.sort((a, b) => a.totalStock.compareTo(b.totalStock));
    } else if (_sortBy == 'price_asc') {
      filteredProducts.sort((a, b) => a.effectiveMinPrice.compareTo(b.effectiveMinPrice));
    } else if (_sortBy == 'price_desc') {
      filteredProducts.sort((a, b) => b.effectiveMinPrice.compareTo(a.effectiveMinPrice));
    } else if (_sortBy == 'name_asc') {
      filteredProducts.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } else if (_sortBy == 'name_desc') {
      filteredProducts.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
    } else {
      filteredProducts.sort((a, b) {
        if (a.createdAt != null && b.createdAt != null) {
          return b.createdAt!.compareTo(a.createdAt!);
        }
        final idA = int.tryParse(a.id) ?? 0;
        final idB = int.tryParse(b.id) ?? 0;
        return idB.compareTo(idA);
      });
    }

    final totalItems = filteredProducts.length;
    final totalPages = (totalItems / _itemsPerPage).ceil();
    final safePage = totalPages > 0 ? _currentPage.clamp(1, totalPages) : 1;
    final startIndex = (safePage - 1) * _itemsPerPage;
    final endIndex = (startIndex + _itemsPerPage).clamp(0, totalItems);
    final paginatedProducts = filteredProducts.sublist(startIndex, endIndex);

    final categoriesList = _buildCategoriesList(_dbCategories, _products);
    final categoryCounts = (_searchQuery.isNotEmpty && _catalogCategoryCounts.isNotEmpty)
        ? _catalogCategoryCounts
        : _buildCategoryCounts(categoriesList, _products);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'Quản lý sản phẩm',
            subtitle: 'Quản lý thông tin dòng sản phẩm, khoảng giá và các biến thể hệ thống TechStoree',
            action: authProvider.can('Products.Create') ? AppButton(
              label: 'Thêm sản phẩm mới',
              icon: Icons.add_rounded,
              variant: AppButtonVariant.primary,
              onPressed: () => _showProductDialog(context, apiService, authProvider.token),
            ) : null,
          ),
          const SizedBox(height: AppTokens.space12),

          ProductFilterBar(
            searchController: _searchCtrl,
            categoriesList: categoriesList,
            categoryCounts: categoryCounts,
            selectedCategory: _selectedCategory,
            selectedStatus: _selectedStatus,
            sortBy: _sortBy,
            isAdvancedFilterOpen: _isAdvancedFilterOpen,
            advancedFilterCount: _advancedFilterCount,
            hasActiveFilters: _hasActiveFilters,
            isGridView: _isGridView,
            isSearching: _isSearching,
            isDark: isDark,
            surfaceColor: surfaceColor,
            borderColor: borderColor,
            bgSubtle: bgSubtle,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            onSearchChanged: _onSearchChanged,
            onSearchSubmitted: _triggerImmediateSearch,
            onSearchCleared: () => _triggerImmediateSearch(''),
            onCategoryChanged: (val) => setState(() {
              _selectedCategory = val;
              _currentPage = 1;
            }),
            onStatusChanged: (val) => setState(() {
              _selectedStatus = val;
              _currentPage = 1;
            }),
            onSortChanged: (val) => setState(() {
              _sortBy = val;
              _currentPage = 1;
            }),
            onToggleAdvancedFilter: () => setState(() {
              _isAdvancedFilterOpen = !_isAdvancedFilterOpen;
            }),
            onClearAllFilters: _clearAllFilters,
            onViewModeChanged: (grid) => setState(() => _isGridView = grid),
          ),

          CollapsibleFilterSection(
            isOpen: _isAdvancedFilterOpen,
            child: ProductAdvancedFilterPanel(
              isDark: isDark,
              cardBg: surfaceColor,
              borderColor: borderColor,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              activeFilterCount: _advancedFilterCount,
              minPriceCtrl: _minPriceCtrl,
              maxPriceCtrl: _maxPriceCtrl,
              minPrice: _minPrice,
              maxPrice: _maxPrice,
              selectedPromotionFilter: _selectedPromotionFilter,
              onClose: () => setState(() => _isAdvancedFilterOpen = false),
              onApplyPricePreset: _applyPricePreset,
              onPromotionChanged: (val) => setState(() {
                _selectedPromotionFilter = val;
                _currentPage = 1;
              }),
              onReset: () => setState(() {
                _minPrice = null;
                _maxPrice = null;
                _minPriceCtrl.clear();
                _maxPriceCtrl.clear();
                _selectedPromotionFilter = 'ALL';
                _currentPage = 1;
              }),
              onPriceInputChanged: () {
                final cleanMin = _minPriceCtrl.text
                    .replaceAll('.', '')
                    .replaceAll(',', '')
                    .trim();
                final cleanMax = _maxPriceCtrl.text
                    .replaceAll('.', '')
                    .replaceAll(',', '')
                    .trim();
                final parsedMin =
                    cleanMin.isNotEmpty ? double.tryParse(cleanMin) : null;
                final parsedMax =
                    cleanMax.isNotEmpty ? double.tryParse(cleanMax) : null;
                if (parsedMin != null &&
                    parsedMax != null &&
                    parsedMin > parsedMax) {
                  return;
                }
                if (parsedMin != _minPrice || parsedMax != _maxPrice) {
                  setState(() {
                    _minPrice = parsedMin;
                    _maxPrice = parsedMax;
                    _currentPage = 1;
                  });
                }
              },
            ),
          ),

          const SizedBox(height: AppTokens.space12),

          SmoothLoadingWrapper(
            isLoading: _isInitialLoading,
            hasData: _hasLoadedData,
            initialMinHeight: 400,
            child: filteredProducts.isEmpty
                ? const DataTableContainer(
                    child: EmptyState(
                      title: 'Không tìm thấy sản phẩm phù hợp',
                      message: 'Thử đổi từ khóa tìm kiếm hoặc chọn bộ lọc danh mục khác.',
                      icon: Icons.search_off_rounded,
                    ),
                  )
                : !_isGridView
                    ? _buildTableProductsView(
                        paginatedProducts,
                        apiService,
                        authProvider,
                        authProvider.token,
                        surfaceColor,
                        borderColor,
                        textPrimary,
                        textSecondary,
                        isDark,
                        safePage,
                        totalPages,
                        totalItems,
                      )
                    : Column(
                        children: [
                          _buildGridProductsView(paginatedProducts, apiService, authProvider.token, surfaceColor, borderColor, textPrimary, textSecondary, isDark),
                          if (totalItems > 0) ...[
                            const SizedBox(height: AppTokens.space16),
                            AppPagination(
                              currentPage: safePage,
                              totalPages: totalPages,
                              totalItems: totalItems,
                              itemsPerPage: _itemsPerPage,
                              onPageChanged: (page) => setState(() => _currentPage = page),
                              onItemsPerPageChanged: (size) => setState(() {
                                _itemsPerPage = size;
                                _currentPage = 1;
                              }),
                            ),
                          ],
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleToggleProductStatus(
    ApiService apiService,
    String? token,
    Product product,
  ) async {
    if (_togglingProductIds.contains(product.id)) return;
    setState(() => _togglingProductIds.add(product.id));
    try {
      final res = await apiService.toggleProductStatus(product.id, token: token);
      if (!mounted) return;
      if (res.success) {
        _loadProducts();
        AppToast.success(context, res.message.isNotEmpty ? res.message : 'Thao tác thành công!');
      } else {
        AppToast.error(context, res.message.isNotEmpty ? res.message : 'Thao tác thất bại!');
      }
    } catch (e) {
      if (mounted) AppToast.error(context, 'Lỗi cập nhật trạng thái: $e');
    } finally {
      if (mounted) {
        setState(() => _togglingProductIds.remove(product.id));
      }
    }
  }

  // --- PRODUCT LIST COMPACT DESKTOP TABLE VIEW ---
  Widget _buildTableProductsView(
    List<Product> products,
    ApiService apiService,
    AuthProvider authProvider,
    String? token,
    Color surfaceColor,
    Color borderColor,
    Color textPrimary,
    Color textSecondary,
    bool isDark,
    int safePage,
    int totalPages,
    int totalItems,
  ) {
    return DataTableContainer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScrollableTableWrapper(
            child: DataTable(
                    showCheckboxColumn: false,
                    columnSpacing: 12,
                    horizontalMargin: 12,
                    headingRowHeight: 40,
                    dataRowMinHeight: 54,
                    dataRowMaxHeight: 60,
                    headingRowColor: WidgetStateProperty.all(
                      isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                    ),
                    columns: [
                      DataColumn(label: Text('Sản phẩm', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                      DataColumn(label: Text('Danh mục', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                      DataColumn(label: Text('Khoảng giá', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                      DataColumn(label: Text('Tồn kho', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                      DataColumn(label: Text('Khuyến mãi', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                      DataColumn(label: Text('Trạng thái', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                      DataColumn(label: Text('Thao tác', style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary, fontSize: 12))),
                    ],
                    rows: products.map((product) {
                      final isToggling = _togglingProductIds.contains(product.id);
                      return DataRow(
                        onSelectChanged: (_) => _openProductDetail(product, 0),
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
                          DataCell(
                            SizedBox(
                              width: 205,
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                                    child: Image.network(
                                      product.imageUrl,
                                      width: 36,
                                      height: 36,
                                      fit: BoxFit.cover,
                                      errorBuilder: (ctx, err, stack) => Container(
                                        width: 36,
                                        height: 36,
                                        color: AppColors.primary.withValues(alpha: 0.1),
                                        child: const Icon(Icons.devices, size: 16, color: AppColors.primary),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppTokens.space8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Tooltip(
                                          message: product.name,
                                          waitDuration: const Duration(milliseconds: 300),
                                          child: Text(
                                            product.name,
                                            style: TextStyle(
                                              color: textPrimary,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 12.5,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Text(
                                          'SKU: ${product.sku}',
                                          style: TextStyle(color: textSecondary, fontSize: 10.5),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          DataCell(
                            Tooltip(
                              message: product.category,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 130),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                                  ),
                                  child: Text(
                                    product.category,
                                    style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w500),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          DataCell(ProductPriceRange(product: product, compact: true)),
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${product.totalStock}',
                                      style: TextStyle(
                                        color: textPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    _buildStockBadge(product.totalStock, isDark),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${product.variants.length} biến thể',
                                  style: TextStyle(color: textSecondary, fontSize: 10.5),
                                ),
                              ],
                            ),
                          ),
                          DataCell(PromotionBadge(productPromotion: product.promotion, compact: true)),
                          DataCell(
                            StatusBadge(
                              label: product.isActive ? 'Đang bán' : 'Ngừng bán',
                              isSuccess: product.isActive,
                              isDanger: !product.isActive,
                            ),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (authProvider.can('Products.Update')) ...[
                                  Tooltip(
                                    message: 'Xem & Chỉnh sửa',
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                      icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.primary),
                                      onPressed: () => _openProductDetail(product, 0),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Tooltip(
                                    message: product.isActive ? 'Ngừng kinh doanh' : 'Kích hoạt kinh doanh',
                                    child: Transform.scale(
                                      scale: 0.7,
                                      child: Switch(
                                        value: product.isActive,
                                        onChanged: isToggling
                                            ? null
                                            : (_) => _handleToggleProductStatus(apiService, token, product),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                ] else ...[
                                  Tooltip(
                                    message: 'Xem chi tiết',
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                      icon: const Icon(Icons.visibility_outlined, size: 16, color: AppColors.primary),
                                      onPressed: () => _openProductDetail(product, 0),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                ],
                                if (authProvider.can('Products.Delete')) ...[
                                  Tooltip(
                                    message: 'Xóa sản phẩm',
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                      icon: const Icon(Icons.delete_outline_rounded, size: 16, color: AppColors.danger),
                                      onPressed: () => _confirmDeleteProduct(context, apiService, token, product),
                                    ),
                                  ),
                                ],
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
              onItemsPerPageChanged: (size) => setState(() {
                _itemsPerPage = size;
                _currentPage = 1;
              }),
            ),
        ],
      ),
    );
  }

  void _confirmDeleteProduct(BuildContext context, ApiService apiService, String? token, Product product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTokens.radiusMd)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 20),
            SizedBox(width: AppTokens.space8),
            Text('Xác nhận xóa sản phẩm', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          ],
        ),
        content: Text('Bạn có chắc chắn muốn xóa sản phẩm "${product.name}" không? Thao tác này không thể hoàn tác.'),
        actions: [
          AppButton(
            label: 'Hủy bỏ',
            variant: AppButtonVariant.secondary,
            onPressed: () => Navigator.pop(ctx),
          ),
          AppButton(
            label: 'Xóa sản phẩm',
            variant: AppButtonVariant.danger,
            onPressed: () async {
              Navigator.pop(ctx);
              final res = await apiService.deleteProduct(product.id, token: token);
              if (context.mounted) {
                if (res.success) {
                  _loadProducts();
                  AppToast.success(context, res.message.isNotEmpty ? res.message : 'Xóa sản phẩm thành công!');
                } else {
                  AppToast.error(context, res.message.isNotEmpty ? res.message : 'Xóa sản phẩm thất bại!');
                }
              }
            },
          ),
        ],
      ),
    );
  }

  // --- GRID CARD VIEW ---
  Widget _buildGridProductsView(
    List<Product> products,
    ApiService apiService,
    String? token,
    Color surfaceColor,
    Color borderColor,
    Color textPrimary,
    Color textSecondary,
    bool isDark,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = 5;
        if (constraints.maxWidth < 600) {
          crossAxisCount = 2;
        } else if (constraints.maxWidth < 900) {
          crossAxisCount = 3;
        } else if (constraints.maxWidth < 1250) {
          crossAxisCount = 4;
        } else if (constraints.maxWidth < 1650) {
          crossAxisCount = 5;
        } else {
          crossAxisCount = 6;
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: AppTokens.space12,
            crossAxisSpacing: AppTokens.space12,
            childAspectRatio: 0.58,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final p = products[index];
            return AdminProductCard(
              product: p,
              apiService: apiService,
              token: token,
              surfaceColor: surfaceColor,
              borderColor: borderColor,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              isDark: isDark,
              onLoadProducts: _loadProducts,
              onShowDetail: (prod) => _openProductDetail(prod, 0),
              onEdit: (prod) => _openProductDetail(prod, 0),
              onManageVariants: (prod) => _openProductDetail(prod, 1),
              onDelete: (prod) => _confirmDeleteProduct(context, apiService, token, prod),
            );
          },
        );
      },
    );
  }

  Widget _buildStockBadge(int stock, bool isDark) {
    Color textColor;
    Color bgColor;
    Color borderColor;
    String label;
    IconData icon;

    if (stock == 0) {
      label = 'Hết hàng';
      textColor = const Color(0xFFDC2626);
      bgColor = isDark ? const Color(0xFF450A0A) : const Color(0xFFFEF2F2);
      borderColor = const Color(0xFFDC2626).withValues(alpha: 0.3);
      icon = Icons.cancel_rounded;
    } else if (stock <= 10) {
      label = 'Sắp hết';
      textColor = const Color(0xFFEA580C);
      bgColor = isDark ? const Color(0xFF431407) : const Color(0xFFFFF7ED);
      borderColor = const Color(0xFFEA580C).withValues(alpha: 0.3);
      icon = Icons.report_problem_rounded;
    } else if (stock <= 20) {
      label = 'Tồn kho thấp';
      textColor = isDark ? const Color(0xFFFACC15) : const Color(0xFFB45309);
      bgColor = isDark ? const Color(0xFF422006) : const Color(0xFFFEFCE8);
      borderColor = const Color(0xFFEAB308).withValues(alpha: 0.3);
      icon = Icons.inventory_2_outlined;
    } else {
      label = 'Còn hàng';
      textColor = const Color(0xFF16A34A);
      bgColor = isDark ? const Color(0xFF052E16) : const Color(0xFFF0FDF4);
      borderColor = const Color(0xFF16A34A).withValues(alpha: 0.3);
      icon = Icons.check_circle_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  // --- CREATE NEW PRODUCT DIALOG (OPTION 1: SHOPIFY-STYLE MATRIX CREATION) ---
  void _showProductDialog(BuildContext context, ApiService apiService, String? token) async {
    final categories = await apiService.getCategories(token: token);
    if (!context.mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CreateProductDialog(
        categories: categories,
        token: token,
        onCreated: () {
          _currentPage = 1;
          _searchQuery = '';
          _searchCtrl.clear();
          _selectedCategory = 'Tất cả';
          _selectedStatus = 'Tất cả';
          _loadProducts();
        },
      ),
    );
  }
}
