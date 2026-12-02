import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:techstore_admin/core/models/order.dart';
import 'package:techstore_admin/core/models/product.dart';
import 'package:techstore_admin/core/providers/theme_provider.dart';
import 'package:techstore_admin/features/statistics/models/statistics_models.dart';
import 'package:techstore_admin/features/statistics/services/statistics_service.dart';
import 'package:techstore_admin/features/statistics/widgets/top_products_quarterly_bar_chart.dart';
import 'package:techstore_admin/features/statistics/widgets/top_products_quarterly_view.dart';

void main() {
  List<ProductQuarterlySalesMatrixRow> sampleQuarterlyRows() {
    return const [
      ProductQuarterlySalesMatrixRow(
        productCode: 'SP01',
        sku: 'SKU-01',
        productName: 'Laptop ASUS Zenbook 14 OLED',
        categoryName: 'Laptop',
        q1: 0,
        q2: 0,
        q3: 0,
        q4: 120000000,
      ),
      ProductQuarterlySalesMatrixRow(
        productCode: 'SP02',
        sku: 'SKU-02',
        productName: 'Laptop Gaming Acer Nitro V 15',
        categoryName: 'Laptop',
        q1: 0,
        q2: 45000000,
        q3: 0,
        q4: 95000000,
      ),
      ProductQuarterlySalesMatrixRow(
        productCode: 'SP03',
        sku: 'SKU-03',
        productName: 'Tai nghe Sony WH-1000XM5',
        categoryName: 'Âm thanh',
        q1: 0,
        q2: 0,
        q3: 0,
        q4: 68000000,
      ),
      ProductQuarterlySalesMatrixRow(
        productCode: 'SP04',
        sku: 'SKU-04',
        productName: 'Bàn phím cơ FL-Esports GP75',
        categoryName: 'Phụ kiện',
        q1: 0,
        q2: 0,
        q3: 0,
        q4: 42000000,
      ),
      ProductQuarterlySalesMatrixRow(
        productCode: 'SP05',
        sku: 'SKU-05',
        productName: 'Chuột Logitech MX Master 3S',
        categoryName: 'Phụ kiện',
        q1: 0,
        q2: 0,
        q3: 0,
        q4: 25000000,
      ),
      ProductQuarterlySalesMatrixRow(
        productCode: 'SP06',
        sku: 'SKU-06',
        productName: 'Cáp sạc Anker USB-C 100W',
        categoryName: 'Phụ kiện',
        q1: 0,
        q2: 0,
        q3: 0,
        q4: 8000000,
      ),
      ProductQuarterlySalesMatrixRow(
        productCode: 'SP07',
        sku: 'SKU-07',
        productName: 'Sản phẩm chưa bán',
        categoryName: 'Phụ kiện',
        q1: 0,
        q2: 0,
        q3: 0,
        q4: 0,
      ),
    ];
  }

  group('StatisticsService.calculateTopProductsByQuarter', () {
    test('picks top 5 highest-revenue products for the quarter and preserves rank when sorting ascending', () {
      final rows = sampleQuarterlyRows();

      final desc = StatisticsService.calculateTopProductsByQuarter(
        quarterlyProducts: rows,
        quarter: 4,
        limit: 5,
        ascending: false,
      );
      expect(desc.length, 5);
      expect(desc.map((e) => e.productCode).toList(), ['SP01', 'SP02', 'SP03', 'SP04', 'SP05']);
      expect(desc.map((e) => e.rank).toList(), [1, 2, 3, 4, 5]);

      final asc = StatisticsService.calculateTopProductsByQuarter(
        quarterlyProducts: rows,
        quarter: 4,
        limit: 5,
        ascending: true,
      );
      // Vẫn giữ đúng Top 5 bán chạy nhất (loại SP06 & SP07), chỉ đảo thứ tự hiển thị tăng dần
      expect(asc.length, 5);
      expect(asc.map((e) => e.productCode).toList(), ['SP05', 'SP04', 'SP03', 'SP02', 'SP01']);
      expect(asc.map((e) => e.rank).toList(), [5, 4, 3, 2, 1]);
    });

    test('returns empty list when quarter has no positive sales', () {
      final rows = sampleQuarterlyRows();
      final q1 = StatisticsService.calculateTopProductsByQuarter(
        quarterlyProducts: rows,
        quarter: 1,
      );
      expect(q1, isEmpty);
    });

    test('buildExportReport supports tabIndex 4 with quarter and sort direction', () {
      final dataset = StatisticsDataset(
        orders: [
          Order(
            orderId: 1,
            orderCode: 'ORD-01',
            userId: 5,
            receiverName: 'Khách A',
            receiverPhone: '0900000001',
            shippingAddress: 'HCM',
            orderStatus: 'DELIVERED',
            paymentMethod: 'COD',
            paymentStatus: 'PAID',
            subtotalAmount: 50000000,
            totalAmount: 50000000,
            createdAt: DateTime(2026, 11, 10),
            items: [
              OrderItem(
                variantId: 1,
                productId: 1,
                productName: 'Laptop ASUS Zenbook 14 OLED',
                originalPrice: 50000000,
                unitPrice: 50000000,
                quantity: 1,
                totalPrice: 50000000,
              ),
            ],
          ),
          Order(
            orderId: 2,
            orderCode: 'ORD-02',
            userId: 5,
            receiverName: 'Khách B',
            receiverPhone: '0900000002',
            shippingAddress: 'HCM',
            orderStatus: 'DELIVERED',
            paymentMethod: 'COD',
            paymentStatus: 'PAID',
            subtotalAmount: 10000000,
            totalAmount: 10000000,
            createdAt: DateTime(2026, 11, 12),
            items: [
              OrderItem(
                variantId: 2,
                productId: 2,
                productName: 'Tai nghe Sony WH-1000XM5',
                originalPrice: 10000000,
                unitPrice: 10000000,
                quantity: 1,
                totalPrice: 10000000,
              ),
            ],
          ),
        ],
        purchaseOrders: const [],
        products: [
          Product(
            id: '1',
            name: 'Laptop ASUS Zenbook 14 OLED',
            sku: 'SP01',
            category: 'Laptop',
            categoryId: 1,
            price: 50000000,
            status: 'In Stock',
            imageUrl: '',
          ),
          Product(
            id: '2',
            name: 'Tai nghe Sony WH-1000XM5',
            sku: 'SP02',
            category: 'Âm thanh',
            categoryId: 2,
            price: 10000000,
            status: 'In Stock',
            imageUrl: '',
          ),
        ],
        staffList: const [],
        availableYears: const [2026],
      );

      final report = StatisticsService.buildExportReport(
        dataset: dataset,
        tabIndex: 4,
        year: 2026,
        productYears: const [2024, 2025, 2026],
        selectedQuarter: 4,
        topProductsAscending: true,
      );

      expect(report.fileBaseName, 'BaoCao_Top5_SanPham_Q4_2026');
      expect(report.headers, ['Hạng', 'Mã SP', 'Tên sản phẩm', 'Doanh số Quý 4']);
      expect(report.rows.length, 2);
      // Vì ascending = true nên hạng #2 (10tr) đứng trước hạng #1 (50tr)
      expect(report.rows[0][0].csvText, '#2');
      expect(report.rows[1][0].csvText, '#1');
      expect(report.summaryRow, isNotNull);
    });
  });

  group('TopProductsQuarterlyView widget', () {
    testWidgets('switches quarters, syncs sort between table and bar chart, and highlights hovered item', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      int quarter = 4;
      bool sortAsc = false;
      final rows = sampleQuarterlyRows();

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: StatefulBuilder(
                  builder: (context, setState) {
                    return TopProductsQuarterlyView(
                      selectedYear: 2026,
                      selectedQuarter: quarter,
                      sortAscending: sortAsc,
                      quarterlyProducts: rows,
                      onQuarterChanged: (q) => setState(() => quarter = q),
                      onSortAscendingChanged: (asc) => setState(() => sortAsc = asc),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Ban đầu Quý 4, giảm dần: SP01 đứng đầu trên biểu đồ
      var chart = tester.widget<TopProductsQuarterlyBarChart>(
        find.byType(TopProductsQuarterlyBarChart),
      );
      expect(chart.items.length, 5);
      expect(chart.items.first.productCode, 'SP01');
      expect(chart.sortAscending, isFalse);

      // Bấm tiêu đề cột Doanh số (Quý 4) để chuyển sang Tăng dần -> biểu đồ đổi theo
      await tester.tap(find.text('Doanh số (Quý 4)'));
      await tester.pumpAndSettle();

      chart = tester.widget<TopProductsQuarterlyBarChart>(
        find.byType(TopProductsQuarterlyBarChart),
      );
      expect(chart.sortAscending, isTrue);
      expect(chart.items.first.productCode, 'SP05');
      expect(chart.items.last.productCode, 'SP01');

      // Mô phỏng lia chuột vào cột index = 1 (SP04) trên biểu đồ -> state hoveredIndex cập nhật và dòng SP04 nổi bật
      chart.onHoverChanged(1);
      await tester.pumpAndSettle();
      chart = tester.widget<TopProductsQuarterlyBarChart>(
        find.byType(TopProductsQuarterlyBarChart),
      );
      expect(chart.hoveredIndex, 1);
      final sp04Container = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const ValueKey('top_product_row_SP04')),
          matching: find.byType(Container),
        ).first,
      );
      final sp05Container = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const ValueKey('top_product_row_SP05')),
          matching: find.byType(Container),
        ).first,
      );
      expect((sp04Container.decoration as BoxDecoration).color, isNot(Colors.transparent));
      expect((sp05Container.decoration as BoxDecoration).color, Colors.transparent);

      // Chuyển sang Quý 1 (không có doanh số) -> hiển thị empty state
      await tester.tap(find.byKey(const ValueKey('top_products_quarter_btn_1')));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có doanh số sản phẩm trong Quý 1/2026.'), findsOneWidget);

      // Chuyển sang Quý 2 (chỉ có 1 sản phẩm SP02) -> hiển thị đúng 1 sản phẩm
      await tester.tap(find.byKey(const ValueKey('top_products_quarter_btn_2')));
      await tester.pumpAndSettle();
      chart = tester.widget<TopProductsQuarterlyBarChart>(
        find.byType(TopProductsQuarterlyBarChart),
      );
      expect(chart.items.length, 1);
      expect(chart.items.first.productCode, 'SP02');
    });
  });
}
