import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import '../models/statistics_export_report.dart';
import '../models/statistics_models.dart';

/// Dịch vụ xuất báo cáo thống kê định dạng Excel thực thụ (.xlsx) bằng Syncfusion XlsIO.
/// Hỗ trợ xuất 1 sheet (tab hiện hành) hoặc 1 workbook tổng hợp nhiều sheet (cả 4 tab).
class StatisticsExcelExporter {
  static const String _currencyFormat = '#,##0 "₫"';
  static const String _percentFormat = '0.0%';

  static String _sanitizeSheetName(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\[\]\*\?\/\\:]'), ' ').trim();
    if (cleaned.isEmpty) return 'BaoCao';
    return cleaned.length > 31 ? cleaned.substring(0, 31) : cleaned;
  }

  /// Tạo mảng byte .xlsx cho 1 tab duy nhất.
  static Future<Uint8List> buildReportBytes(
    StatisticsExportReport report, {
    String sheetName = 'BaoCao',
  }) async {
    final workbook = xlsio.Workbook();
    try {
      final sheet = workbook.worksheets[0];
      sheet.name = _sanitizeSheetName(sheetName);
      _populateSheet(sheet: sheet, report: report, includeKpiSummary: true);
      return Uint8List.fromList(workbook.saveAsStream());
    } finally {
      workbook.dispose();
    }
  }

  /// Tạo mảng byte .xlsx tổng hợp nhiều sheet (mỗi tab = 1 sheet độc lập).
  static Future<Uint8List> buildMultiSheetReportBytes({
    required List<({String sheetName, StatisticsExportReport report})> sections,
  }) async {
    final workbook = xlsio.Workbook();
    try {
      for (var i = 0; i < sections.length; i++) {
        final section = sections[i];
        final safeName = _sanitizeSheetName(section.sheetName);
        final sheet = i == 0
            ? (workbook.worksheets[0]..name = safeName)
            : workbook.worksheets.addWithName(safeName);
        _populateSheet(
          sheet: sheet,
          report: section.report,
          // Chỉ hiện khối KPI tổng quan ở sheet đầu tiên (Tài chính) để tránh lặp thừa
          includeKpiSummary: i == 0,
        );
      }
      return Uint8List.fromList(workbook.saveAsStream());
    } finally {
      workbook.dispose();
    }
  }

  /// Xuất file .xlsx cho tab hiện tại. Trả về đường dẫn tệp hoặc `null` nếu người dùng hủy.
  static Future<String?> exportXlsxReport(
    StatisticsExportReport report, {
    String sheetName = 'BaoCao',
  }) async {
    final bytes = await buildReportBytes(report, sheetName: sheetName);
    return _saveXlsxFile(fileName: report.xlsxFileName, bytes: bytes);
  }

  /// Xuất file .xlsx tổng hợp cả 4 tab (4 sheet) trong 1 workbook.
  static Future<String?> exportFullAnnualReport({
    required int year,
    required List<({String sheetName, StatisticsExportReport report})> sections,
  }) async {
    final bytes = await buildMultiSheetReportBytes(sections: sections);
    return _saveXlsxFile(
      fileName: 'BaoCao_ThongKe_TongHop_$year.xlsx',
      bytes: bytes,
    );
  }

  static Future<String?> _saveXlsxFile({
    required String fileName,
    required Uint8List bytes,
  }) async {
    try {
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Chọn nơi lưu báo cáo thống kê (Excel .xlsx)',
        fileName: fileName,
        bytes: bytes,
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );
      if (savedUri == null) {
        return null;
      }
      final file = File.fromUri(savedUri);
      if (!await file.exists() || await file.length() == 0) {
        await file.writeAsBytes(bytes, flush: true);
      }
      return file.path;
    } catch (e) {
      debugPrint('[StatisticsExcelExporter] FilePicker thất bại, chuyển sang Downloads: $e');
    }

    try {
      final userProfile = Platform.environment['USERPROFILE'] ?? r'C:\Users\Public';
      final downloadsDir = Directory('$userProfile\\Downloads');
      final targetDir = await downloadsDir.exists() ? downloadsDir.path : userProfile;
      final file = File('$targetDir\\$fileName');
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (e) {
      debugPrint('[StatisticsExcelExporter] Lỗi lưu file XLSX: $e');
      return null;
    }
  }

  static void _populateSheet({
    required xlsio.Worksheet sheet,
    required StatisticsExportReport report,
    required bool includeKpiSummary,
  }) {
    final colCount = report.headers.isNotEmpty ? report.headers.length : 4;
    final exportedAtStr = DateFormat('dd/MM/yyyy HH:mm').format(report.exportedAt);

    // 1. Tiêu đề & Thông tin báo cáo
    final titleRange = sheet.getRangeByIndex(1, 1, 1, colCount);
    titleRange.merge();
    titleRange.setText(report.reportTitle.toUpperCase());
    titleRange.cellStyle.bold = true;
    titleRange.cellStyle.fontSize = 14;
    titleRange.cellStyle.fontColor = '#1E3A8A';
    titleRange.cellStyle.vAlign = xlsio.VAlignType.center;
    sheet.getRangeByIndex(1, 1).rowHeight = 26;

    final subtitleRange = sheet.getRangeByIndex(2, 1, 2, colCount);
    subtitleRange.merge();
    subtitleRange.setText(report.reportSubtitle);
    subtitleRange.cellStyle.italic = true;
    subtitleRange.cellStyle.fontSize = 10;
    subtitleRange.cellStyle.fontColor = '#475569';

    final metaRange = sheet.getRangeByIndex(3, 1, 3, colCount);
    metaRange.merge();
    metaRange.setText(
      'Kỳ thống kê: Năm ${report.year}   |   Ngày xuất: $exportedAtStr   |   Người xuất: ${report.normalizedExporter}   |   Đơn vị: VNĐ',
    );
    metaRange.cellStyle.fontSize = 9.5;
    metaRange.cellStyle.fontColor = '#334155';

    int currentRow = 5;

    // 2. Dải chỉ số KPI tổng quan (tùy chọn)
    if (includeKpiSummary) {
      final kpi = report.kpi;
      final peakQuarterDisplay = kpi.peakQuarterRevenue > 0
          ? '${kpi.peakQuarter} (${NumberDisplayFormatter.format(kpi.peakQuarterRevenue)})'
          : 'Chưa có dữ liệu';

      final kpiTitle = sheet.getRangeByIndex(currentRow, 1, currentRow, 3);
      kpiTitle.merge();
      kpiTitle.setText('TÓM TẮT CHỈ SỐ KPI NĂM ${report.year}');
      kpiTitle.cellStyle.bold = true;
      kpiTitle.cellStyle.fontSize = 10.5;
      kpiTitle.cellStyle.fontColor = '#1D4ED8';
      currentRow++;

      final kpiHeaders = ['Chỉ số', 'Giá trị', 'Ghi chú'];
      for (var c = 0; c < kpiHeaders.length; c++) {
        final cell = sheet.getRangeByIndex(currentRow, c + 1);
        cell.setText(kpiHeaders[c]);
        cell.cellStyle.bold = true;
        cell.cellStyle.backColor = '#EFF6FF';
        cell.cellStyle.fontColor = '#1E3A8A';
        cell.cellStyle.borders.all.lineStyle = xlsio.LineStyle.thin;
        cell.cellStyle.borders.all.color = '#CBD5E1';
      }
      currentRow++;

      final kpiRows = <(String, Object, String, bool)>[
        (
          'Doanh thu bán hàng (${report.year})',
          kpi.totalRevenue.roundToDouble(),
          kpi.revenueGrowthRate != null
              ? 'So với năm ${report.year - 1}: ${kpi.revenueGrowthRate! >= 0 ? '+' : ''}${kpi.revenueGrowthRate!.toStringAsFixed(1)}%'
              : 'Đơn hàng hoàn thành',
          true,
        ),
        (
          'Giá vốn hàng bán (COGS)',
          kpi.totalExpense.roundToDouble(),
          'Nhập kho PO: ${NumberDisplayFormatter.format(kpi.totalImportCost)}',
          true,
        ),
        (
          'Lợi nhuận gộp',
          kpi.netProfit.roundToDouble(),
          'Biên lợi nhuận: ${kpi.profitMargin.toStringAsFixed(1)}%',
          true,
        ),
        (
          'Quý đỉnh doanh thu',
          peakQuarterDisplay,
          'Phân bổ 4 quý năm ${report.year}',
          false,
        ),
      ];

      for (final item in kpiRows) {
        final labelCell = sheet.getRangeByIndex(currentRow, 1);
        labelCell.setText(item.$1);
        labelCell.cellStyle.borders.all.lineStyle = xlsio.LineStyle.thin;
        labelCell.cellStyle.borders.all.color = '#E2E8F0';

        final valCell = sheet.getRangeByIndex(currentRow, 2);
        if (item.$4 && item.$2 is double) {
          valCell.setNumber(item.$2 as double);
          valCell.numberFormat = _currencyFormat;
          valCell.cellStyle.hAlign = xlsio.HAlignType.right;
        } else {
          valCell.setText(item.$2.toString());
        }
        valCell.cellStyle.bold = true;
        valCell.cellStyle.borders.all.lineStyle = xlsio.LineStyle.thin;
        valCell.cellStyle.borders.all.color = '#E2E8F0';

        final noteCell = sheet.getRangeByIndex(currentRow, 3);
        noteCell.setText(item.$3);
        noteCell.cellStyle.fontColor = '#475569';
        noteCell.cellStyle.borders.all.lineStyle = xlsio.LineStyle.thin;
        noteCell.cellStyle.borders.all.color = '#E2E8F0';

        currentRow++;
      }
      currentRow++; // 1 dòng trống trước bảng chính
    }

    // 3. Header bảng dữ liệu chính
    for (var c = 0; c < report.headers.length; c++) {
      final cell = sheet.getRangeByIndex(currentRow, c + 1);
      cell.setText(report.headers[c]);
      cell.cellStyle.bold = true;
      cell.cellStyle.fontSize = 10;
      cell.cellStyle.fontColor = '#FFFFFF';
      cell.cellStyle.backColor = '#1E3A8A';
      cell.cellStyle.vAlign = xlsio.VAlignType.center;
      cell.cellStyle.hAlign = report.rightAlignedColumns.contains(c)
          ? xlsio.HAlignType.right
          : xlsio.HAlignType.left;
      cell.cellStyle.borders.all.lineStyle = xlsio.LineStyle.thin;
      cell.cellStyle.borders.all.color = '#1E3A8A';
    }
    sheet.getRangeByIndex(currentRow, 1).rowHeight = 22;
    currentRow++;

    // 4. Các dòng dữ liệu
    if (report.rows.isEmpty) {
      final emptyRange = sheet.getRangeByIndex(currentRow, 1, currentRow, colCount);
      emptyRange.merge();
      emptyRange.setText('Chưa có dữ liệu phát sinh trong kỳ thống kê này.');
      emptyRange.cellStyle.italic = true;
      emptyRange.cellStyle.fontColor = '#64748B';
      emptyRange.cellStyle.hAlign = xlsio.HAlignType.center;
      emptyRange.cellStyle.borders.all.lineStyle = xlsio.LineStyle.thin;
      emptyRange.cellStyle.borders.all.color = '#CBD5E1';
      currentRow++;
    } else {
      for (var r = 0; r < report.rows.length; r++) {
        final row = report.rows[r];
        final isHighlighted = report.highlightRowIndices.contains(r);
        final bgColor = isHighlighted
            ? '#ECFDF5'
            : (r.isOdd ? '#F8FAFC' : '#FFFFFF');

        for (var c = 0; c < report.headers.length; c++) {
          final range = sheet.getRangeByIndex(currentRow, c + 1);
          final cellData = c < row.length ? row[c] : StatisticsExportCell.text('');
          _writeCell(range: range, cell: cellData, isRightAligned: report.rightAlignedColumns.contains(c));
          range.cellStyle.backColor = bgColor;
          range.cellStyle.borders.all.lineStyle = xlsio.LineStyle.thin;
          range.cellStyle.borders.all.color = '#E2E8F0';
          range.cellStyle.vAlign = xlsio.VAlignType.center;
          final isLastCol = c == report.headers.length - 1;
          if (isHighlighted) {
            range.cellStyle.bold = true;
            range.cellStyle.fontColor = '#059669';
          } else if (isLastCol) {
            range.cellStyle.bold = true;
            range.cellStyle.fontColor = '#0F172A';
          }
        }
        currentRow++;
      }
    }

    // 5. Dòng Tổng cộng (nếu có)
    final summaryRow = report.summaryRow;
    if (summaryRow != null) {
      for (var c = 0; c < report.headers.length; c++) {
        final range = sheet.getRangeByIndex(currentRow, c + 1);
        final cellData = c < summaryRow.length ? summaryRow[c] : StatisticsExportCell.text('');
        _writeCell(range: range, cell: cellData, isRightAligned: report.rightAlignedColumns.contains(c));
        range.cellStyle.bold = true;
        range.cellStyle.backColor = '#EFF6FF';
        range.cellStyle.fontColor = '#1D4ED8';
        range.cellStyle.vAlign = xlsio.VAlignType.center;
        range.cellStyle.borders.all.lineStyle = xlsio.LineStyle.thin;
        range.cellStyle.borders.all.color = '#93C5FD';
      }
      sheet.getRangeByIndex(currentRow, 1).rowHeight = 21;
    }

    // 6. Auto-fit độ rộng cột + khoảng đệm tránh lỗi hiển thị ###
    for (var c = 1; c <= colCount; c++) {
      sheet.autoFitColumn(c);
      final currentWidth = sheet.getColumnWidthInPixels(c);
      final minPx = c == 1 ? 110 : 120;
      final paddedPx = (currentWidth + 24).clamp(minPx, 360);
      sheet.setColumnWidthInPixels(c, paddedPx);
    }
  }

  static void _writeCell({
    required xlsio.Range range,
    required StatisticsExportCell cell,
    required bool isRightAligned,
  }) {
    if (cell.isCurrency && cell.numericValue != null) {
      range.setNumber(cell.numericValue!);
      range.numberFormat = _currencyFormat;
      range.cellStyle.hAlign = xlsio.HAlignType.right;
    } else if (cell.isPercentage && cell.numericValue != null) {
      range.setNumber(cell.numericValue!);
      range.numberFormat = _percentFormat;
      range.cellStyle.hAlign = xlsio.HAlignType.right;
    } else {
      range.setText(cell.pdfText);
      range.cellStyle.hAlign = isRightAligned
          ? xlsio.HAlignType.right
          : xlsio.HAlignType.left;
    }
  }
}
