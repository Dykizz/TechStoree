import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:techstore_admin/core/models/invoice.dart';
import 'package:techstore_admin/core/providers/auth_provider.dart';
import 'package:techstore_admin/core/providers/theme_provider.dart';
import 'package:techstore_admin/core/services/api_service.dart';
import 'package:techstore_admin/features/invoices/invoices_screen.dart';

class _FakeAuthProvider extends AuthProvider {
  @override
  bool get isLoggedIn => true;

  @override
  String? get token => 'test-token';

  @override
  bool can(String permission) => true;
}

class _FakeInvoiceApiService extends ApiService {
  String? lastPaymentMethod;
  double? lastMinAmount;
  double? lastMaxAmount;
  int getAllInvoicesCalls = 0;

  @override
  Future<({
    List<Invoice> items,
    int page,
    int pageSize,
    int totalItems,
    int totalPages,
    bool hasPreviousPage,
    bool hasNextPage,
  })> getAllInvoices({
    int page = 1,
    int pageSize = 10,
    String? status,
    String? paymentMethod,
    String? search,
    String? advancedQuery,
    DateTime? fromDate,
    DateTime? toDate,
    double? minAmount,
    double? maxAmount,
    String? sortBy,
    bool isAscending = false,
    String? token,
  }) async {
    getAllInvoicesCalls++;
    lastPaymentMethod = paymentMethod;
    lastMinAmount = minAmount;
    lastMaxAmount = maxAmount;
    return (
      items: const <Invoice>[],
      page: page,
      pageSize: pageSize,
      totalItems: 0,
      totalPages: 1,
      hasPreviousPage: false,
      hasNextPage: false,
    );
  }

  @override
  Future<InvoiceStatistics?> getInvoiceStatistics({String? token}) async {
    return null;
  }
}

void main() {
  testWidgets(
    'InvoicesScreen collapsible advanced filter expands, tracks active badge, preserves state on collapse, and resets cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = _FakeInvoiceApiService();
      final auth = _FakeAuthProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<ApiService>.value(value: api),
          ],
          child: const MaterialApp(
            home: Scaffold(body: InvoicesScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ban đầu khung bộ lọc nâng cao đóng, chưa có badge
      expect(find.byKey(const ValueKey('invoice_advanced_filter_panel')), findsNothing);
      expect(find.byKey(const ValueKey('invoice_filter_active_badge')), findsNothing);

      // Mở khung bộ lọc bằng nút Outline CollapsibleTrigger
      await tester.tap(find.byKey(const ValueKey('invoice_advanced_filter_trigger')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('invoice_advanced_filter_panel')), findsOneWidget);

      // Chọn khoảng giá nhanh "1tr – 5tr" bằng ToggleGroup Single Selection
      await tester.tap(find.byKey(const ValueKey('invoice_price_preset_1M_5M')));
      await tester.pumpAndSettle();
      expect(api.lastMinAmount, 1000000);
      expect(api.lastMaxAmount, 5000000);

      // Chọn phương thức thanh toán "Chuyển khoản NH" bằng ToggleGroup Single Selection
      await tester.tap(find.byKey(const ValueKey('invoice_payment_BANK_TRANSFER')));
      await tester.pumpAndSettle();
      expect(api.lastPaymentMethod, 'BANK_TRANSFER');

      // Badge đếm số nhóm điều kiện phải hiển thị "2"
      final badgeFinder = find.byKey(const ValueKey('invoice_filter_active_badge'));
      expect(badgeFinder, findsOneWidget);
      expect(find.descendant(of: badgeFinder, matching: find.text('2')), findsOneWidget);

      // Đóng khung bộ lọc -> vẫn giữ nguyên điều kiện lọc (badge vẫn = 2)
      await tester.tap(find.byKey(const ValueKey('invoice_advanced_filter_trigger')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('invoice_advanced_filter_panel')), findsNothing);
      expect(find.descendant(of: badgeFinder, matching: find.text('2')), findsOneWidget);

      // Mở lại khung bộ lọc -> bấm "Đặt lại bộ lọc"
      await tester.tap(find.byKey(const ValueKey('invoice_advanced_filter_trigger')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('invoice_filter_reset_btn')));
      await tester.pumpAndSettle();

      expect(api.lastMinAmount, isNull);
      expect(api.lastMaxAmount, isNull);
      expect(api.lastPaymentMethod, 'ALL');
      expect(find.byKey(const ValueKey('invoice_filter_active_badge')), findsNothing);
    },
  );
}

