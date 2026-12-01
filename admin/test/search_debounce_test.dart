import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:techstore_admin/core/models/category.dart';
import 'package:techstore_admin/core/providers/auth_provider.dart';
import 'package:techstore_admin/core/providers/theme_provider.dart';
import 'package:techstore_admin/core/services/api_service.dart';
import 'package:techstore_admin/core/utils/search_debounce.dart';
import 'package:techstore_admin/core/widgets/app_filter_search_field.dart';
import 'package:techstore_admin/features/categories/categories_screen.dart';

class _PermissiveAuthProvider extends AuthProvider {
  @override
  bool get isLoggedIn => true;

  @override
  String? get token => 'test-token';

  @override
  bool can(String permission) => true;
}

class _FakeCategorySearchApiService extends ApiService {
  final List<String?> receivedSearches = [];

  @override
  Future<List<Category>> getAdminCategories({
    String? token,
    String? search,
  }) async {
    receivedSearches.add(search);
    final all = [
      Category(
        id: '1',
        name: 'Laptop Gaming',
        code: 'CAT-1',
        productCount: 5,
        description: '',
        iconName: 'laptop',
      ),
      Category(
        id: '2',
        name: 'Chuột không dây',
        code: 'CAT-2',
        productCount: 12,
        description: '',
        iconName: 'mouse',
      ),
    ];
    final q = (search ?? '').trim().toLowerCase();
    if (q.isEmpty) return all;
    return all.where((c) => c.name.toLowerCase().contains(q)).toList();
  }
}

void main() {
  test('SearchDebounce debounces changes, skips duplicate queries, and submits immediately', () async {
    final debounce = SearchDebounce(duration: const Duration(milliseconds: 200));
    final queries = <String>[];
    var current = '';

    debounce.onChanged('l', currentQuery: current, onSearch: (q) {
      current = q;
      queries.add(q);
    });
    debounce.onChanged('lap ', currentQuery: current, onSearch: (q) {
      current = q;
      queries.add(q);
    });

    await Future<void>.delayed(const Duration(milliseconds: 250));
    expect(queries, ['lap']);

    // Duplicate query is ignored
    debounce.submit('  lap ', currentQuery: current, onSearch: (q) {
      queries.add(q);
    });
    expect(queries, ['lap']);

    // New submit triggers immediately without waiting
    debounce.submit('chuột', currentQuery: current, onSearch: (q) {
      current = q;
      queries.add(q);
    });
    expect(queries, ['lap', 'chuột']);

    debounce.dispose();
  });

  testWidgets('CategoriesScreen uses AppFilterSearchField (no autocomplete) and debounced API search', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final fakeApi = _FakeCategorySearchApiService();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider<AuthProvider>(create: (_) => _PermissiveAuthProvider()),
          ChangeNotifierProvider<ApiService>.value(value: fakeApi),
        ],
        child: const MaterialApp(
          home: Scaffold(body: CategoriesScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppFilterSearchField), findsOneWidget);
    expect(find.text('Laptop Gaming'), findsOneWidget);
    expect(find.text('Chuột không dây'), findsOneWidget);
    expect(fakeApi.receivedSearches, ['']);

    await tester.enterText(find.byType(TextField), 'Chuột');
    // No autocomplete suggestion popup appears
    expect(find.byType(ListView), findsNothing);

    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();

    expect(fakeApi.receivedSearches, ['', 'Chuột']);
    expect(find.text('Chuột không dây'), findsOneWidget);
    expect(find.text('Laptop Gaming'), findsNothing);

    // Clear button resets query immediately
    await tester.tap(find.byTooltip('Xóa từ khóa'));
    await tester.pumpAndSettle();

    expect(fakeApi.receivedSearches, ['', 'Chuột', '']);
    expect(find.text('Laptop Gaming'), findsOneWidget);
  });
}
