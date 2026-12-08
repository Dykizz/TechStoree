import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../models/statistics_export_report.dart';
import '../models/statistics_models.dart';

class StatisticsService {
  static StatisticsExportReport buildFinancialExportReport({
    required FinancialStatisticsData data,
    String? exportedBy,
    DateTime? exportedAt,
  }) {
    final year = data.year;
    final highlightIndices = <int>{};
    final exportRows = <List<StatisticsExportCell>>[];
    for (var i = 0; i < data.rows.length; i++) {
      final r = data.rows[i];
      if (r.isProfit) highlightIndices.add(i);
      exportRows.add([
        StatisticsExportCell.text(r.metricName),
        StatisticsExportCell.currency(r.q1),
        StatisticsExportCell.currency(r.q2),
        StatisticsExportCell.currency(r.q3),
        StatisticsExportCell.currency(r.q4),
        StatisticsExportCell.currency(r.total),
      ]);
    }

    return StatisticsExportReport(
      fileBaseName: 'BaoCao_TaiChinh_$year',
      reportTitle: 'Báo cáo hoạt động kinh doanh năm $year',
      reportSubtitle:
          'Phân tích doanh thu, giá vốn hàng bán, lợi nhuận gộp và chi phí nhập kho theo 4 quý',
      year: year,
      kpi: data.kpi,
      exportedAt: exportedAt ?? DateTime.now(),
      exportedBy: exportedBy ?? '',
      headers: [
        'Chỉ tiêu ($year)',
        'Quý 1',
        'Quý 2',
        'Quý 3',
        'Quý 4',
        'Tổng cộng',
      ],
      rows: exportRows,
      rightAlignedColumns: const {1, 2, 3, 4, 5},
      highlightRowIndices: highlightIndices,
      columnWidthWeights: const [2.6, 1.3, 1.3, 1.3, 1.3, 1.5],
    );
  }

  static StatisticsExportReport buildStaffSalesExportReport({
    required StaffSalesStatisticsData data,
    required FinancialSummaryKpi kpi,
    String? exportedBy,
    DateTime? exportedAt,
  }) {
    final year = data.year;
    final rows = data.rows;
    double sumQ1 = 0, sumQ2 = 0, sumQ3 = 0, sumQ4 = 0, sumTotal = 0;
    final exportRows = rows.map((r) {
      sumQ1 += r.q1;
      sumQ2 += r.q2;
      sumQ3 += r.q3;
      sumQ4 += r.q4;
      sumTotal += r.total;
      return [
        StatisticsExportCell.text(r.staffCode),
        StatisticsExportCell.text(r.staffName),
        StatisticsExportCell.text(r.roleTitle),
        StatisticsExportCell.currency(r.q1),
        StatisticsExportCell.currency(r.q2),
        StatisticsExportCell.currency(r.q3),
        StatisticsExportCell.currency(r.q4),
        StatisticsExportCell.currency(r.total),
      ];
    }).toList();

    final summaryRow = rows.isEmpty
        ? null
        : [
            StatisticsExportCell.text(''),
            StatisticsExportCell.text('Tổng cộng (${rows.length} nhân viên)'),
            StatisticsExportCell.text(''),
            StatisticsExportCell.currency(sumQ1),
            StatisticsExportCell.currency(sumQ2),
            StatisticsExportCell.currency(sumQ3),
            StatisticsExportCell.currency(sumQ4),
            StatisticsExportCell.currency(sumTotal),
          ];

    return StatisticsExportReport(
      fileBaseName: 'BaoCao_DoanhSo_NhanVien_$year',
      reportTitle: 'Báo cáo doanh số nhân viên năm $year',
      reportSubtitle: 'Tổng hợp doanh số bán hàng của đội ngũ nhân viên theo 4 quý',
      year: year,
      kpi: kpi,
      exportedAt: exportedAt ?? DateTime.now(),
      exportedBy: exportedBy ?? '',
      headers: const [
        'Mã NV',
        'Họ và tên nhân viên',
        'Chức vụ',
        'Quý 1',
        'Quý 2',
        'Quý 3',
        'Quý 4',
        'Tổng cộng',
      ],
      rows: exportRows,
      summaryRow: summaryRow,
      rightAlignedColumns: const {3, 4, 5, 6, 7},
      columnWidthWeights: const [0.9, 2.0, 1.3, 1.2, 1.2, 1.2, 1.2, 1.4],
    );
  }

