import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:techstore_admin/core/models/order_promotion.dart';
import 'package:techstore_admin/core/models/product.dart';
import 'package:techstore_admin/core/models/promotion.dart';
import 'package:techstore_admin/core/models/promotion_campaign.dart';
import 'package:techstore_admin/core/models/voucher.dart';
import 'package:techstore_admin/core/providers/auth_provider.dart';
import 'package:techstore_admin/core/providers/navigation_provider.dart';
import 'package:techstore_admin/core/providers/theme_provider.dart';
import 'package:techstore_admin/core/services/api_service.dart';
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
  final List<PromotionCampaign> campaigns;
  final List<Promotion> productPromotions;
  final List<OrderPromotion> orderPromotions;
  final List<Voucher> vouchers;

  PromotionCampaign? createdCampaign;
  OrderPromotion? createdOrderPromotion;
  Voucher? createdVoucher;

  _FakePromotionsApiService({
    List<PromotionCampaign>? initialCampaigns,
    List<Promotion>? initialProductPromotions,
    List<OrderPromotion>? initialOrderPromotions,
    List<Voucher>? initialVouchers,
  })  : productPromotions = initialProductPromotions ??
            [
              Promotion(
                promotionId: 1,
                campaignId: 1,
                campaignCode: 'CT0001',
                campaignName: 'Chiến dịch Tết 2026',
                name: 'Sale Tai Nghe Sony',
                discountType: 'PERCENTAGE',
                discountValue: 15,
                startDate: DateTime(2026, 1, 1),
                endDate: DateTime(2026, 12, 31),
                isActive: true,
                createdAt: DateTime(2026, 1, 1),
                status: 'ACTIVE',
                variantCount: 4,
                usedCount: 3,
              ),
            ],
        orderPromotions = initialOrderPromotions ??
            [
              OrderPromotion(
                orderPromotionId: 2,
                campaignId: 1,
                campaignCode: 'CT0001',
                campaignName: 'Chiến dịch Tết 2026',
                name: 'Giảm 700K Đơn Từ 15 Triệu',
                minOrderValue: 15000000,
                discountType: 'FIXED_AMOUNT',
                discountValue: 700000,
                startDate: DateTime(2026, 1, 1),
                endDate: DateTime(2026, 12, 31),
                isActive: true,
                createdAt: DateTime(2026, 1, 2),
                status: 'ACTIVE',
                usedCount: 5,
              ),
            ],
        vouchers = initialVouchers ??
            [
              Voucher(
                voucherId: 10,
                campaignId: 1,
                campaignCode: 'CT0001',
                campaignName: 'Chiến dịch Tết 2026',
                code: 'NOEL100K',
                title: 'Giảm 100K dịp Noel',
                discountType: 'FIXED_AMOUNT',
                discountValue: 100000,
                minOrderValue: 1000000,
                usageLimit: 100,
                usedCount: 12,
                limitPerUser: 1,
                startDate: DateTime(2026, 1, 1),
                endDate: DateTime(2026, 12, 31),
                isActive: true,
                isPublic: true,
                createdAt: DateTime(2026, 1, 3),
                status: 'ACTIVE',
              ),
            ],
        campaigns = initialCampaigns ??
            [
              PromotionCampaign(
                campaignId: 1,
                campaignCode: 'CT0001',
                name: 'Chiến dịch Tết 2026',
                description: 'Ưu đãi toàn bộ dịp Tết',
                startDate: DateTime(2026, 1, 1),
                endDate: DateTime(2026, 12, 31),
                isActive: true,
                createdAt: DateTime(2026, 1, 1),
                status: 'ACTIVE',
                productPromotionCount: 1,
                orderPromotionCount: 1,
                voucherCount: 1,
              ),
            ];

  @override
  Future<List<PromotionCampaign>> getPromotionCampaigns({
    String? token,
    String? status,
    bool? isActive,
    String? search,
  }) async {
    return campaigns.map((c) {
      final prodCount =
          productPromotions.where((p) => p.campaignId == c.campaignId).length;
      final ordCount =
          orderPromotions.where((o) => o.campaignId == c.campaignId).length;
      final vcCount =
          vouchers.where((v) => v.campaignId == c.campaignId).length;
      return c.copyWith(
        productPromotionCount: prodCount,
        orderPromotionCount: ordCount,
        voucherCount: vcCount,
      );
    }).toList();
  }

  @override
  Future<PromotionCampaign?> getPromotionCampaignById(
    int id, {
    String? token,
  }) async {
    final c = campaigns.where((e) => e.campaignId == id).firstOrNull;
    if (c == null) return null;
    final prods = productPromotions.where((p) => p.campaignId == id).toList();
    final ords = orderPromotions.where((o) => o.campaignId == id).toList();
    final vcs = vouchers.where((v) => v.campaignId == id).toList();
    return c.copyWith(
      productPromotionCount: prods.length,
      orderPromotionCount: ords.length,
      voucherCount: vcs.length,
      productPromotions: prods,
      orderPromotions: ords,
      vouchers: vcs,
    );
  }

  @override
  Future<ApiResult> createPromotionCampaign(
    PromotionCampaign campaign, {
    String? token,
  }) async {
    final saved = campaign.copyWith(
      campaignId: campaigns.length + 1,
      status: 'ACTIVE',
      createdAt: DateTime.now(),
    );
    createdCampaign = saved;
    campaigns.add(saved);
    return ApiResult(success: true, message: 'OK', data: saved);
  }

  @override
  Future<List<Product>> getAdminProductsWithVariants({
    String? search,
    String? token,
  }) async {
    return const [];
  }

  @override
  Future<Promotion?> getPromotionById(int id, {String? token}) async {
    return productPromotions.where((p) => p.promotionId == id).firstOrNull;
  }

  @override
  Future<OrderPromotion?> getOrderPromotionById(int id, {String? token}) async {
    return orderPromotions.where((o) => o.orderPromotionId == id).firstOrNull;
  }

  @override
  Future<Voucher?> getVoucherById(int id, {String? token}) async {
    return vouchers.where((v) => v.voucherId == id).firstOrNull;
  }

  @override
  Future<ApiResult> createOrderPromotion(
    OrderPromotion promo, {
    String? token,
  }) async {
    createdOrderPromotion = promo;
    final saved = promo.copyWith(
      orderPromotionId: 50,
      createdAt: DateTime.now(),
      status: 'ACTIVE',
    );
    orderPromotions.add(saved);
    return ApiResult(success: true, message: 'OK', data: saved);
  }

  @override
  Future<ApiResult> createVoucher(Voucher voucher, {String? token}) async {
    createdVoucher = voucher;
    final saved = Voucher(
      voucherId: 99,
      campaignId: voucher.campaignId,
      campaignCode: 'CT${voucher.campaignId.toString().padLeft(4, '0')}',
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
      isActive: voucher.isActive,
      isPublic: voucher.isPublic,
      createdAt: DateTime.now(),
      status: 'ACTIVE',
    );
    vouchers.add(saved);
    return ApiResult(success: true, message: 'OK', data: saved);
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
    '2-tier Main-Subform opens campaign details in fixed 50/50 split, switches 3 child tabs, and closes',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = _FakePromotionsApiService();
      final auth = _FakeAuthProvider(
        permissions: {
          'Promotions.View',
          'Promotions.Create',
          'Promotions.Update',
          'Vouchers.View',
          'Vouchers.Create',
          'Vouchers.Update',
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

      // Ban đầu mở sẵn bố cục chia đôi 50/50 (không có cột Đã dùng) + Placeholder phải
      expect(find.byKey(const ValueKey('campaign_row_1')), findsOneWidget);
      expect(find.text('1 SP • 1 HĐ • 1 VC'), findsOneWidget);
      expect(find.text('Đã dùng'), findsNothing);
      expect(find.byKey(const ValueKey('campaign_subform_placeholder')), findsOneWidget);
      expect(find.text('Chưa chọn đợt khuyến mãi'), findsOneWidget);
      expect(find.byKey(const ValueKey('campaign_subform_panel')), findsNothing);

      final placeholderSizeBefore = tester.getSize(
        find.byKey(const ValueKey('campaign_subform_placeholder')),
      );

      // Click dòng Đợt khuyến mãi -> mở Subform bên phải giữ nguyên kích thước 50/50 không nhảy layout
      await tester.tap(find.text('Chiến dịch Tết 2026'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('campaign_subform_panel')), findsOneWidget);
      final subformSizeAfter = tester.getSize(
        find.byKey(const ValueKey('campaign_subform_panel')),
      );
      expect(subformSizeAfter.width, closeTo(placeholderSizeBefore.width, 0.5));
      expect(subformSizeAfter.height, closeTo(placeholderSizeBefore.height, 0.5));
      expect(find.text('Sale Tai Nghe Sony'), findsOneWidget);
      expect(find.textContaining('Đã dùng 3 lượt'), findsOneWidget);

      // Chuyển sang tab Hóa đơn -> xem KM hóa đơn tự động
      await tester.tap(find.byKey(const ValueKey('subform_tab_order')));
      await tester.pumpAndSettle();
      expect(find.text('Giảm 700K Đơn Từ 15 Triệu'), findsOneWidget);
      expect(find.textContaining('Đã dùng 5 lượt'), findsOneWidget);

      // Click dòng Hóa đơn -> mở Detail Modal, kiểm tra mã HD0002 & không có ví khách
      await tester.tap(find.text('Giảm 700K Đơn Từ 15 Triệu'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('unified_promotion_detail_dialog')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('unified_promotion_detail_dialog')),
          matching: find.text('HD0002'),
        ),
        findsOneWidget,
      );
      expect(find.text('5 đơn hàng'), findsOneWidget);
      expect(find.text('Đã lưu vào ví khách'), findsNothing);
      expect(find.text('Giới hạn mỗi khách'), findsNothing);

      await tester.tap(find.text('Đóng').last);
      await tester.pumpAndSettle();

      // Chuyển sang tab Voucher -> xem mã NOEL100K & lượt dùng
      await tester.tap(find.byKey(const ValueKey('subform_tab_voucher')));
      await tester.pumpAndSettle();
      expect(find.text('NOEL100K'), findsOneWidget);
      expect(find.textContaining('Đã dùng 12/100'), findsOneWidget);

      // Đóng Subform về lại Placeholder mở sẵn
      await tester.tap(find.byKey(const ValueKey('subform_close_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('campaign_subform_panel')), findsNothing);
      expect(find.byKey(const ValueKey('campaign_subform_placeholder')), findsOneWidget);
    },
  );

  testWidgets(
    'Creating OrderPromotion inside Campaign Subform binds campaignId without child date pickers',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = _FakePromotionsApiService();
      final auth = _FakeAuthProvider(
        permissions: {'Promotions.View', 'Promotions.Create', 'Vouchers.View'},
      );

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: auth,
          apiService: api,
          child: const UnifiedPromotionsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Chọn Đợt -> chuyển tab Hóa đơn -> nhấn "Thêm vào đợt"
      await tester.tap(find.text('Chiến dịch Tết 2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('subform_tab_order')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('subform_add_child_btn')));
      await tester.pumpAndSettle();

      // Không nhập tên KM hóa đơn -> tự sinh tên từ mức giảm & điều kiện đơn
      expect(find.text('Đợt: CT0001 — Chiến dịch Tết 2026'), findsOneWidget);
      expect(find.text('Ngày bắt đầu'), findsNothing);
      expect(find.text('Ngày kết thúc'), findsNothing);

      final numericFields = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(numericFields.at(0), '10');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Thêm vào đợt'));
      await tester.pumpAndSettle();

      expect(api.createdOrderPromotion, isNotNull);
      expect(api.createdOrderPromotion!.campaignId, 1);
      expect(api.createdOrderPromotion!.name, 'Giảm 10% cho mọi đơn hàng');
      expect(api.createdOrderPromotion!.discountValue, 10);
    },
  );

  testWidgets(
    'Editing active used promotion locks discount field and displays clear explanation banner',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = _FakePromotionsApiService();
      final auth = _FakeAuthProvider(
        permissions: {
          'Promotions.View',
          'Promotions.Update',
          'Vouchers.View',
          'Vouchers.Update',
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

      // Mở đợt CT0001 -> bấm Sửa trên KM Sản phẩm đang ACTIVE & usedCount = 3
      await tester.tap(find.text('Chiến dịch Tết 2026'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('campaign_subform_panel')),
          matching: find.byTooltip('Chỉnh sửa'),
        ).first,
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('promotion_edit_lock_banner')), findsOneWidget);
      expect(
        find.textContaining('Hãy tạm dừng ưu đãi (hoặc đợt cha) để đổi mức giảm'),
        findsOneWidget,
      );
      final discountField = tester.widget<TextFormField>(
        find.byKey(const ValueKey('unified_product_discount_field')),
      );
      expect(discountField.enabled, isFalse);
    },
  );
}
