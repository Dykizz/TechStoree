import 'package:flutter/material.dart';
import '../../../core/widgets/status_badge.dart';

/// Huy hiệu trạng thái của phiếu nhập hàng (Đã hoàn thành / Bản nháp).
class PurchaseOrderStatusBadge extends StatelessWidget {
  final String status;

  const PurchaseOrderStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final normalized = status.toUpperCase();
    if (normalized == 'COMPLETE' || normalized == 'COMPLETED') {
      return const StatusBadge(label: 'Đã hoàn thành', isSuccess: true);
    }
    return const StatusBadge(label: 'Bản nháp', isWarning: true);
  }
}

