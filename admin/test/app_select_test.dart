import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:techstore_admin/core/providers/theme_provider.dart';
import 'package:techstore_admin/core/widgets/app_select.dart';

Widget _wrapWithTheme(Widget child) {
  return ChangeNotifierProvider<ThemeProvider>(
    create: (_) => ThemeProvider(),
    child: MaterialApp(
      home: Scaffold(
        body: Center(child: child),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'AppSelect opens popover menu with groupLabel and checkmark, updates value on tap',
    (tester) async {
      String selected = 'ALL';

      await tester.pumpWidget(
        _wrapWithTheme(
          StatefulBuilder(
            builder: (context, setState) {
              return SizedBox(
                width: 200,
                child: AppSelect<String>(
                  key: const ValueKey('test_app_select'),
                  value: selected,
                  groupLabel: 'Trạng thái',
                  options: const [
                    AppSelectOption(value: 'ALL', label: 'Tất cả trạng thái'),
                    AppSelectOption(value: 'ACTIVE', label: 'Đang diễn ra'),
                    AppSelectOption(value: 'INACTIVE', label: 'Tạm dừng'),
                  ],
                  onChanged: (val) => setState(() => selected = val),
                ),
              );
            },
          ),
        ),
      );

      // Chưa mở menu
      expect(find.byKey(const ValueKey('app_select_menu')), findsNothing);
      expect(find.text('Tất cả trạng thái'), findsOneWidget);

      // Mở menu
      await tester.tap(find.byKey(const ValueKey('test_app_select')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('app_select_menu')), findsOneWidget);
      expect(find.text('Trạng thái'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      // Chọn "Đang diễn ra"
      await tester.tap(find.text('Đang diễn ra'));
      await tester.pumpAndSettle();

      expect(selected, 'ACTIVE');
      expect(find.byKey(const ValueKey('app_select_menu')), findsNothing);
      expect(find.text('Đang diễn ra'), findsOneWidget);
    },
  );

  testWidgets(
    'AppSelect closes popover when tapping outside without changing value',
    (tester) async {
      String selected = 'ALL';
      int changeCount = 0;

      await tester.pumpWidget(
        _wrapWithTheme(
          SizedBox(
            width: 200,
            child: AppSelect<String>(
              key: const ValueKey('test_app_select_outside'),
              value: selected,
              groupLabel: 'Trạng thái',
              options: const [
                AppSelectOption(value: 'ALL', label: 'Tất cả trạng thái'),
                AppSelectOption(value: 'ACTIVE', label: 'Đang diễn ra'),
              ],
              onChanged: (val) {
                changeCount++;
                selected = val;
              },
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('test_app_select_outside')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('app_select_menu')), findsOneWidget);

      // Tap góc trên bên trái (ngoài menu)
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('app_select_menu')), findsNothing);
      expect(selected, 'ALL');
      expect(changeCount, 0);
    },
  );
}

