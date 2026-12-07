import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_tokens.dart';
import '../../core/models/product.dart';
import '../../core/models/category.dart';
import '../../core/models/promotion.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/providers/navigation_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/services/cloudinary_service.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_dropdown.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/app_toast.dart';
import '../../core/widgets/data_table_container.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/product_price_range.dart';
import '../../core/widgets/promotion_badge.dart';
import '../../core/widgets/scrollable_table_wrapper.dart';
import '../../core/widgets/status_badge.dart';
import 'widgets/variant_upsert_dialog.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;
  final int initialTabIndex; // 0: General, 1: Variants
  final VoidCallback onBack;
  final VoidCallback onProductUpdated;

  const ProductDetailScreen({
    super.key,
    required this.product,
    this.initialTabIndex = 0,
    required this.onBack,
    required this.onProductUpdated,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> with SingleTickerProviderStateMixin {
  final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0);
  final dateFormat = DateFormat('dd/MM/yyyy HH:mm');
  final _formKey = GlobalKey<FormState>();

  late TabController _tabController;
  late Product _currentProduct;
  late int _activeTabIndex;

  // Form Controllers
  late TextEditingController _nameCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _imageUrlCtrl;
  late int _selectedCategoryId;
  late bool _isActive;

  List<Category> _categories = [];
  bool _isLoadingCategories = true;
  bool _isSaving = false;
  bool _isUploadingMainImage = false;

  bool get _hasUnsavedGeneralChanges =>
      _nameCtrl.text.trim() != _currentProduct.name ||
      _descCtrl.text.trim() != _currentProduct.description ||
      _imageUrlCtrl.text.trim() != _currentProduct.imageUrl ||
      _selectedCategoryId != _currentProduct.categoryId ||
      _isActive != _currentProduct.isActive;

  void _onFormFieldChanged() {
    if (mounted) setState(() {});
  }

  void _onTabChanged() {
    if (_tabController.index != _activeTabIndex && mounted) {
      setState(() => _activeTabIndex = _tabController.index);
    }
  }

  @override
  void initState() {
    super.initState();
    _currentProduct = widget.product;
    _activeTabIndex = widget.initialTabIndex.clamp(0, 1);
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: _activeTabIndex,
    )..addListener(_onTabChanged);

    _nameCtrl = TextEditingController(text: _currentProduct.name)..addListener(_onFormFieldChanged);
    _descCtrl = TextEditingController(text: _currentProduct.description)..addListener(_onFormFieldChanged);
    _imageUrlCtrl = TextEditingController(text: _currentProduct.imageUrl)..addListener(_onFormFieldChanged);
    _selectedCategoryId = _currentProduct.categoryId;
    _isActive = _currentProduct.isActive;

    _loadFullDetails();
    _loadCategories();
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _imageUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleBackPressed() async {
    if (!_hasUnsavedGeneralChanges) {
      widget.onBack();
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thay đổi chưa được lưu'),
        content: const Text('Bạn có thay đổi ở mục Thông tin chung chưa lưu. Bạn có chắc muốn rời khỏi trang?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Ở lại')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Bỏ thay đổi', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      widget.onBack();
    }
  }

  Future<void> _loadFullDetails() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    if (_currentProduct.id.isNotEmpty && _currentProduct.id != '0') {
      final detailed = await apiService.getAdminProductById(_currentProduct.id, token: token);
      if (detailed != null && mounted) {
        _currentProduct = detailed;
        _selectedCategoryId = _currentProduct.categoryId;
        _isActive = _currentProduct.isActive;
        _nameCtrl.text = _currentProduct.name;
        _descCtrl.text = _currentProduct.description;
        _imageUrlCtrl.text = _currentProduct.imageUrl;
        setState(() {});
      }
    }
  }

  Future<void> _loadCategories() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    final cats = await apiService.getCategories(token: token);
    if (mounted) {
      setState(() {
        _categories = cats;
        _isLoadingCategories = false;
      });
    }
  }

  Future<void> _uploadMainImage() async {
    if (_isUploadingMainImage) return;
    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    try {
      final file = await FilePicker.pickFile(type: FileType.image);
      if (file == null || !mounted) return;

      setState(() => _isUploadingMainImage = true);
      final bytes = await file.readAsBytes();
      final result = await CloudinaryService.uploadImage(
        bytes: bytes,
        fileName: file.name,
        backendBaseUrl: apiService.baseUrl,
        token: token,
        folder: CloudinaryService.productsFolder,
      );
      if (!mounted) return;
      if (result.isSuccess) {
        setState(() => _imageUrlCtrl.text = result.url!);
        AppToast.success(context, 'Đã tải ảnh đại diện sản phẩm thành công! Nhấn "Lưu thay đổi" để áp dụng.');
      } else {
        AppToast.error(
          context,
          result.errorMessage ?? 'Không thể tải ảnh đại diện sản phẩm.',
        );
      }
    } catch (e) {
      if (mounted) AppToast.error(context, 'Lỗi tải ảnh: $e');
    } finally {
      if (mounted && _isUploadingMainImage) {
        setState(() => _isUploadingMainImage = false);
      }
    }
  }

  Future<void> _saveProductGeneralInfo() async {
    if (_isSaving) return;
    final isValid = _formKey.currentState?.validate() ?? true;
    if (!isValid || _nameCtrl.text.trim().isEmpty) {
      AppToast.warning(context, 'Vui lòng nhập tên sản phẩm');
      return;
    }

    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    setState(() => _isSaving = true);

    String selectedCatName = _currentProduct.category;
    final matched = _categories.where((c) => int.tryParse(c.id) == _selectedCategoryId).toList();
    if (matched.isNotEmpty) {
      selectedCatName = matched.first.name;
    }

    final updatedProduct = Product(
      id: _currentProduct.id,
      name: _nameCtrl.text.trim(),
      sku: _currentProduct.sku,
      category: selectedCatName,
      categoryId: _selectedCategoryId,
      price: _currentProduct.price,
      minPrice: _currentProduct.minPrice,
      maxPrice: _currentProduct.maxPrice,
      totalStock: _currentProduct.totalStock,
      stock: _currentProduct.stock,
      status: _isActive ? _currentProduct.status : 'Ngừng bán',
      isActive: _isActive,
      imageUrl: _imageUrlCtrl.text.trim().isNotEmpty ? _imageUrlCtrl.text.trim() : _currentProduct.imageUrl,
      description: _descCtrl.text.trim(),
      promotion: _currentProduct.promotion,
      hasPromotion: _currentProduct.hasPromotion,
      createdAt: _currentProduct.createdAt,
      variantAttributes: _currentProduct.variantAttributes,
      variants: _currentProduct.variants,
    );

    try {
      final res = await apiService.updateProduct(updatedProduct, token: token);
      if (!mounted) return;
      if (res.success) {
        AppToast.success(context, res.message.isNotEmpty ? res.message : 'Lưu thông tin sản phẩm thành công!');
        widget.onProductUpdated();
        await _loadFullDetails();
      } else {
        AppToast.error(context, res.message.isNotEmpty ? res.message : 'Lưu thông tin sản phẩm thất bại!');
      }
    } catch (e) {
      if (mounted) AppToast.error(context, 'Lỗi lưu thông tin sản phẩm: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _showAddEditVariantDialog([
    ProductVariant? existingVariant,
  ]) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;

    List<Promotion> availablePromos = [];
    try {
      final allPromos = await apiService.getPromotions(token: token);
      availablePromos = allPromos
          .where((p) => p.isActive && p.status == 'ACTIVE')
          .toList();
    } catch (e) {
      debugPrint('Error loading promotions: $e');
    }

    final int currentPromoId =
        (existingVariant?.promotion?.hasPromotion ?? false)
            ? (existingVariant!.promotion!.promotionId ?? 0)
            : 0;

    if (currentPromoId > 0 &&
        !availablePromos.any((p) => p.promotionId == currentPromoId)) {
      try {
        final currentP = await apiService.getPromotionById(
          currentPromoId,
          token: token,
        );
        if (currentP != null) {
          availablePromos.insert(0, currentP);
        }
      } catch (_) {}
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (_) => VariantUpsertDialog(
        product: _currentProduct,
        existingVariant: existingVariant,
        availablePromos: availablePromos,
        initialPromoId: currentPromoId,
        apiService: apiService,
        token: token,
        onSaved: () {
          widget.onProductUpdated();
          _loadFullDetails();
        },
        onCreatePoRequested: existingVariant != null
            ? () {
                widget.onBack();
                Provider.of<NavigationProvider>(context, listen: false)
                    .setIndex(6);
                AppToast.info(
                  context,
                  'Đã chuyển sang "Phiếu nhập hàng". Hãy tạo đơn nhập bổ sung cho "${existingVariant.variantName}".',
                );
              }
            : null,
      ),
    );
  }

  void _deleteVariant(ProductVariant variant) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final token = Provider.of<AuthProvider>(context, listen: false).token;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa biến thể'),
        content: Text('Bạn có chắc chắn muốn xóa biến thể "${variant.variantName}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa biến thể', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (!mounted || _isSaving) return;

      List<ProductVariant> updatedList = List.from(_currentProduct.variants);
      updatedList.removeWhere((v) => v.variantId == variant.variantId);

      final productToSave = Product(
        id: _currentProduct.id,
        name: _currentProduct.name,
        sku: _currentProduct.sku,
        category: _currentProduct.category,
        categoryId: _currentProduct.categoryId,
        price: _currentProduct.price,
        status: _currentProduct.status,
        isActive: _currentProduct.isActive,
        imageUrl: _currentProduct.imageUrl,
        description: _currentProduct.description,
        promotion: _currentProduct.promotion,
        hasPromotion: _currentProduct.hasPromotion,
        createdAt: _currentProduct.createdAt,
        variantAttributes: _currentProduct.variantAttributes,
        variants: updatedList,
      );

      setState(() => _isSaving = true);
      try {
        final res = await apiService.updateProduct(productToSave, token: token);
        if (!mounted) return;
        if (res.success) {
          AppToast.success(context, res.message.isNotEmpty ? res.message : 'Xóa biến thể thành công!');
          widget.onProductUpdated();
          await _loadFullDetails();
        } else {
          AppToast.error(context, res.message.isNotEmpty ? res.message : 'Xóa biến thể thất bại!');
        }
      } catch (e) {
        if (mounted) AppToast.error(context, 'Lỗi xóa biến thể: $e');
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final authProvider = Provider.of<AuthProvider>(context);
    final canUpdate = authProvider.can('Products.Update');
    final canDelete = authProvider.can('Products.Delete');
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderColor = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final surfaceColor = isDark ? AppColors.darkCard : AppColors.lightCard;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildBreadcrumb(textPrimary, textSecondary),
            const SizedBox(height: AppTokens.space12),
            _buildTopHeader(
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              canUpdate: canUpdate,
            ),
            const SizedBox(height: AppTokens.space16),
            _buildTabsHeader(surfaceColor, borderColor, textSecondary),
            const SizedBox(height: AppTokens.space16),
            if (_activeTabIndex == 0)
              _buildGeneralTab(
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                isDark: isDark,
                canUpdate: canUpdate,
              )
            else
              _buildVariantsTab(
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                borderColor: borderColor,
                isDark: isDark,
                canUpdate: canUpdate,
                canDelete: canDelete,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreadcrumb(Color textPrimary, Color textSecondary) {
    return Row(
      children: [
        InkWell(
          onTap: _handleBackPressed,
          borderRadius: BorderRadius.circular(4),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              children: [
                Icon(Icons.arrow_back_rounded, size: 16, color: AppColors.primary),
                SizedBox(width: 4),
                Text('Sản phẩm', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 13)),
              ],
            ),
          ),
        ),
        Text('  /  ', style: TextStyle(color: textSecondary, fontSize: 13)),
        Expanded(
          child: Text(
            _currentProduct.name,
            style: TextStyle(color: textPrimary, fontWeight: FontWeight.w700, fontSize: 13),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildTopHeader({
    required Color textPrimary,
    required Color textSecondary,
    required bool canUpdate,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    _currentProduct.name,
                    style: TextStyle(color: textPrimary, fontWeight: FontWeight.w800, fontSize: 20),
                  ),
                  StatusBadge(
                    label: _currentProduct.isActive ? 'Đang bán' : 'Ngừng bán',
                    isSuccess: _currentProduct.isActive,
                    isDanger: !_currentProduct.isActive,
                  ),
                  if (_currentProduct.hasPromotion)
                    PromotionBadge(productPromotion: _currentProduct.promotion),
                  if (_activeTabIndex == 0 && _hasUnsavedGeneralChanges)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFEA580C).withValues(alpha: 0.35)),
                      ),
                      child: const Text(
                        'Có thay đổi chưa lưu',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFEA580C)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Mã SKU: ${_currentProduct.sku} • Danh mục: ${_currentProduct.category} • ID: #${_currentProduct.id}',
                style: TextStyle(color: textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
        if (_activeTabIndex == 0 && canUpdate) ...[
          const SizedBox(width: 12),
          AppButton(
            label: _isSaving ? 'Đang lưu...' : 'Lưu thay đổi',
            icon: _isSaving ? null : Icons.save_rounded,
            variant: AppButtonVariant.primary,
            onPressed: (_isSaving || !_hasUnsavedGeneralChanges) ? null : _saveProductGeneralInfo,
          ),
        ],
      ],
    );
  }

  Widget _buildTabsHeader(Color surfaceColor, Color borderColor, Color textSecondary) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: TabBar(
        controller: _tabController,
        indicatorColor: AppColors.primary,
        labelColor: AppColors.primary,
        unselectedLabelColor: textSecondary,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
        tabs: [
          const Tab(text: 'Thông tin chung'),
          Tab(text: 'Biến thể (${_currentProduct.variants.length})'),
        ],
      ),
    );
  }

  // --- TAB 1: GENERAL ---
  Widget _buildGeneralTab({
    required Color surfaceColor,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
    required bool isDark,
    required bool canUpdate,
  }) {
    final formCard = _buildGeneralFormCard(
      surfaceColor: surfaceColor,
      borderColor: borderColor,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      isDark: isDark,
      canUpdate: canUpdate,
    );
    final summaryCard = _buildCalculatedSummaryCard(
      surfaceColor: surfaceColor,
      borderColor: borderColor,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      isDark: isDark,
    );

    return Form(
      key: _formKey,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 860) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: formCard),
                const SizedBox(width: AppTokens.space16),
                Expanded(flex: 4, child: summaryCard),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              formCard,
              const SizedBox(height: AppTokens.space16),
              summaryCard,
            ],
          );
        },
      ),
    );
  }

  Widget _buildGeneralFormCard({
    required Color surfaceColor,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
    required bool isDark,
    required bool canUpdate,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Thông tin chung sản phẩm', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: textPrimary)),
          const SizedBox(height: AppTokens.space16),
          AppTextField(
            controller: _nameCtrl,
            labelText: 'Tên sản phẩm (*)',
            hintText: 'Nhập tên dòng sản phẩm',
            readOnly: !canUpdate,
            validator: (val) => (val == null || val.trim().isEmpty) ? 'Vui lòng nhập tên sản phẩm' : null,
          ),
          const SizedBox(height: AppTokens.space16),
          if (_isLoadingCategories)
            const SizedBox(height: 44, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
          else if (_categories.isEmpty)
            InputDecorator(
              decoration: InputDecoration(
                isDense: true,
                labelText: 'Danh mục (*)',
                labelStyle: TextStyle(color: textSecondary, fontSize: 13),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(color: borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(color: borderColor),
                ),
              ),
              child: Text(
                _currentProduct.category,
                style: TextStyle(color: textPrimary, fontSize: 13),
              ),
            )
          else
            AppDropdown<int>(
              labelText: 'Danh mục (*)',
              value: _categories.any((c) => int.tryParse(c.id) == _selectedCategoryId)
                  ? _selectedCategoryId
                  : (int.tryParse(_categories.first.id) ?? 1),
              items: _categories.map((cat) {
                final catId = int.tryParse(cat.id) ?? 1;
                return DropdownMenuItem<int>(
                  value: catId,
                  child: Text(cat.name, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: canUpdate
                  ? (val) {
                      if (val != null) {
                        setState(() => _selectedCategoryId = val);
                      }
                    }
                  : null,
            ),
          const SizedBox(height: AppTokens.space16),
          AppTextField(
            controller: _descCtrl,
            labelText: 'Mô tả sản phẩm',
            maxLines: 4,
            readOnly: !canUpdate,
            hintText: 'Nhập mô tả chi tiết thông số, đặc điểm sản phẩm...',
          ),
          const SizedBox(height: AppTokens.space16),
          Text('Ảnh đại diện chính (Main Image)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: textPrimary)),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildMainImagePreview(isDark, borderColor, textSecondary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppTextField(
                      controller: _imageUrlCtrl,
                      hintText: 'Dán URL ảnh hoặc tải lên từ máy...',
                      readOnly: !canUpdate,
                      suffixIcon: (canUpdate && _imageUrlCtrl.text.isNotEmpty)
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 16),
                              tooltip: 'Xóa URL ảnh',
                              onPressed: () => _imageUrlCtrl.clear(),
                            )
                          : null,
                    ),
                    if (canUpdate) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          AppButton(
                            label: _isUploadingMainImage ? 'Đang tải ảnh...' : 'Tải ảnh từ máy tính',
                            icon: _isUploadingMainImage ? null : Icons.cloud_upload_outlined,
                            variant: AppButtonVariant.primary,
                            onPressed: _isUploadingMainImage ? null : _uploadMainImage,
                          ),
                          Text(
                            'Hỗ trợ JPG, PNG, WEBP, GIF — tối đa 5 MB.',
                            style: TextStyle(fontSize: 11.5, color: textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),
          Row(
            children: [
              Switch(
                value: _isActive,
                onChanged: canUpdate ? (val) => setState(() => _isActive = val) : null,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  _isActive ? 'Trạng thái: Đang kinh doanh (Đang bán)' : 'Trạng thái: Tạm ngừng kinh doanh',
                  style: TextStyle(color: textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMainImagePreview(bool isDark, Color borderColor, Color textSecondary) {
    final imageUrl = _imageUrlCtrl.text.trim();
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: borderColor),
      ),
      child: imageUrl.isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radiusSm - 1),
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (c, e, s) => const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.broken_image_outlined, color: AppColors.danger, size: 26),
                      SizedBox(height: 4),
                      Text('Lỗi ảnh', style: TextStyle(fontSize: 10, color: AppColors.danger)),
                    ],
                  ),
                ),
              ),
            )
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.image_outlined, color: textSecondary, size: 32),
                  const SizedBox(height: 4),
                  Text('Chưa có ảnh', style: TextStyle(fontSize: 10, color: textSecondary)),
                ],
              ),
            ),
    );
  }

  Widget _buildCalculatedSummaryCard({
    required Color surfaceColor,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.analytics_outlined, color: AppColors.primary, size: 18),
              const SizedBox(width: 6),
              Text('Tổng quan tính toán', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: textPrimary)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Các chỉ số dưới đây được tự động tính toán dựa trên dữ liệu biến thể từ Backend API. Không sửa thủ công.',
            style: TextStyle(fontSize: 11, color: textSecondary),
          ),
          const Divider(height: 24),
          _buildReadOnlySummaryRow('Giá nhỏ nhất:', currencyFormat.format(_currentProduct.minPrice), textPrimary, textSecondary),
          _buildReadOnlySummaryRow('Giá lớn nhất:', currencyFormat.format(_currentProduct.maxPrice), textPrimary, textSecondary),
          _buildReadOnlySummaryRow('Tổng tồn kho:', '${_currentProduct.totalStock} sản phẩm', textPrimary, textSecondary),
          _buildReadOnlySummaryRow('Số lượng biến thể:', '${_currentProduct.variants.length} biến thể', textPrimary, textSecondary),
          _buildReadOnlySummaryRow('Ngày khởi tạo:', _currentProduct.createdAt != null ? dateFormat.format(_currentProduct.createdAt!) : 'N/A', textPrimary, textSecondary),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: isDark ? Colors.blue.withValues(alpha: 0.2) : const Color(0xFFDBEAFE)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Khoảng giá hiển thị: ',
                    style: TextStyle(fontSize: 11, color: textSecondary),
                  ),
                ),
                ProductPriceRange(product: _currentProduct, compact: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlySummaryRow(String label, String value, Color textPrimary, Color textSecondary) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: textSecondary, fontSize: 12)),
          Text(value, style: TextStyle(color: textPrimary, fontWeight: FontWeight.w700, fontSize: 12.5)),
        ],
      ),
    );
  }

  // --- TAB 2: VARIANTS ---
  Widget _buildVariantsTab({
    required Color textPrimary,
    required Color textSecondary,
    required Color borderColor,
    required bool isDark,
    required bool canUpdate,
    required bool canDelete,
  }) {
    final showActions = canUpdate || canDelete;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Danh sách biến thể (${_currentProduct.variants.length})',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: textPrimary),
                  ),
                  Text(
                    'Quản lý thông số giá, số lượng tồn kho và thuộc tính động từng biến thể',
                    style: TextStyle(fontSize: 12, color: textSecondary),
                  ),
                ],
              ),
            ),
            if (canUpdate) ...[
              const SizedBox(width: 12),
              AppButton(
                label: 'Thêm biến thể mới',
                icon: Icons.add_circle_outline_rounded,
                variant: AppButtonVariant.primary,
                onPressed: () => _showAddEditVariantDialog(),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppTokens.space12),
        DataTableContainer(
          child: _currentProduct.variants.isEmpty
              ? const EmptyState(
                  title: 'Sản phẩm chưa có biến thể nào',
                  message: 'Nhấn nút "Thêm biến thể mới" ở trên để tạo biến thể đầu tiên cho dòng sản phẩm này.',
                  icon: Icons.style_outlined,
                )
              : ScrollableTableWrapper(
                  child: DataTable(
                    columnSpacing: 12,
                    horizontalMargin: 12,
                    headingRowHeight: 40,
                    dataRowMinHeight: 54,
                    dataRowMaxHeight: 62,
                    headingRowColor: WidgetStateProperty.all(
                      isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                    ),
                    columns: [
                      const DataColumn(label: Text('Biến thể', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12))),
                      const DataColumn(label: Text('Giá bán', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12))),
                      const DataColumn(label: Text('Giá vốn (BQGQ)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12))),
                      const DataColumn(label: Text('Tồn kho', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12))),
                      const DataColumn(label: Text('Khuyến mãi', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12))),
                      const DataColumn(label: Text('Trạng thái', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12))),
                      if (showActions)
                        const DataColumn(label: Text('Thao tác', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12))),
                    ],
                    rows: _currentProduct.variants.map((v) {
                      final hasVarPromo = v.promotion != null && v.promotion!.hasPromotion;
                      final effectiveSellPrice = hasVarPromo ? v.promotion!.promotionalPrice : v.price;
                      final hasCost = (v.costPrice ?? 0) > 0;
                      final unitMargin = hasCost ? (effectiveSellPrice - v.costPrice!) : 0.0;
                      final marginPct = (hasCost && effectiveSellPrice > 0) ? (unitMargin / effectiveSellPrice) * 100 : 0.0;
                      final attrsSummary = v.attributes.entries
                          .map((e) => '${e.key}: ${e.value}')
                          .join(' • ');

                      return DataRow(
                        cells: [
                          DataCell(
                            SizedBox(
                              width: 220,
                              child: Row(
                                children: [
                                  _buildVariantThumbnail(v.imageUrl, isDark, borderColor, textSecondary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Tooltip(
                                          message: v.variantName,
                                          waitDuration: const Duration(milliseconds: 300),
                                          child: Text(
                                            v.variantName,
                                            style: TextStyle(color: textPrimary, fontWeight: FontWeight.w600, fontSize: 12.5),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (attrsSummary.isNotEmpty)
                                          Tooltip(
                                            message: attrsSummary,
                                            waitDuration: const Duration(milliseconds: 300),
                                            child: Text(
                                              attrsSummary,
                                              style: TextStyle(color: textSecondary, fontSize: 11),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          DataCell(_buildVariantPriceCell(v, hasVarPromo, textPrimary, textSecondary)),
                          DataCell(
                            hasCost
                                ? Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        currencyFormat.format(v.costPrice!),
                                        style: TextStyle(color: textPrimary, fontWeight: FontWeight.w600, fontSize: 12),
                                      ),
                                      Text(
                                        'Biên lãi: ${marginPct.toStringAsFixed(1)}%',
                                        style: TextStyle(
                                          color: unitMargin >= 0 ? AppColors.success : AppColors.danger,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  )
                                : Text('Chưa nhập', style: TextStyle(color: textSecondary, fontSize: 11.5, fontStyle: FontStyle.italic)),
                          ),
                          DataCell(
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${v.stockQuantity}',
                                      style: TextStyle(color: textPrimary, fontWeight: FontWeight.w700, fontSize: 12.5),
                                    ),
                                    const SizedBox(width: 6),
                                    _buildVariantStockBadge(v.stockQuantity, isDark),
                                  ],
                                ),
                                if (v.stockQuantity <= 10) ...[
                                  const SizedBox(height: 2),
                                  _buildQuickImportLink(v, isDark),
                                ],
                              ],
                            ),
                          ),
                          DataCell(PromotionBadge(variantPromotion: v.promotion, isVariant: true, compact: true)),
                          DataCell(
                            StatusBadge(
                              label: v.isActive ? 'Đang bán' : 'Ngừng bán',
                              isSuccess: v.isActive,
                              isDanger: !v.isActive,
                            ),
                          ),
                          if (showActions)
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (canUpdate)
                                    IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                                      icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.primary),
                                      tooltip: 'Chỉnh sửa biến thể',
                                      onPressed: () => _showAddEditVariantDialog(v),
                                    ),
                                  if (canDelete)
                                    IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                                      icon: const Icon(Icons.delete_outline_rounded, size: 16, color: AppColors.danger),
                                      tooltip: 'Xóa biến thể',
                                      onPressed: () => _deleteVariant(v),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildVariantThumbnail(String? imageUrl, bool isDark, Color borderColor, Color textSecondary) {
    final url = imageUrl?.trim() ?? '';
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor),
      ),
      child: url.isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(Icons.devices_outlined, size: 15, color: textSecondary),
              ),
            )
          : Icon(Icons.image_outlined, size: 15, color: textSecondary),
    );
  }

  Widget _buildVariantPriceCell(
    ProductVariant v,
    bool hasVarPromo,
    Color textPrimary,
    Color textSecondary,
  ) {
    if (!hasVarPromo) {
      return Text(
        currencyFormat.format(v.price),
        style: TextStyle(color: textPrimary, fontWeight: FontWeight.w700, fontSize: 12.5),
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          currencyFormat.format(v.promotion!.promotionalPrice),
          style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
        Text(
          currencyFormat.format(v.price),
          style: TextStyle(
            color: textSecondary,
            fontSize: 10.5,
            decoration: TextDecoration.lineThrough,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickImportLink(ProductVariant v, bool isDark) {
    return Tooltip(
      message: 'Tạo phiếu nhập hàng (PO) cho biến thể này',
      child: InkWell(
        onTap: () {
          widget.onBack();
          Provider.of<NavigationProvider>(context, listen: false).setIndex(6);
          AppToast.info(
            context,
            'Đã chuyển sang "Phiếu nhập hàng". Hãy tạo đơn nhập bổ sung cho "${v.variantName}".',
          );
        },
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF431407) : const Color(0xFFFFF7ED),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: const Color(0xFFEA580C).withValues(alpha: 0.4)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_shopping_cart_rounded, size: 10, color: Color(0xFFEA580C)),
              SizedBox(width: 3),
              Text(
                '+ Nhập hàng',
                style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: Color(0xFFEA580C)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVariantStockBadge(int stock, bool isDark) {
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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: textColor),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