  static StatisticsExportReport buildProductExportReport({
    required ProductStatisticsData data,
    required FinancialSummaryKpi kpi,
    String? exportedBy,
    DateTime? exportedAt,
  }) {
    final year = data.year;
    final rows = data.quarterlySales;
    double sumQ1 = 0, sumQ2 = 0, sumQ3 = 0, sumQ4 = 0, sumTotal = 0;
    final exportRows = rows.map((r) {
      sumQ1 += r.q1;
      sumQ2 += r.q2;
      sumQ3 += r.q3;
      sumQ4 += r.q4;
      sumTotal += r.total;
      return [
        StatisticsExportCell.text(r.productCode),
        StatisticsExportCell.text(r.productName),
        StatisticsExportCell.text(r.categoryName),
        StatisticsExportCell.currency(r.q1),
        StatisticsExportCell.currency(r.q2),
        StatisticsExportCell.currency(r.q3),
        StatisticsExportCell.currency(r.q4),
        StatisticsExportCell.currency(r.total),
      ];
    }).toList();

    final summaryRow = rows.isEmpty
        ? null
        : [
            StatisticsExportCell.text(''),
            StatisticsExportCell.text('Tổng cộng (${rows.length} sản phẩm)'),
            StatisticsExportCell.text(''),
            StatisticsExportCell.currency(sumQ1),
            StatisticsExportCell.currency(sumQ2),
            StatisticsExportCell.currency(sumQ3),
            StatisticsExportCell.currency(sumQ4),
            StatisticsExportCell.currency(sumTotal),
          ];

    return StatisticsExportReport(
      fileBaseName: 'BaoCao_DoanhSo_SanPham_$year',
      reportTitle: 'Báo cáo doanh số sản phẩm năm $year',
      reportSubtitle: 'Chi tiết doanh thu từng dòng sản phẩm theo 4 quý',
      year: year,
      kpi: kpi,
      exportedAt: exportedAt ?? DateTime.now(),
      exportedBy: exportedBy ?? '',
      headers: const [
        'Mã SP',
        'Tên sản phẩm',
        'Ngành hàng',
        'Quý 1',
        'Quý 2',
        'Quý 3',
        'Quý 4',
        'Tổng cộng',
      ],
      rows: exportRows,
      summaryRow: summaryRow,
      rightAlignedColumns: const {3, 4, 5, 6, 7},
      columnWidthWeights: const [0.9, 2.4, 1.3, 1.15, 1.15, 1.15, 1.15, 1.35],
    );
  }

  static StatisticsExportReport buildCategoryExportReport({
    required CategorySalesStatisticsData data,
    required FinancialSummaryKpi kpi,
    String? exportedBy,
    DateTime? exportedAt,
  }) {
    final year = data.year;
    final rows = data.rows;
    double sumQ1 = 0, sumQ2 = 0, sumQ3 = 0, sumQ4 = 0, sumTotal = 0;
    final exportRows = rows.map((r) {
      sumQ1 += r.q1;
      sumQ2 += r.q2;
      sumQ3 += r.q3;
      sumQ4 += r.q4;
      sumTotal += r.totalQuarterly;
      return [
        StatisticsExportCell.text(r.categoryCode),
        StatisticsExportCell.text(r.categoryName),
        StatisticsExportCell.currency(r.q1),
        StatisticsExportCell.currency(r.q2),
        StatisticsExportCell.currency(r.q3),
        StatisticsExportCell.currency(r.q4),
        StatisticsExportCell.currency(r.totalQuarterly),
        StatisticsExportCell.percentage(r.sharePercentage),
      ];
    }).toList();

    final summaryRow = rows.isEmpty
        ? null
        : [
            StatisticsExportCell.text(''),
            StatisticsExportCell.text('Tổng cộng (${rows.length} ngành hàng)'),
            StatisticsExportCell.currency(sumQ1),
            StatisticsExportCell.currency(sumQ2),
            StatisticsExportCell.currency(sumQ3),
            StatisticsExportCell.currency(sumQ4),
            StatisticsExportCell.currency(sumTotal),
            StatisticsExportCell.percentage(sumTotal > 0 ? 100.0 : 0.0),
          ];

    return StatisticsExportReport(
      fileBaseName: 'BaoCao_DoanhSo_LoaiSanPham_$year',
      reportTitle: 'Báo cáo doanh số ngành hàng năm $year',
      reportSubtitle: 'Phân bổ doanh thu và tỷ trọng đóng góp theo từng loại sản phẩm',
      year: year,
      kpi: kpi,
      exportedAt: exportedAt ?? DateTime.now(),
      exportedBy: exportedBy ?? '',
      headers: const [
        'Mã loại',
        'Tên loại sản phẩm',
        'Quý 1',
        'Quý 2',
        'Quý 3',
        'Quý 4',
        'Tổng cộng',
        'Tỷ trọng (%)',
      ],
      rows: exportRows,
      summaryRow: summaryRow,
      rightAlignedColumns: const {2, 3, 4, 5, 6, 7},
      columnWidthWeights: const [0.95, 2.1, 1.2, 1.2, 1.2, 1.2, 1.35, 0.9],
    );
  }

