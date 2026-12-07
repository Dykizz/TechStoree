import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/statistics_export_report.dart';
import '../models/statistics_models.dart';

/// Dịch vụ tạo và xuất báo cáo thống kê định dạng PDF (hỗ trợ đầy đủ tiếng Việt Unicode).
class StatisticsPdfExporter {
  static pw.Font? _cachedRegularFont;
  static pw.Font? _cachedBoldFont;

  static final PdfColor _primaryColor = PdfColor.fromHex('#1D4ED8');
  static final PdfColor _headerBgColor = PdfColor.fromHex('#1E3A8A');
  static final PdfColor _zebraBgColor = PdfColor.fromHex('#F8FAFC');
  static final PdfColor _summaryBgColor = PdfColor.fromHex('#EFF6FF');
  static final PdfColor _profitBgColor = PdfColor.fromHex('#ECFDF5');
  static final PdfColor _borderColor = PdfColor.fromHex('#CBD5E1');
  static final PdfColor _textPrimary = PdfColor.fromHex('#0F172A');
  static final PdfColor _textSecondary = PdfColor.fromHex('#475569');
  static final PdfColor _successColor = PdfColor.fromHex('#059669');
  static final PdfColor _dangerColor = PdfColor.fromHex('#DC2626');

  static Future<({pw.Font regular, pw.Font bold})> _loadUnicodeFonts() async {
    if (_cachedRegularFont != null && _cachedBoldFont != null) {
      return (regular: _cachedRegularFont!, bold: _cachedBoldFont!);
    }

    final fontPairs = <(String, String)>[
      // Windows standard Unicode fonts (full Vietnamese diacritics + ₫)
      (r'C:\Windows\Fonts\segoeui.ttf', r'C:\Windows\Fonts\segoeuib.ttf'),
      (r'C:\Windows\Fonts\arial.ttf', r'C:\Windows\Fonts\arialbd.ttf'),
      (r'C:\Windows\Fonts\tahoma.ttf', r'C:\Windows\Fonts\tahomabd.ttf'),
      (r'C:\Windows\Fonts\calibri.ttf', r'C:\Windows\Fonts\calibrib.ttf'),
      // macOS / Linux fallbacks
      ('/System/Library/Fonts/Supplemental/Arial.ttf', '/System/Library/Fonts/Supplemental/Arial Bold.ttf'),
      ('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'),
    ];

    for (final (regularPath, boldPath) in fontPairs) {
      try {
        final regularFile = File(regularPath);
        if (!await regularFile.exists()) continue;

        final regularBytes = await regularFile.readAsBytes();
        final regularFont = pw.Font.ttf(ByteData.sublistView(regularBytes));

        pw.Font boldFont = regularFont;
        final boldFile = File(boldPath);
        if (await boldFile.exists()) {
          final boldBytes = await boldFile.readAsBytes();
          boldFont = pw.Font.ttf(ByteData.sublistView(boldBytes));
        }

        _cachedRegularFont = regularFont;
        _cachedBoldFont = boldFont;
        return (regular: regularFont, bold: boldFont);
      } catch (e) {
        debugPrint('[StatisticsPdfExporter] Không thể nạp font $regularPath: $e');
      }
    }

    // Dự phòng cuối cùng nếu không tìm thấy font hệ thống
    final fallbackRegular = pw.Font.helvetica();
    final fallbackBold = pw.Font.helveticaBold();
    return (regular: fallbackRegular, bold: fallbackBold);
  }

  /// Tạo mảng byte PDF cho báo cáo thống kê từ nguồn dữ liệu thống nhất [StatisticsExportReport].
  static Future<Uint8List> buildReportBytes(StatisticsExportReport report) async {
    final fonts = await _loadUnicodeFonts();
    final exportedAtFormatted =
        DateFormat('dd/MM/yyyy HH:mm').format(report.exportedAt);

    final columnWidths = report.columnWidthWeights.isNotEmpty
        ? <int, pw.TableColumnWidth>{
            for (var i = 0; i < report.columnWidthWeights.length; i++)
              i: pw.FlexColumnWidth(report.columnWidthWeights[i]),
          }
        : null;

    final pdfRows = report.pdfRows;
    final pdfSummaryRow = report.pdfSummaryRow;

    final doc = pw.Document(
      title: report.reportTitle,
      author: 'TechStore Admin',
      subject: report.reportSubtitle,
      theme: pw.ThemeData.withFont(
        base: fonts.regular,
        bold: fonts.bold,
      ),
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.fromLTRB(26, 24, 26, 26),
        footer: (context) => _buildPageFooter(context, exportedAtFormatted),
        build: (context) => [
          _buildReportHeader(
            reportTitle: report.reportTitle,
            reportSubtitle: report.reportSubtitle,
            year: report.year,
            exportedAt: exportedAtFormatted,
            exportedBy: report.normalizedExporter,
          ),
          pw.SizedBox(height: 12),
          _buildKpiStrip(report.kpi, report.year),
          pw.SizedBox(height: 14),
          if (pdfRows.isEmpty)
            _buildEmptyDataBox()
          else
            _buildDataTable(
              headers: report.headers,
              rows: pdfRows,
              summaryRow: pdfSummaryRow,
              rightAlignedColumns: report.rightAlignedColumns,
              highlightRowIndices: report.highlightRowIndices,
              columnWidths: columnWidths,
            ),
        ],
      ),
    );

