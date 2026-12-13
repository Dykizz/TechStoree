import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:techstore_admin/core/models/product.dart';
import 'package:techstore_admin/core/models/promotion.dart';
import 'package:techstore_admin/core/models/voucher.dart';
import 'package:techstore_admin/core/providers/auth_provider.dart';
import 'package:techstore_admin/core/providers/navigation_provider.dart';
import 'package:techstore_admin/core/providers/theme_provider.dart';
import 'package:techstore_admin/core/services/api_service.dart';
import 'package:techstore_admin/core/widgets/app_sidebar.dart';
import 'package:techstore_admin/core/widgets/app_toggle_group.dart';
import 'package:techstore_admin/features/promotions/models/unified_promotion_item.dart';
import 'package:techstore_admin/features/promotions/unified_promotions_screen.dart';

class _FakeAuthProvider extends AuthProvider {
  final Set<String> _perms;

  _FakeAuthProvider({required Set<String> permissions})
      : _perms = permissions.map((p) => p.toLowerCase()).toSet();

  @override
  bool get isLoggedIn => true;

  @override
  String get userName => 'Admin Test';

  @override
  String get userEmail => 'admin@techstoree.vn';

  @override
  String get userRole => 'ADMIN';

  @override
  List<String> get userRoles => const ['ADMIN'];

  @override
  bool get isAdmin => true;

  @override
  String? get token => 'test-token';

  @override
  bool can(String permission) => _perms.contains(permission.trim().toLowerCase());
}

class _FakePromotionsApiService extends ApiService {
  int getPromotionsCalls = 0;
  int getVouchersCalls = 0;
  Promotion? createdPromotion;
  Voucher? createdVoucher;

  final List<Promotion> promotions;
  final List<Voucher> vouchers;

  _FakePromotionsApiService({
    List<Promotion>? initialPromotions,
    List<Voucher>? initialVouchers,
  })  : promotions = initialPromotions ??
            [
              Promotion(
                promotionId: 1,
                name: 'Sale Giáng sinh',
                discountType: 'PERCENTAGE',
                discountValue: 15,
                startDate: DateTime.now().subtract(const Duration(days: 2)),
                endDate: DateTime.now().add(const Duration(days: 10)),
                isActive: true,
                createdAt: DateTime.now().subtract(const Duration(days: 3)),
                status: 'ACTIVE',
                variantCount: 4,
              ),
            ],
        vouchers = initialVouchers ??
            [
              Voucher(
                voucherId: 10,
                code: 'NOEL100K',
                title: 'Giảm 100K dịp Noel',
                discountType: 'FIXED_AMOUNT',
                discountValue: 100000,
                minOrderValue: 1000000,
                usageLimit: 100,
                usedCount: 12,
                limitPerUser: 1,
                startDate: DateTime.now().subtract(const Duration(days: 1)),
                endDate: DateTime.now().add(const Duration(days: 12)),
                isActive: true,
                isPublic: true,
                createdAt: DateTime.now().subtract(const Duration(days: 2)),
                status: 'ACTIVE',
              ),
            ];

  @override
  Future<List<Promotion>> getAdminPromotions({
    bool? isActive,
    String? search,
    String? status,
    String? token,
  }) async {
    getPromotionsCalls++;
    return List<Promotion>.from(promotions);
  }

  @override
  Future<List<Voucher>> getAllVouchers({
    bool? isActive,
    String? search,
    String? status,
    bool throwOnError = false,
    String? token,
  }) async {
    getVouchersCalls++;
    return List<Voucher>.from(vouchers);
  }

  @override
  Future<List<Product>> getAdminProductsWithVariants({
    String? search,
    String? token,
  }) async {
    return const [];
  }

  @override
  Future<ApiResult> createPromotion(Promotion promotion, {String? token}) async {
    createdPromotion = promotion;
    final saved = Promotion(
      promotionId: 99,
      name: promotion.name,
      description: promotion.description,
      discountType: promotion.discountType,
      discountValue: promotion.discountValue,
      startDate: promotion.startDate,
      endDate: promotion.endDate,
      isActive: promotion.isActive,
      createdAt: DateTime.now(),
      status: 'ACTIVE',
      variantCount: promotion.variantIds.length,
      variantIds: promotion.variantIds,
    );
    promotions.add(saved);
    return ApiResult(success: true, message: 'OK', data: saved);
  }

