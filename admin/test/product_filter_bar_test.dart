import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:techstore_admin/core/constants/app_colors.dart';
import 'package:techstore_admin/core/providers/theme_provider.dart';
import 'package:techstore_admin/core/widgets/app_dropdown.dart';
import 'package:techstore_admin/core/widgets/app_text_field.dart';
import 'package:techstore_admin/features/products/widgets/product_advanced_filter_panel.dart';
import 'package:techstore_admin/features/products/widgets/product_filter_bar.dart';

void main() {
  testWidgets('ProductFilterBar controls share exact 40px height and no autocomplete overlay', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final searchCtrl = TextEditingController();
    addTearDown(searchCtrl.dispose);
    String? latestChanged;

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeProvider(),
        child: MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 1120,
                child: ProductFilterBar(
                  searchController: searchCtrl,
                  categoriesList: const ['Tất cả', 'Laptop'],
                  categoryCounts: const {'Tất cả': 12, 'Laptop': 2},
                  selectedCategory: 'Laptop',
                  selectedStatus: 'Tất cả',
                  sortBy: 'default',
                  isAdvancedFilterOpen: false,
                  advancedFilterCount: 0,
                  hasActiveFilters: true,
                  isGridView: false,
                  isDark: false,
                  surfaceColor: AppColors.lightCard,
                  borderColor: AppColors.lightCardBorder,
                  bgSubtle: AppColors.lightBackground,
                  textPrimary: AppColors.lightTextPrimary,
                  textSecondary: AppColors.lightTextSecondary,
                  onSearchChanged: (val) => latestChanged = val,
                  onSearchSubmitted: (_) {},
                  onSearchCleared: () {},
                  onCategoryChanged: (_) {},
                  onStatusChanged: (_) {},
                  onSortChanged: (_) {},
                  onToggleAdvancedFilter: () {},
                  onClearAllFilters: () {},
                  onViewModeChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final searchFieldFinder = find.byType(TextField);
    final dropdownFinders = find.byType(AppDropdown<String>);
    final filterBtnRect = tester.getRect(find.widgetWithText(OutlinedButton, 'Bộ lọc'));
    final clearBtnRect = tester.getRect(find.byTooltip('Đặt lại toàn bộ bộ lọc'));

    expect(find.byType(RawAutocomplete<Object>), findsNothing);
    expect(filterBtnRect.height, 40.0);
    expect(clearBtnRect.height, 40.0);
    expect(dropdownFinders, findsNWidgets(3));
    for (int i = 0; i < 3; i++) {
      final r = tester.getRect(dropdownFinders.at(i));
      expect(r.height, 40.0, reason: 'AppDropdown[$i] height should equal 40.0');
      expect(r.top, filterBtnRect.top);
      expect(r.bottom, filterBtnRect.bottom);
    }

    await tester.enterText(searchFieldFinder, 'Tai nghe');
    await tester.pump();
    expect(latestChanged, 'Tai nghe');
  });

  test('CurrencyInputFormatter preserves cursor, skips composing, and caps digits', () {
    final formatter = CurrencyInputFormatter();

    // Preserves mid-string cursor instead of jumping to end
    final midEdit = formatter.formatEditUpdate(
      const TextEditingValue(text: '2,000,000', selection: TextSelection.collapsed(offset: 5)),
      const TextEditingValue(text: '2,0005,000', selection: TextSelection.collapsed(offset: 6)),
    );
    expect(midEdit.text, '20,005,000');
    expect(midEdit.selection.baseOffset, 6);

    // Skips mutation during active IME composition
    const composing = TextEditingValue(
      text: '50',
      selection: TextSelection.collapsed(offset: 2),
      composing: TextRange(start: 0, end: 2),
    );
    expect(formatter.formatEditUpdate(TextEditingValue.empty, composing), composing);

    // Caps to 12 digits max
    final capped = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: '1234567890123456',
        selection: TextSelection.collapsed(offset: 16),
      ),
    );
    expect(capped.text, '123,456,789,012');
  });

  testWidgets('ProductAdvancedFilterPanel blocks invalid min > max price range', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final minCtrl = TextEditingController(text: '10,000,000');
    final maxCtrl = TextEditingController(text: '2,000,000');
    addTearDown(() {
      minCtrl.dispose();
      maxCtrl.dispose();
    });
    var applyCalled = false;

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeProvider(),
        child: MaterialApp(
          home: Scaffold(
            body: ProductAdvancedFilterPanel(
              isDark: false,
              cardBg: AppColors.lightCard,
              borderColor: AppColors.lightCardBorder,
              textPrimary: AppColors.lightTextPrimary,
              textSecondary: AppColors.lightTextSecondary,
              activeFilterCount: 0,
              minPriceCtrl: minCtrl,
              maxPriceCtrl: maxCtrl,
              minPrice: null,
              maxPrice: null,
              selectedPromotionFilter: 'ALL',
              onClose: () {},
              onApplyPricePreset: (_, _) {},
              onPromotionChanged: (_) {},
              onReset: () {},
              onApply: () => applyCalled = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Giá từ không được lớn hơn giá đến'), findsOneWidget);
    await tester.tap(find.text('Áp dụng bộ lọc'));
    await tester.pump();
    expect(applyCalled, isFalse);

    maxCtrl.text = '15,000,000';
    await tester.pump();
    expect(find.text('Giá từ không được lớn hơn giá đến'), findsNothing);
    await tester.tap(find.text('Áp dụng bộ lọc'));
    await tester.pump();
    expect(applyCalled, isTrue);
  });
}