  static String _csvLine(List<Object?> cells) {
    return cells
        .map((cell) => '"${(cell ?? '').toString().replaceAll('"', '""')}"')
        .join(',');
  }

  /// Tạo nội dung CSV UTF-8 BOM đồng bộ hoàn toàn (tiêu đề, KPI, cột, số liệu làm tròn, dòng tổng cộng) với PDF.
  static String buildCsvContent(StatisticsExportReport report) {
    final buffer = StringBuffer();
    final exportedAtStr = DateFormat('dd/MM/yyyy HH:mm').format(report.exportedAt);
    final kpi = report.kpi;
    final peakQuarterDisplay = kpi.peakQuarterRevenue > 0
        ? '${kpi.peakQuarter} (${NumberDisplayFormatter.format(kpi.peakQuarterRevenue)})'
        : 'Chưa có dữ liệu';

    // UTF-8 BOM để Excel hiển thị đúng dấu tiếng Việt không bị lỗi font
    buffer.write('\uFEFF');

    // 1. Thông tin chung báo cáo (khớp 100% header PDF)
    buffer.writeln(_csvLine([report.reportTitle.toUpperCase()]));
    buffer.writeln(_csvLine([report.reportSubtitle]));
    buffer.writeln(_csvLine(['Kỳ thống kê', 'Năm ${report.year}', 'Đơn vị tiền tệ', 'VNĐ']));
    buffer.writeln(_csvLine(['Ngày xuất', exportedAtStr, 'Người xuất', report.normalizedExporter]));
    buffer.writeln();

    // 2. Dải chỉ số KPI tổng quan (khớp 100% dải KPI PDF)
    buffer.writeln(_csvLine(['TÓM TẮT CHỈ SỐ KPI NĂM ${report.year}']));
    buffer.writeln(_csvLine(['Chỉ số', 'Giá trị', 'Ghi chú']));
    buffer.writeln(_csvLine([
      'Tổng doanh thu (${report.year})',
      kpi.totalRevenue.round(),
      kpi.revenueGrowthRate != null
          ? 'So với năm ${report.year - 1}: ${kpi.revenueGrowthRate! >= 0 ? '+' : ''}${kpi.revenueGrowthRate!.toStringAsFixed(1)}%'
          : 'Đơn hàng hoàn thành',
    ]));
    buffer.writeln(_csvLine([
      'Giá vốn hàng bán (COGS)',
      kpi.totalExpense.round(),
      'Nhập kho PO: ${NumberDisplayFormatter.format(kpi.totalImportCost)}',
    ]));
    buffer.writeln(_csvLine([
      'Lợi nhuận gộp',
      kpi.netProfit.round(),
      'Biên lợi nhuận: ${kpi.profitMargin.toStringAsFixed(1)}%',
    ]));
    buffer.writeln(_csvLine([
      'Quý đỉnh doanh thu',
      peakQuarterDisplay,
      'Phân bổ 4 quý năm ${report.year}',
    ]));
    buffer.writeln();

    // 3. Bảng số liệu chi tiết + dòng Tổng cộng (khớp 100% bảng PDF)
    buffer.writeln(_csvLine(report.headers));
    for (final row in report.csvRows) {
      buffer.writeln(_csvLine(row));
    }
    final summaryRow = report.csvSummaryRow;
    if (summaryRow != null) {
      buffer.writeln(_csvLine(summaryRow));
    }

    return buffer.toString();
  }

  /// Trích xuất báo cáo thống kê ra file CSV / Excel chuẩn UTF-8 BOM.
  /// Trả về đường dẫn tệp đã lưu, hoặc `null` nếu người dùng bấm Hủy.
  static Future<String?> exportCsvReport(StatisticsExportReport report) async {
    final csvContent = buildCsvContent(report);
    final bytes = utf8.encode(csvContent);
    final fileName = report.csvFileName;

    try {
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Chọn nơi lưu tệp thống kê (CSV / Excel)',
        fileName: fileName,
        bytes: Uint8List.fromList(bytes),
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (savedUri == null) {
        return null;
      }
      final f = File.fromUri(savedUri);
      if (!await f.exists() || await f.length() == 0) {
        await f.writeAsBytes(bytes, flush: true);
      }
      return f.path;
    } catch (e) {
      debugPrint('[StatisticsService] FilePicker CSV thất bại, chuyển sang Downloads: $e');
    }

    // Lưu dự phòng vào Downloads khi FilePicker gặp lỗi hệ thống
    try {
      final userProfile = Platform.environment['USERPROFILE'] ?? 'C:\\Users\\Public';
      final downloadsDir = Directory('$userProfile\\Downloads');
      final targetDir = await downloadsDir.exists() ? downloadsDir.path : userProfile;
      final file = File('$targetDir\\$fileName');
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (e) {
      debugPrint('[StatisticsService] Lỗi lưu file CSV: $e');
      return null;
    }
  }
}