  @override
  Future<ApiResult> createVoucher(Voucher voucher, {String? token}) async {
    createdVoucher = voucher;
    final saved = Voucher(
      voucherId: 99,
      code: voucher.code,
      title: voucher.title,
      description: voucher.description,
      discountType: voucher.discountType,
      discountValue: voucher.discountValue,
      minOrderValue: voucher.minOrderValue,
      maxDiscountAmount: voucher.maxDiscountAmount,
      usageLimit: voucher.usageLimit,
      usedCount: 0,
      limitPerUser: voucher.limitPerUser,
      startDate: voucher.startDate,
      endDate: voucher.endDate,
      isActive: voucher.isActive,
      isPublic: voucher.isPublic,
      createdAt: DateTime.now(),
      status: 'ACTIVE',
    );
    vouchers.add(saved);
    return ApiResult(success: true, message: 'OK', data: saved);
  }

  @override
  Future<Promotion?> getPromotionById(int id, {String? token}) async {
    return promotions.where((p) => p.promotionId == id).firstOrNull;
  }
}

Widget _buildTestApp({
  required AuthProvider authProvider,
  required ApiService apiService,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
      ChangeNotifierProvider<NavigationProvider>(create: (_) => NavigationProvider()),
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<ApiService>.value(value: apiService),
    ],
    child: MaterialApp(
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets(
    'UnifiedPromotionsScreen merges promotions & vouchers and filters across pills',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = _FakePromotionsApiService();
      final auth = _FakeAuthProvider(
        permissions: {
          'Promotions.View',
          'Promotions.Create',
          'Promotions.Edit',
          'Promotions.Delete',
          'Vouchers.View',
          'Vouchers.Create',
          'Vouchers.Edit',
          'Vouchers.Delete',
        },
      );

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: auth,
          apiService: api,
          child: const UnifiedPromotionsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Tab "Tất cả": hiện cả Promotion và Voucher
      expect(find.text('Sale Giáng sinh'), findsOneWidget);
      expect(find.text('NOEL100K'), findsOneWidget);

      // Lọc "Sản phẩm"
      await tester.tap(find.byKey(const ValueKey('unified_promo_filter_product')));
      await tester.pumpAndSettle();
      expect(find.text('Sale Giáng sinh'), findsOneWidget);
      expect(find.text('NOEL100K'), findsNothing);

      // Lọc "Voucher"
      await tester.tap(find.byKey(const ValueKey('unified_promo_filter_voucher')));
      await tester.pumpAndSettle();
      expect(find.text('Sale Giáng sinh'), findsNothing);
      expect(find.text('NOEL100K'), findsOneWidget);

      // Quay lại "Tất cả"
      await tester.tap(find.byKey(const ValueKey('unified_promo_filter_all')));
      await tester.pumpAndSettle();
      expect(find.text('Sale Giáng sinh'), findsOneWidget);
      expect(find.text('NOEL100K'), findsOneWidget);
    },
  );

  testWidgets(
    'UnifiedPromotionFormDialog switches to Voucher radio and submits with default limitPerUser = 1',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = _FakePromotionsApiService();
      final auth = _FakeAuthProvider(
        permissions: {
          'Promotions.View',
          'Promotions.Create',
          'Vouchers.View',
          'Vouchers.Create',
        },
      );

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: auth,
          apiService: api,
          child: const UnifiedPromotionsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Mở dialog "Tạo chương trình"
      await tester.tap(find.byKey(const ValueKey('unified_create_promotion_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Tạo chương trình khuyến mãi'), findsOneWidget);
      expect(find.text('Cấu hình khuyến mãi sản phẩm'), findsOneWidget);

      // Chuyển Radio sang "Khuyến mãi theo voucher"
      await tester.tap(find.byKey(const ValueKey('unified_promo_kind_voucher')));
      await tester.pumpAndSettle();

      expect(find.text('Cấu hình voucher'), findsOneWidget);
      expect(find.byKey(const ValueKey('unified_voucher_code_field')), findsOneWidget);

      // Nhập thông tin voucher
      await tester.enterText(
        find.byKey(const ValueKey('unified_promo_name_field')),
        'Ưu đãi Tết 2027',
      );
      await tester.enterText(
        find.byKey(const ValueKey('unified_voucher_code_field')),
        'TET2027',
      );
      await tester.enterText(
        find.byKey(const ValueKey('unified_voucher_discount_field')),
        '150000',
      );
      await tester.enterText(
        find.byKey(const ValueKey('unified_voucher_min_order_field')),
        '1200000',
      );
      await tester.enterText(
        find.byKey(const ValueKey('unified_voucher_usage_limit_field')),
        '50',
      );

      // Bấm submit trong footer dialog ("Tạo chương trình")
      final dialogSubmitBtn = find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Tạo chương trình'),
      );
      await tester.tap(dialogSubmitBtn);
      await tester.pumpAndSettle();

      expect(api.createdVoucher, isNotNull);
      expect(api.createdVoucher!.code, 'TET2027');
      expect(api.createdVoucher!.title, 'Ưu đãi Tết 2027');
      expect(api.createdVoucher!.discountType, 'FIXED_AMOUNT');
      expect(api.createdVoucher!.discountValue, 150000);
      expect(api.createdVoucher!.minOrderValue, 1200000);
      expect(api.createdVoucher!.usageLimit, 50);
      expect(api.createdVoucher!.limitPerUser, 1);
      expect(api.createdVoucher!.isPublic, isTrue);
    },
  );

  testWidgets(
    'UnifiedPromotionsScreen respects RBAC when user only has Vouchers.View',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = _FakePromotionsApiService();
      final auth = _FakeAuthProvider(permissions: {'Vouchers.View'});

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: auth,
          apiService: api,
          child: const UnifiedPromotionsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(api.getPromotionsCalls, 0);
      expect(api.getVouchersCalls, 1);
      expect(find.text('NOEL100K'), findsOneWidget);
      expect(find.text('Sale Giáng sinh'), findsNothing);
      // Không có quyền Create -> ẩn nút Tạo chương trình
      expect(find.byKey(const ValueKey('unified_create_promotion_btn')), findsNothing);
    },
  );

  testWidgets(
    'AppSidebar merges Promotions and Vouchers into a single Khuyến mãi entry',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = _FakePromotionsApiService();
      final auth = _FakeAuthProvider(
        permissions: {'Promotions.View', 'Vouchers.View'},
      );

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: auth,
          apiService: api,
          child: const AppSidebar(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Khuyến mãi'), findsOneWidget);
      expect(find.text('Khuyến mãi & giảm giá'), findsNothing);
      expect(find.text('Mã giảm giá voucher'), findsNothing);
    },
  );

  testWidgets(
    'AppToggleGroup enforces single selection and does not deselect when re-clicking active item',
    (tester) async {
      PromotionHubFilter current = PromotionHubFilter.all;
      int onChangedCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => AppToggleGroup<PromotionHubFilter>(
                value: current,
                isDark: false,
                items: const [
                  AppToggleGroupItem(
                    key: ValueKey('tg_all'),
                    value: PromotionHubFilter.all,
                    label: 'Tất cả',
                    count: 2,
                  ),
                  AppToggleGroupItem(
                    key: ValueKey('tg_product'),
                    value: PromotionHubFilter.product,
                    label: 'Sản phẩm',
                    count: 1,
                  ),
                  AppToggleGroupItem(
                    key: ValueKey('tg_voucher'),
                    value: PromotionHubFilter.voucher,
                    label: 'Voucher',
                    count: 1,
                  ),
                ],
                onChanged: (next) {
                  onChangedCount++;
                  setState(() => current = next);
                },
              ),
            ),
          ),
        ),
      );

      // Click lại mục đang active ("Tất cả") -> không bỏ chọn, không gọi onChanged
      await tester.tap(find.byKey(const ValueKey('tg_all')));
      await tester.pumpAndSettle();
      expect(current, PromotionHubFilter.all);
      expect(onChangedCount, 0);

      // Chuyển sang "Voucher" -> cập nhật sang Voucher
      await tester.tap(find.byKey(const ValueKey('tg_voucher')));
      await tester.pumpAndSettle();
      expect(current, PromotionHubFilter.voucher);
      expect(onChangedCount, 1);

      // Click lại "Voucher" đang active -> giữ nguyên Voucher, không gọi onChanged
      await tester.tap(find.byKey(const ValueKey('tg_voucher')));
      await tester.pumpAndSettle();
      expect(current, PromotionHubFilter.voucher);
      expect(onChangedCount, 1);
    },
  );

  testWidgets(
    'UnifiedPromotionsScreen resets pagination to page 1 when switching ToggleGroup and combines with search',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // Tạo 12 promotion để có 2 trang (mặc định 10 mục/trang) + 1 voucher
      final manyPromos = List.generate(
        12,
        (i) => Promotion(
          promotionId: i + 1,
          name: 'KM Sản Phẩm ${i + 1}',
          discountType: 'PERCENTAGE',
          discountValue: 10,
          startDate: DateTime.now().subtract(const Duration(days: 1)),
          endDate: DateTime.now().add(const Duration(days: 10)),
          isActive: true,
          createdAt: DateTime.now().subtract(Duration(hours: i)),
          status: 'ACTIVE',
          variantCount: 2,
        ),
      );
      final api = _FakePromotionsApiService(initialPromotions: manyPromos);
      final auth = _FakeAuthProvider(
        permissions: {'Promotions.View', 'Vouchers.View'},
      );

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: auth,
          apiService: api,
          child: const UnifiedPromotionsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Chuyển sang trang 2
      await tester.tap(find.text('2').last);
      await tester.pumpAndSettle();

      // Đổi ToggleGroup sang "Voucher" -> tự reset về trang 1 và hiện NOEL100K
      await tester.tap(find.byKey(const ValueKey('unified_promo_filter_voucher')));
      await tester.pumpAndSettle();
      expect(find.text('NOEL100K'), findsOneWidget);

      // Click lại "Voucher" đang active -> vẫn hiện NOEL100K (không bị bỏ chọn)
      await tester.tap(find.byKey(const ValueKey('unified_promo_filter_voucher')));
      await tester.pumpAndSettle();
      expect(find.text('NOEL100K'), findsOneWidget);

      // Chuyển về "Sản phẩm" và gõ tìm kiếm "KM Sản Phẩm 12"
      await tester.tap(find.byKey(const ValueKey('unified_promo_filter_product')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'KM Sản Phẩm 12');
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(DataTable), matching: find.text('KM Sản Phẩm 12')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byType(DataTable), matching: find.text('KM Sản Phẩm 1')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Order-scope promotion detail shows KM code, min order, usedCount, and hides wallet stats',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = _FakePromotionsApiService(
        initialPromotions: [
          Promotion(
            promotionId: 1,
            name: 'Sale Tai Nghe',
            scope: 'PRODUCT',
            discountType: 'PERCENTAGE',
            discountValue: 10,
            startDate: DateTime.now().subtract(const Duration(days: 1)),
            endDate: DateTime.now().add(const Duration(days: 10)),
            isActive: true,
            createdAt: DateTime.now().subtract(const Duration(days: 2)),
            status: 'ACTIVE',
            variantCount: 3,
            usedCount: 3,
          ),
          Promotion(
            promotionId: 2,
            name: 'Giảm 700K Đơn Từ 15 Triệu',
            scope: 'ORDER',
            minOrderValue: 15000000,
            discountType: 'FIXED_AMOUNT',
            discountValue: 700000,
            startDate: DateTime.now().subtract(const Duration(days: 1)),
            endDate: DateTime.now().add(const Duration(days: 10)),
            isActive: true,
            createdAt: DateTime.now().subtract(const Duration(days: 1)),
            status: 'ACTIVE',
            usedCount: 5,
          ),
        ],
      );
      final auth = _FakeAuthProvider(
        permissions: {'Promotions.View', 'Promotions.Update', 'Vouchers.View'},
      );

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: auth,
          apiService: api,
          child: const UnifiedPromotionsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Chọn dòng Hóa đơn -> mở Quick View -> bấm "Chi tiết"
      await tester.tap(find.text('Giảm 700K Đơn Từ 15 Triệu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chi tiết'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('unified_promotion_detail_dialog')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('unified_promotion_detail_dialog')),
          matching: find.text('KM0002'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('unified_promotion_detail_dialog')),
          matching: find.text('5 đơn hàng'),
        ),
        findsOneWidget,
      );
      expect(find.text('Đã lưu vào ví khách'), findsNothing);
      expect(find.text('Giới hạn mỗi khách'), findsNothing);
    },
  );
}

