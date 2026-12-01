import 'package:flutter_test/flutter_test.dart';
import 'package:techstore_admin/core/models/order.dart';
import 'package:techstore_admin/core/models/product.dart';
import 'package:techstore_admin/features/statistics/services/statistics_service.dart';

void main() {
  List<Product> sampleProducts() {
    return [
      Product(
        id: '7',
        name: 'Tai nghe không dây Apple AirPods Pro 2',
        sku: 'TS-PROD-7',
        category: 'Tai nghe & Âm thanh',
        categoryId: 2,
        price: 5121000,
        status: 'In Stock',
        imageUrl: '',
        variants: [
          ProductVariant(
            variantId: 11,
            productId: 7,
            variantNameAttr: 'USB-C MagSafe',
            price: 5121000,
          ),
        ],
      ),
      Product(
        id: '11', // Trùng số với variantId=11 của sản phẩm 7 để kiểm tra chống nhầm ID
        name: 'Cáp sạc nhanh Anker USB-C',
        sku: 'TS-PROD-11',
        category: 'Phụ kiện Cáp sạc & Pin dự phòng',
        categoryId: 6,
        price: 350000,
        status: 'In Stock',
        imageUrl: '',
        variants: [
          ProductVariant(
            variantId: 30,
            productId: 11,
            variantNameAttr: '100W',
            price: 350000,
          ),
        ],
      ),
    ];
  }

  test('OrderItem.fromJson parses productId, categoryId, and categoryName accurately', () {
    final item = OrderItem.fromJson({
      'orderItemId': 1,
      'orderId': 10,
      'variantId': 11,
      'productId': 7,
      'categoryId': 2,
      'categoryName': 'Tai nghe & Âm thanh',
      'productName': 'Tai nghe không dây Apple AirPods Pro 2',
      'variantName': 'USB-C MagSafe',
      'originalPrice': 5690000,
      'unitPrice': 5121000,
      'quantity': 1,
      'totalPrice': 5121000,
    });

    expect(item.variantId, 11);
    expect(item.productId, 7);
    expect(item.categoryId, 2);
    expect(item.categoryName, 'Tai nghe & Âm thanh');
  });

  test('Category & Product matrices prevent variantId/productId collision and never exceed 100% share with vouchers', () {
    final dataset = StatisticsDataset(
      orders: [
        Order(
          orderId: 100,
          orderCode: 'ORD-100',
          userId: 5,
          receiverName: 'Khách A',
          receiverPhone: '0900000001',
          shippingAddress: 'HCM',
          orderStatus: 'DELIVERED',
          paymentMethod: 'COD',
          paymentStatus: 'PAID',
          subtotalAmount: 5121000,
          voucherDiscountAmount: 200000,
          totalAmount: 4921000,
          createdAt: DateTime(2026, 11, 15),
          items: [
            OrderItem(
              variantId: 11,
              productId: 7,
              categoryId: 2,
              categoryName: 'Tai nghe & Âm thanh',
              productName: 'Tai nghe không dây Apple AirPods Pro 2',
              originalPrice: 5121000,
              unitPrice: 5121000,
              quantity: 1,
              totalPrice: 5121000,
            ),
          ],
        ),
      ],
      purchaseOrders: const [],
      products: sampleProducts(),
      staffList: const [],
      availableYears: const [2026, 2025, 2024],
    );

    final catRows = StatisticsService.calculateCategorySalesMatrix(
      dataset: dataset,
      year: 2026,
      years: const [2024, 2025, 2026],
    );

    final dm02 = catRows.firstWhere((r) => r.categoryId == 2);
    final dm06 = catRows.firstWhere((r) => r.categoryId == 6);

    expect(dm02.totalQuarterly, closeTo(4921000, 0.01));
    expect(dm02.sharePercentage, closeTo(100.0, 0.01));
    expect(dm06.totalQuarterly, 0.0);
    expect(dm06.sharePercentage, 0.0);

    final totalShare = catRows.fold<double>(0.0, (s, r) => s + r.sharePercentage);
    expect(totalShare, closeTo(100.0, 0.01));

    final prodQuarterly = StatisticsService.calculateProductQuarterlySalesMatrix(
      dataset: dataset,
      year: 2026,
    );
    final p7 = prodQuarterly.firstWhere((r) => r.sku == 'TS-PROD-7');
    final p11 = prodQuarterly.firstWhere((r) => r.sku == 'TS-PROD-11');
    expect(p7.total, closeTo(4921000, 0.01));
    expect(p11.total, 0.0);
  });

  test('Proportional net revenue allocation keeps Product total == Category total == Order totalAmount', () {
    final dataset = StatisticsDataset(
      orders: [
        Order(
          orderId: 101,
          orderCode: 'ORD-101',
          userId: 5,
          receiverName: 'Khách B',
          receiverPhone: '0900000002',
          shippingAddress: 'HN',
          orderStatus: 'CONFIRMED',
          paymentMethod: 'VNPAY',
          paymentStatus: 'PAID',
          subtotalAmount: 10000000,
          voucherDiscountAmount: 1000000,
          totalAmount: 9000000,
          createdAt: DateTime(2026, 10, 10),
          items: [
            OrderItem(
              variantId: 11,
              productId: 7,
              productName: 'Tai nghe không dây Apple AirPods Pro 2',
              originalPrice: 8000000,
              unitPrice: 8000000,
              quantity: 1,
              totalPrice: 8000000, // 80% subtotal -> 7,200,000 net
            ),
            OrderItem(
              variantId: 30,
              productId: 11,
              productName: 'Cáp sạc nhanh Anker USB-C',
              originalPrice: 2000000,
              unitPrice: 2000000,
              quantity: 1,
              totalPrice: 2000000, // 20% subtotal -> 1,800,000 net
            ),
          ],
        ),
      ],
      purchaseOrders: const [],
      products: sampleProducts(),
      staffList: const [],
      availableYears: const [2026, 2025, 2024],
    );

    final catRows = StatisticsService.calculateCategorySalesMatrix(
      dataset: dataset,
      year: 2026,
      years: const [2024, 2025, 2026],
    );
    final prodRows = StatisticsService.calculateProductSalesMatrix(
      dataset: dataset,
      years: const [2024, 2025, 2026],
    );

    final dm02 = catRows.firstWhere((r) => r.categoryId == 2);
    final dm06 = catRows.firstWhere((r) => r.categoryId == 6);
    expect(dm02.totalQuarterly, closeTo(7200000, 0.01));
    expect(dm06.totalQuarterly, closeTo(1800000, 0.01));
    expect(dm02.sharePercentage, closeTo(80.0, 0.01));
    expect(dm06.sharePercentage, closeTo(20.0, 0.01));

    final catSum = catRows.fold<double>(0.0, (s, r) => s + r.totalQuarterly);
    final prodSum = prodRows.fold<double>(0.0, (s, r) => s + r.y2026);
    expect(catSum, closeTo(9000000, 0.01));
    expect(prodSum, closeTo(9000000, 0.01));
  });

  test('Empty year produces 0 revenue and 0.0% share across all categories', () {
    final dataset = StatisticsDataset(
      orders: const [],
      purchaseOrders: const [],
      products: sampleProducts(),
      staffList: const [],
      availableYears: const [2026, 2025, 2024],
    );

    final catRows = StatisticsService.calculateCategorySalesMatrix(
      dataset: dataset,
      year: 2026,
      years: const [2024, 2025, 2026],
    );
    expect(catRows.every((r) => r.totalQuarterly == 0.0 && r.sharePercentage == 0.0), isTrue);
  });
}
