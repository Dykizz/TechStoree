import 'statistics_models.dart';

/// Một ô dữ liệu chuẩn hóa dùng chung giữa báo cáo Excel (.xlsx / CSV) và PDF.
/// Đảm bảo cả hai định dạng luôn dùng cùng giá trị đã làm tròn và cùng thứ tự cột.
class StatisticsExportCell {
  final String pdfText;
  final String csvText;
  final double? numericValue;
  final bool isCurrency;
  final bool isPercentage;

  const StatisticsExportCell._({
    required this.pdfText,
    required this.csvText,
    this.numericValue,
    this.isCurrency = false,
    this.isPercentage = false,
  });

  factory StatisticsExportCell.text(String value) {
    return StatisticsExportCell._(pdfText: value, csvText: value);
  }

  /// Giá trị tiền tệ (VNĐ): PDF hiển thị `2.650.000.000 đ`, Excel lưu số thực
  /// kèm định dạng `#,##0" ₫"` để tính toán công thức trực tiếp mà không sai lệch làm tròn.
  factory StatisticsExportCell.currency(num value) {
    final rounded = value.round();
    return StatisticsExportCell._(
      pdfText: NumberDisplayFormatter.format(rounded),
      csvText: rounded.toString(),
      numericValue: rounded.toDouble(),
      isCurrency: true,
    );
  }

  factory StatisticsExportCell.percentage(double value) {
    final formatted = '${value.toStringAsFixed(1)}%';
    return StatisticsExportCell._(
      pdfText: formatted,
      csvText: formatted,
      numericValue: value / 100.0,
      isPercentage: true,
    );
  }
}

/// Nguồn dữ liệu báo cáo thống kê duy nhất (Single Source of Truth) cho cả xuất Excel (.xlsx / CSV) và PDF.
class StatisticsExportReport {
  final String fileBaseName;
  final String reportTitle;
  final String reportSubtitle;
  final int year;
  final FinancialSummaryKpi kpi;
  final DateTime exportedAt;
  final String exportedBy;
  final List<String> headers;
  final List<List<StatisticsExportCell>> rows;
  final List<StatisticsExportCell>? summaryRow;
  final Set<int> rightAlignedColumns;
  final Set<int> highlightRowIndices;
  final List<double> columnWidthWeights;

  const StatisticsExportReport({
    required this.fileBaseName,
    required this.reportTitle,
    required this.reportSubtitle,
    required this.year,
    required this.kpi,
    required this.exportedAt,
    required this.exportedBy,
    required this.headers,
    required this.rows,
    this.summaryRow,
    this.rightAlignedColumns = const {},
    this.highlightRowIndices = const {},
    this.columnWidthWeights = const [],
  });

  String get csvFileName => '$fileBaseName.csv';
  String get xlsxFileName => '$fileBaseName.xlsx';
  String get pdfFileName => '$fileBaseName.pdf';

  String get normalizedExporter =>
      exportedBy.trim().isNotEmpty ? exportedBy.trim() : 'Quản trị viên';

  List<List<String>> get pdfRows =>
      rows.map((r) => r.map((c) => c.pdfText).toList()).toList();

  List<String>? get pdfSummaryRow =>
      summaryRow?.map((c) => c.pdfText).toList();

  List<List<String>> get csvRows =>
      rows.map((r) => r.map((c) => c.csvText).toList()).toList();

  List<String>? get csvSummaryRow =>
      summaryRow?.map((c) => c.csvText).toList();
}
