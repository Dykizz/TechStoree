import 'package:flutter_test/flutter_test.dart';
import 'package:techstore_admin/core/models/order.dart';
import 'package:techstore_admin/core/models/product.dart';

void main() {
  test('ProductVariant parses costPrice and lastImportPrice without exposing in toJson', () {
    final variant = ProductVariant.fromJson({
      'variantId': 19,
      'productId': 14,
      'variantName': '256GB',
      'price': 64990000,
      'costPrice': 52000000,
      'lastImportPrice': 51500000,
      'stockQuantity': 15,
    });

    expect(variant.price, 64990000);
    expect(variant.costPrice, 52000000);
    expect(variant.lastImportPrice, 51500000);
    expect(variant.toJson().containsKey('costPrice'), isFalse);
  });

  test('Order computes effectiveTotalCost and grossProfit from totalCostPrice or item snapshots', () {
    final fromBaseDto = Order.fromJson({
      'orderId': 1,
      'orderCode': 'ORD-01',
      'userId': 2,
      'receiverName': 'Nguyen Van A',
      'receiverPhone': '0900000001',
      'shippingAddress': 'HCM',
      'orderStatus': 'DELIVERED',
      'paymentMethod': 'COD',
      'paymentStatus': 'PAID',
      'subtotalAmount': 25000000,
      'voucherDiscountAmount': 1000000,
      'totalAmount': 24000000,
      'totalCostPrice': 18500000,
    });

    expect(fromBaseDto.effectiveTotalCost, 18500000);
    expect(fromBaseDto.grossProfit, 5500000);

    final fromDetailDto = Order.fromJson({
      'orderId': 2,
      'orderCode': 'ORD-02',
      'userId': 2,
      'receiverName': 'Nguyen Van B',
      'receiverPhone': '0900000002',
      'shippingAddress': 'HN',
      'orderStatus': 'CONFIRMED',
      'paymentMethod': 'VNPAY',
      'paymentStatus': 'PAID',
      'subtotalAmount': 10000000,
      'totalAmount': 10000000,
      'items': [
        {
          'orderItemId': 10,
          'orderId': 2,
          'variantId': 4,
          'productName': 'Sony WH-1000XM5',
          'variantName': 'Den',
          'originalPrice': 6000000,
          'unitPrice': 5000000,
          'costPrice': 3600000,
          'quantity': 2,
          'totalPrice': 10000000,
        },
      ],
    });

    expect(fromDetailDto.items.first.costPrice, 3600000);
    expect(fromDetailDto.items.first.totalCost, 7200000);
    expect(fromDetailDto.items.first.grossProfit, 2800000);
    expect(fromDetailDto.effectiveTotalCost, 7200000);
    expect(fromDetailDto.grossProfit, 2800000);
  });
}