    return doc.save();
  }

  /// Tạo mảng byte PDF tổng hợp tất cả các tab thống kê trong cùng 1 tài liệu.
  static Future<Uint8List> buildFullReportBytes({
    required int year,
    required FinancialSummaryKpi kpi,
    required DateTime exportedAt,
    required String exportedBy,
    required List<({String sectionTitle, StatisticsExportReport report})> sections,
  }) async {
    final fonts = await _loadUnicodeFonts();
    final exportedAtFormatted = DateFormat('dd/MM/yyyy HH:mm').format(exportedAt);
    final normalizedExporter =
        exportedBy.trim().isNotEmpty ? exportedBy.trim() : 'Quản trị viên';

    final doc = pw.Document(
      title: 'Báo cáo thống kê kinh doanh tổng hợp năm $year',
      author: 'TechStore Admin',
      subject: 'Tổng hợp hoạt động kinh doanh, doanh số nhân viên, sản phẩm và ngành hàng năm $year',
      theme: pw.ThemeData.withFont(
        base: fonts.regular,
        bold: fonts.bold,
      ),
    );

    final contentWidgets = <pw.Widget>[
      _buildReportHeader(
        reportTitle: 'Báo cáo thống kê tổng hợp năm $year',
        reportSubtitle:
            'Tổng hợp toàn diện 4 mảng: Hoạt động kinh doanh, Doanh số nhân viên, Doanh số sản phẩm và Doanh số loại sản phẩm',
        year: year,
        exportedAt: exportedAtFormatted,
        exportedBy: normalizedExporter,
      ),
      pw.SizedBox(height: 12),
      _buildKpiStrip(kpi, year),
      pw.SizedBox(height: 16),
    ];

    for (var i = 0; i < sections.length; i++) {
      final section = sections[i];
      final report = section.report;
      final columnWidths = report.columnWidthWeights.isNotEmpty
          ? <int, pw.TableColumnWidth>{
              for (var c = 0; c < report.columnWidthWeights.length; c++)
                c: pw.FlexColumnWidth(report.columnWidthWeights[c]),
            }
          : null;
      final pdfRows = report.pdfRows;
      final pdfSummaryRow = report.pdfSummaryRow;

      if (i > 0) {
        contentWidgets.add(pw.SizedBox(height: 18));
      }

      contentWidgets.add(
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: pw.BoxDecoration(
            color: _summaryBgColor,
            border: pw.Border(
              left: pw.BorderSide(color: _primaryColor, width: 3),
            ),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                section.sectionTitle.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: 10.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _headerBgColor,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                report.reportSubtitle,
                style: pw.TextStyle(fontSize: 8.2, color: _textSecondary),
              ),
            ],
          ),
        ),
      );
      contentWidgets.add(pw.SizedBox(height: 8));

      if (pdfRows.isEmpty) {
        contentWidgets.add(_buildEmptyDataBox());
      } else {
        contentWidgets.add(
          _buildDataTable(
            headers: report.headers,
            rows: pdfRows,
            summaryRow: pdfSummaryRow,
            rightAlignedColumns: report.rightAlignedColumns,
            highlightRowIndices: report.highlightRowIndices,
            columnWidths: columnWidths,
          ),
        );
      }
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.fromLTRB(26, 24, 26, 26),
        footer: (context) => _buildPageFooter(context, exportedAtFormatted),
        build: (context) => contentWidgets,
      ),
    );

    return doc.save();
  }

  /// Xuất báo cáo thống kê ra tệp PDF và mở hộp thoại chọn nơi lưu.
  /// Trả về đường dẫn tệp đã lưu, hoặc `null` nếu người dùng hủy.
  static Future<String?> exportPdfReport(StatisticsExportReport report) async {
    final normalizedName = report.pdfFileName;
    final bytes = await buildReportBytes(report);
    return _savePdfBytes(fileName: normalizedName, bytes: bytes);
  }

  /// Xuất báo cáo PDF tổng hợp cả 4 tab trong cùng 1 file.
  static Future<String?> exportFullPdfReport({
    required int year,
    required FinancialSummaryKpi kpi,
    required DateTime exportedAt,
    required String exportedBy,
    required List<({String sectionTitle, StatisticsExportReport report})> sections,
  }) async {
    final bytes = await buildFullReportBytes(
      year: year,
      kpi: kpi,
      exportedAt: exportedAt,
      exportedBy: exportedBy,
      sections: sections,
    );
    return _savePdfBytes(
      fileName: 'BaoCao_ThongKe_TongHop_$year.pdf',
      bytes: bytes,
    );
  }

  static Future<String?> _savePdfBytes({
    required String fileName,
    required Uint8List bytes,
  }) async {
    try {
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Chọn nơi lưu báo cáo thống kê (PDF)',
        fileName: fileName,
        bytes: bytes,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (savedUri == null) {
        // Người dùng bấm Hủy trong hộp thoại lưu file
        return null;
      }
      final file = File.fromUri(savedUri);
      if (!await file.exists() || await file.length() == 0) {
        await file.writeAsBytes(bytes, flush: true);
      }
      return file.path;
    } catch (e) {
      debugPrint('[StatisticsPdfExporter] FilePicker thất bại, chuyển sang Downloads: $e');
    }

    // Lưu dự phòng vào thư mục Downloads
    try {
      final userProfile = Platform.environment['USERPROFILE'] ?? r'C:\Users\Public';
      final downloadsDir = Directory('$userProfile\\Downloads');
      final targetDir = await downloadsDir.exists() ? downloadsDir.path : userProfile;
      final file = File('$targetDir\\$fileName');
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (e) {
      debugPrint('[StatisticsPdfExporter] Lỗi lưu file PDF: $e');
      return null;
    }
  }

  static pw.Widget _buildReportHeader({
    required String reportTitle,
    required String reportSubtitle,
    required int year,
    required String exportedAt,
    required String exportedBy,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: _primaryColor, width: 1.5),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'TECHSTORE ADMIN · BÁO CÁO THỐNG KÊ',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: _primaryColor,
                    letterSpacing: 0.8,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  reportTitle.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                    color: _textPrimary,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  reportSubtitle,
                  style: pw.TextStyle(
                    fontSize: 9.5,
                    color: _textSecondary,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 16),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: pw.BoxDecoration(
              color: _zebraBgColor,
              borderRadius: pw.BorderRadius.circular(4),
              border: pw.Border.all(color: _borderColor, width: 0.6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'Kỳ thống kê: Năm $year',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: _textPrimary,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Ngày xuất: $exportedAt',
                  style: pw.TextStyle(fontSize: 8, color: _textSecondary),
                ),
                pw.SizedBox(height: 1),
                pw.Text(
                  'Người xuất: $exportedBy',
                  style: pw.TextStyle(fontSize: 8, color: _textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildKpiStrip(FinancialSummaryKpi kpi, int year) {
    final marginText = 'Biên lợi nhuận: ${kpi.profitMargin.toStringAsFixed(1)}%';
    final peakText = kpi.peakQuarterRevenue > 0
        ? '${kpi.peakQuarter} (${NumberDisplayFormatter.format(kpi.peakQuarterRevenue)})'
        : 'Chưa có dữ liệu';

    return pw.Row(
      children: [
        pw.Expanded(
          child: _buildKpiBox(
            label: 'TỔNG DOANH THU ($year)',
            value: NumberDisplayFormatter.format(kpi.totalRevenue),
            subtext: kpi.revenueGrowthRate != null
                ? 'So với năm ${year - 1}: ${kpi.revenueGrowthRate! >= 0 ? '+' : ''}${kpi.revenueGrowthRate!.toStringAsFixed(1)}%'
                : 'Đơn hàng hoàn thành',
            valueColor: _primaryColor,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _buildKpiBox(
            label: 'GIÁ VỐN HÀNG BÁN (COGS)',
            value: NumberDisplayFormatter.format(kpi.totalExpense),
            subtext: 'Nhập kho PO: ${NumberDisplayFormatter.format(kpi.totalImportCost)}',
            valueColor: _textPrimary,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _buildKpiBox(
            label: 'LỢI NHUẬN GỘP',
            value: NumberDisplayFormatter.format(kpi.netProfit),
            subtext: marginText,
            valueColor: kpi.netProfit >= 0 ? _successColor : _dangerColor,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _buildKpiBox(
            label: 'QUÝ ĐỈNH DOANH THU',
            value: peakText,
            subtext: 'Phân bổ 4 quý năm $year',
            valueColor: _textPrimary,
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildKpiBox({
    required String label,
    required String value,
    required String subtext,
    required PdfColor valueColor,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(4),
        border: pw.Border.all(color: _borderColor, width: 0.7),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 7.5,
              fontWeight: pw.FontWeight.bold,
              color: _textSecondary,
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: valueColor,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            subtext,
            style: pw.TextStyle(fontSize: 7.5, color: _textSecondary),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildEmptyDataBox() {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(
        color: _zebraBgColor,
        borderRadius: pw.BorderRadius.circular(4),
        border: pw.Border.all(color: _borderColor, width: 0.7),
      ),
      child: pw.Text(
        'Chưa có dữ liệu phát sinh trong kỳ thống kê này.',
        style: pw.TextStyle(fontSize: 10, color: _textSecondary),
      ),
    );
  }

  static pw.Widget _buildDataTable({
    required List<String> headers,
    required List<List<String>> rows,
    List<String>? summaryRow,
    required Set<int> rightAlignedColumns,
    required Set<int> highlightRowIndices,
    Map<int, pw.TableColumnWidth>? columnWidths,
  }) {
    final tableRows = <pw.TableRow>[
      // Hàng tiêu đề lặp lại ở mỗi trang mới
      pw.TableRow(
        repeat: true,
        decoration: pw.BoxDecoration(color: _headerBgColor),
        children: List.generate(headers.length, (colIndex) {
          final isRight = rightAlignedColumns.contains(colIndex);
          return pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 7),
            child: pw.Text(
              headers[colIndex],
              textAlign: isRight ? pw.TextAlign.right : pw.TextAlign.left,
              style: pw.TextStyle(
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
            ),
          );
        }),
      ),
      // Các hàng dữ liệu
      ...List.generate(rows.length, (rowIndex) {
        final row = rows[rowIndex];
        final isHighlighted = highlightRowIndices.contains(rowIndex);
        final rowBg = isHighlighted
            ? _profitBgColor
            : (rowIndex.isOdd ? _zebraBgColor : PdfColors.white);

        return pw.TableRow(
          decoration: pw.BoxDecoration(color: rowBg),
          children: List.generate(headers.length, (colIndex) {
            final value = colIndex < row.length ? row[colIndex] : '';
            final isRight = rightAlignedColumns.contains(colIndex);
            final isTotalCol = colIndex == headers.length - 1;
            return pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 6),
              child: pw.Text(
                value,
                textAlign: isRight ? pw.TextAlign.right : pw.TextAlign.left,
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: (isHighlighted || isTotalCol)
                      ? pw.FontWeight.bold
                      : pw.FontWeight.normal,
                  color: isHighlighted ? _successColor : _textPrimary,
                ),
              ),
            );
          }),
        );
      }),
      // Hàng tổng cộng cuối bảng (nếu có)
      if (summaryRow != null)
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _summaryBgColor),
          children: List.generate(headers.length, (colIndex) {
            final value = colIndex < summaryRow.length ? summaryRow[colIndex] : '';
            final isRight = rightAlignedColumns.contains(colIndex);
            return pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 7),
              child: pw.Text(
                value,
                textAlign: isRight ? pw.TextAlign.right : pw.TextAlign.left,
                style: pw.TextStyle(
                  fontSize: 8.8,
                  fontWeight: pw.FontWeight.bold,
                  color: _primaryColor,
                ),
              ),
            );
          }),
        ),
    ];

    return pw.Table(
      border: pw.TableBorder.all(color: _borderColor, width: 0.5),
      columnWidths: columnWidths,
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: tableRows,
    );
  }

  static pw.Widget _buildPageFooter(pw.Context context, String exportedAt) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _borderColor, width: 0.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'TechStore Admin · Báo cáo xuất tự động lúc $exportedAt',
            style: pw.TextStyle(fontSize: 7.5, color: _textSecondary),
          ),
          pw.Text(
            'Trang ${context.pageNumber} / ${context.pagesCount}',
            style: pw.TextStyle(
              fontSize: 7.5,
              fontWeight: pw.FontWeight.bold,
              color: _textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
