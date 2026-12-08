using System.Globalization;
using ClosedXML.Excel;
using QuestPDF.Fluent;
using QuestPDF.Helpers;
using QuestPDF.Infrastructure;
using WebBanHang.Api.Common;
using WebBanHang.Api.DTOs.Statistics;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Services;

/// <summary>
/// Dịch vụ tạo và xuất báo cáo thống kê Excel (.xlsx) và PDF tiếng Việt trực tiếp tại Backend.
/// Đảm bảo Single Source of Truth từ <see cref="IStatisticsService.GetExportSnapshotAsync"/>.
/// </summary>
public class StatisticsExportService(IStatisticsService statisticsService) : IStatisticsExportService
{
    private const string CurrencyNumberFormat = "#,##0\" ₫\"";
    private const string PercentNumberFormat = "0.0%";

    private const string PrimaryHex = "#1D4ED8";
    private const string HeaderBgHex = "#1E3A8A";
    private const string ZebraBgHex = "#F8FAFC";
    private const string SummaryBgHex = "#EFF6FF";
    private const string ProfitBgHex = "#ECFDF5";
    private const string BorderHex = "#CBD5E1";
    private const string TextPrimaryHex = "#0F172A";
    private const string TextSecondaryHex = "#475569";
    private const string SuccessHex = "#059669";
    private const string DangerHex = "#DC2626";

    private static readonly CultureInfo ViCulture = CultureInfo.GetCultureInfo("vi-VN");

    static StatisticsExportService()
    {
        QuestPDF.Settings.License = LicenseType.Community;
    }

    private sealed record ExportCell(
        string DisplayText,
        decimal? NumericValue = null,
        bool IsCurrency = false,
        bool IsPercentage = false)
    {
        public static ExportCell Text(string value) => new(value);

        public static ExportCell Currency(decimal value)
        {
            var rounded = Math.Round(value, 0, MidpointRounding.AwayFromZero);
            return new ExportCell(FormatCurrency(rounded), rounded, IsCurrency: true);
        }

        public static ExportCell Percentage(double value) =>
            new($"{value.ToString("0.0", CultureInfo.InvariantCulture)}%", (decimal)(value / 100.0), IsPercentage: true);
    }

    private sealed record ExportReport(
        string ReportTitle,
        string ReportSubtitle,
        int Year,
        FinancialSummaryKpiDto Kpi,
        DateTime ExportedAtVn,
        string ExportedBy,
        List<string> Headers,
        List<List<ExportCell>> Rows,
        List<ExportCell>? SummaryRow,
        HashSet<int> RightAlignedColumns,
        HashSet<int> HighlightRowIndices,
        List<float> ColumnWidthWeights);

    private static readonly (int TabIndex, string SheetName, string SectionTitle)[] FullAnnualTabSpecs =
    [
        (0, "Tai chinh", "I. Hoạt động kinh doanh"),
        (1, "Nhan vien", "II. Doanh số nhân viên"),
        (2, "San pham", "III. Doanh số sản phẩm"),
        (3, "Loai san pham", "IV. Doanh số loại sản phẩm")
    ];

    public async Task<StatisticsExportFileResult> ExportAsync(
        int? year,
        int? compareEndYear,
        string format,
        string exportedBy)
    {
        var overview = await statisticsService.GetExportSnapshotAsync(year, compareEndYear);
        var exportedAtVn = DateTimeHelper.ToVietnamTime(DateTime.UtcNow);
        var safeExporter = string.IsNullOrWhiteSpace(exportedBy) ? "Quản trị viên" : exportedBy.Trim();
        var isPdf = string.Equals(format, "pdf", StringComparison.OrdinalIgnoreCase);

        var sections = FullAnnualTabSpecs
            .Select(s => (s.SheetName, s.SectionTitle, Report: BuildTabReport(overview, s.TabIndex, safeExporter, exportedAtVn)))
            .ToList();

        if (isPdf)
        {
            var bytes = BuildFullPdfBytes(overview.Year, overview.FinancialKpi, exportedAtVn, safeExporter, sections);
            return new StatisticsExportFileResult(bytes, "application/pdf", $"BaoCao_ThongKe_TongHop_{overview.Year}.pdf");
        }

        var xlsxBytes = BuildMultiSheetXlsxBytes(sections.Select(s => (s.SheetName, s.Report)).ToList());
        return new StatisticsExportFileResult(
            xlsxBytes,
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            $"BaoCao_ThongKe_TongHop_{overview.Year}.xlsx");
    }

    private static string ResolveFinancialMetricLabel(string? metricType) =>
        (metricType ?? string.Empty).Trim() switch
        {
            "cogs" => "Giá vốn hàng bán (COGS)",
            "grossProfit" => "Lợi nhuận gộp",
            "importCost" => "Chi phí nhập kho (PO)",
            _ => "Doanh thu bán hàng",
        };

    private static ExportReport BuildTabReport(
        StatisticsExportSnapshot overview,
        int tabIndex,
        string exportedBy,
        DateTime exportedAtVn)
    {
        var year = overview.Year;
        var kpi = overview.FinancialKpi;

        if (tabIndex == 0)
        {
            var highlight = new HashSet<int>();
            var exportRows = new List<List<ExportCell>>();
            for (int i = 0; i < overview.FinancialRows.Count; i++)
            {
                var r = overview.FinancialRows[i];
                if (r.IsProfit) highlight.Add(i);
                exportRows.Add(
                [
                    ExportCell.Text(ResolveFinancialMetricLabel(r.MetricType)),
                    ExportCell.Currency(r.Q1),
                    ExportCell.Currency(r.Q2),
                    ExportCell.Currency(r.Q3),
                    ExportCell.Currency(r.Q4),
                    ExportCell.Currency(r.Q1 + r.Q2 + r.Q3 + r.Q4)
                ]);
            }

            return new ExportReport(
                $"Báo cáo hoạt động kinh doanh năm {year}",
                "Phân tích doanh thu, giá vốn hàng bán, lợi nhuận gộp và chi phí nhập kho theo 4 quý",
                year,
                kpi,
                exportedAtVn,
                exportedBy,
                [$"Chỉ tiêu ({year})", "Quý 1", "Quý 2", "Quý 3", "Quý 4", "Tổng cộng"],
                exportRows,
                null,
                [1, 2, 3, 4, 5],
                highlight,
                [2.6f, 1.3f, 1.3f, 1.3f, 1.3f, 1.5f]);
        }

        if (tabIndex == 1)
        {
            var rows = overview.StaffSales;
            decimal sq1 = 0, sq2 = 0, sq3 = 0, sq4 = 0, sTotal = 0;
            var exportRows = rows.Select(r =>
            {
                var total = r.Q1 + r.Q2 + r.Q3 + r.Q4;
                sq1 += r.Q1; sq2 += r.Q2; sq3 += r.Q3; sq4 += r.Q4; sTotal += total;
                return new List<ExportCell>
                {
                    ExportCell.Text(r.StaffCode),
                    ExportCell.Text(r.StaffName),
                    ExportCell.Text(r.RoleTitle),
                    ExportCell.Currency(r.Q1),
                    ExportCell.Currency(r.Q2),
                    ExportCell.Currency(r.Q3),
                    ExportCell.Currency(r.Q4),
                    ExportCell.Currency(total)
                };
            }).ToList();

            var summary = rows.Count == 0 ? null : new List<ExportCell>
            {
                ExportCell.Text(""),
                ExportCell.Text($"Tổng cộng ({rows.Count} nhân viên)"),
                ExportCell.Text(""),
                ExportCell.Currency(sq1),
                ExportCell.Currency(sq2),
                ExportCell.Currency(sq3),
                ExportCell.Currency(sq4),
                ExportCell.Currency(sTotal)
            };

            return new ExportReport(
                $"Báo cáo doanh số nhân viên năm {year}",
                "Tổng hợp doanh số bán hàng của đội ngũ nhân viên theo 4 quý",
                year,
                kpi,
                exportedAtVn,
                exportedBy,
                ["Mã NV", "Họ và tên nhân viên", "Chức vụ", "Quý 1", "Quý 2", "Quý 3", "Quý 4", "Tổng cộng"],
                exportRows,
                summary,
                [3, 4, 5, 6, 7],
                [],
                [0.9f, 2.0f, 1.3f, 1.2f, 1.2f, 1.2f, 1.2f, 1.4f]);
        }

        if (tabIndex == 2)
        {
            var rows = overview.ProductQuarterlySales;
            decimal sq1 = 0, sq2 = 0, sq3 = 0, sq4 = 0, sTotal = 0;
            var exportRows = rows.Select(r =>
            {
                var total = r.Q1 + r.Q2 + r.Q3 + r.Q4;
                sq1 += r.Q1; sq2 += r.Q2; sq3 += r.Q3; sq4 += r.Q4; sTotal += total;
                return new List<ExportCell>
                {
                    ExportCell.Text(r.ProductCode),
                    ExportCell.Text(r.ProductName),
                    ExportCell.Text(r.CategoryName),
                    ExportCell.Currency(r.Q1),
                    ExportCell.Currency(r.Q2),
                    ExportCell.Currency(r.Q3),
                    ExportCell.Currency(r.Q4),
                    ExportCell.Currency(total)
                };
            }).ToList();

            var summary = rows.Count == 0 ? null : new List<ExportCell>
            {
                ExportCell.Text(""),
                ExportCell.Text($"Tổng cộng ({rows.Count} sản phẩm)"),
                ExportCell.Text(""),
                ExportCell.Currency(sq1),
                ExportCell.Currency(sq2),
                ExportCell.Currency(sq3),
                ExportCell.Currency(sq4),
                ExportCell.Currency(sTotal)
            };

            return new ExportReport(
                $"Báo cáo doanh số sản phẩm năm {year}",
                "Chi tiết doanh thu từng dòng sản phẩm theo 4 quý",
                year,
                kpi,
                exportedAtVn,
                exportedBy,
                ["Mã SP", "Tên sản phẩm", "Ngành hàng", "Quý 1", "Quý 2", "Quý 3", "Quý 4", "Tổng cộng"],
                exportRows,
                summary,
                [3, 4, 5, 6, 7],
                [],
                [0.9f, 2.4f, 1.3f, 1.15f, 1.15f, 1.15f, 1.15f, 1.35f]);
        }

        // tabIndex == 3: Loại sản phẩm
        var catRows = overview.CategorySales;
        decimal cq1 = 0, cq2 = 0, cq3 = 0, cq4 = 0, cTotal = 0;
        var catExportRows = catRows.Select(r =>
        {
            cq1 += r.Q1; cq2 += r.Q2; cq3 += r.Q3; cq4 += r.Q4; cTotal += r.TotalQuarterly;
            return new List<ExportCell>
            {
                ExportCell.Text(r.CategoryCode),
                ExportCell.Text(r.CategoryName),
                ExportCell.Currency(r.Q1),
                ExportCell.Currency(r.Q2),
                ExportCell.Currency(r.Q3),
                ExportCell.Currency(r.Q4),
                ExportCell.Currency(r.TotalQuarterly),
                ExportCell.Percentage(r.SharePercentage)
            };
        }).ToList();

        var catSummary = catRows.Count == 0 ? null : new List<ExportCell>
        {
            ExportCell.Text(""),
            ExportCell.Text($"Tổng cộng ({catRows.Count} ngành hàng)"),
            ExportCell.Currency(cq1),
            ExportCell.Currency(cq2),
            ExportCell.Currency(cq3),
            ExportCell.Currency(cq4),
            ExportCell.Currency(cTotal),
            ExportCell.Percentage(cTotal > 0 ? 100.0 : 0.0)
        };

        return new ExportReport(
            $"Báo cáo doanh số ngành hàng năm {year}",
            "Phân bổ doanh thu và tỷ trọng đóng góp theo từng loại sản phẩm",
            year,
            kpi,
            exportedAtVn,
            exportedBy,
            ["Mã loại", "Tên loại sản phẩm", "Quý 1", "Quý 2", "Quý 3", "Quý 4", "Tổng cộng", "Tỷ trọng (%)"],
            catExportRows,
            catSummary,
            [2, 3, 4, 5, 6, 7],
            [],
            [0.95f, 2.1f, 1.2f, 1.2f, 1.2f, 1.2f, 1.35f, 0.9f]);
    }

    // =========================================================================
    // 1. XUẤT EXCEL (.XLSX) BẰNG CLOSEDXML
    // =========================================================================

    private static byte[] BuildMultiSheetXlsxBytes(List<(string SheetName, ExportReport Report)> sections)
    {
        using var workbook = new XLWorkbook();

        foreach (var (rawName, report) in sections)
        {
            var sheetName = SanitizeSheetName(rawName);
            var ws = workbook.Worksheets.Add(sheetName);
            ws.PageSetup.PageOrientation = XLPageOrientation.Landscape;
            ws.PageSetup.PaperSize = XLPaperSize.A4Paper;

            var colCount = Math.Max(report.Headers.Count, 4);
            var exportedAtStr = report.ExportedAtVn.ToString("dd/MM/yyyy HH:mm");
            var leftEndCol = Math.Max(1, colCount - 2);
            var rightStartCol = Math.Min(colCount, leftEndCol + 1);

            // Header
            WriteMergedText(ws, 1, 1, leftEndCol, "TECHSTORE ADMIN · BÁO CÁO THỐNG KÊ", 9, true, PrimaryHex);
            WriteMergedText(ws, 1, rightStartCol, colCount, $"Kỳ thống kê: Năm {report.Year}", 9, true, TextPrimaryHex, ZebraBgHex, XLAlignmentHorizontalValues.Right);

            WriteMergedText(ws, 2, 1, leftEndCol, report.ReportTitle.ToUpperInvariant(), 14, true, TextPrimaryHex);
            ws.Row(2).Height = 24;
            WriteMergedText(ws, 2, rightStartCol, colCount, $"Ngày xuất: {exportedAtStr}", 9, false, TextSecondaryHex, ZebraBgHex, XLAlignmentHorizontalValues.Right);

            WriteMergedText(ws, 3, 1, leftEndCol, report.ReportSubtitle, 10, false, TextSecondaryHex);
            WriteMergedText(ws, 3, rightStartCol, colCount, $"Người xuất: {report.ExportedBy}", 9, false, TextSecondaryHex, ZebraBgHex, XLAlignmentHorizontalValues.Right);

            var headerLine = ws.Range(3, 1, 3, colCount);
            headerLine.Style.Border.BottomBorder = XLBorderStyleValues.Medium;
            headerLine.Style.Border.BottomBorderColor = XLColor.FromHtml(PrimaryHex);

            // KPI Strip
            var row = 5;
            WriteMergedText(ws, row, 1, colCount, $"TÓM TẮT CHỈ SỐ KPI NĂM {report.Year}", 10, true, TextPrimaryHex);
            row++;

            var kpi = report.Kpi;
            var kpiCards = new (string Label, decimal? NumVal, string? TextVal, string Sub, string Color)[]
            {
                ($"TỔNG DOANH THU ({report.Year})", Math.Round(kpi.TotalRevenue, 0), null,
                    kpi.RevenueGrowthRate.HasValue
                        ? $"So với năm {report.Year - 1}: {(kpi.RevenueGrowthRate.Value >= 0 ? "+" : "")}{kpi.RevenueGrowthRate.Value:0.0}%"
                        : "Đơn hàng hoàn thành",
                    PrimaryHex),
                ("GIÁ VỐN HÀNG BÁN (COGS)", Math.Round(kpi.TotalExpense, 0), null,
                    $"Nhập kho PO: {FormatCurrency(kpi.TotalImportCost)}",
                    TextPrimaryHex),
                ("LỢI NHUẬN GỘP", Math.Round(kpi.NetProfit, 0), null,
                    $"Biên lợi nhuận: {kpi.ProfitMargin:0.0}%",
                    kpi.NetProfit >= 0 ? SuccessHex : DangerHex),
                ("QUÝ ĐỈNH DOANH THU", null,
                    kpi.PeakQuarterRevenue > 0 ? $"{kpi.PeakQuarter} ({FormatCurrency(kpi.PeakQuarterRevenue)})" : "Chưa có dữ liệu",
                    $"Phân bổ 4 quý năm {report.Year}",
                    TextPrimaryHex)
            };

            var spans = SplitColumnSpans(colCount, kpiCards.Length);
            for (int i = 0; i < kpiCards.Length; i++)
            {
                var (fromCol, toCol) = spans[i];
                var card = kpiCards[i];

                WriteMergedText(ws, row, fromCol, toCol, card.Label, 8.5, true, TextSecondaryHex, ZebraBgHex);

                var valRange = ws.Range(row + 1, fromCol, row + 1, toCol);
                if (fromCol != toCol) valRange.Merge();
                if (card.NumVal.HasValue)
                {
                    valRange.FirstCell().Value = card.NumVal.Value;
                    valRange.FirstCell().Style.NumberFormat.Format = CurrencyNumberFormat;
                }
                else
                {
                    valRange.FirstCell().Value = card.TextVal ?? "";
                }
                valRange.Style.Font.FontName = "Segoe UI";
                valRange.Style.Font.FontSize = 11.5;
                valRange.Style.Font.Bold = true;
                valRange.Style.Font.FontColor = XLColor.FromHtml(card.Color);
                valRange.Style.Fill.BackgroundColor = XLColor.FromHtml(ZebraBgHex);
                valRange.Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Left;
                valRange.Style.Alignment.Vertical = XLAlignmentVerticalValues.Center;
                ws.Row(row + 1).Height = 20;

                WriteMergedText(ws, row + 2, fromCol, toCol, card.Sub, 8.5, false, TextSecondaryHex, ZebraBgHex);

                var box = ws.Range(row, fromCol, row + 2, toCol);
                box.Style.Border.OutsideBorder = XLBorderStyleValues.Thin;
                box.Style.Border.OutsideBorderColor = XLColor.FromHtml(BorderHex);
            }

            row += 4;

            // Data Table
            if (report.Headers.Count > 0)
            {
                ws.Row(row).Height = 24;
                for (int c = 0; c < report.Headers.Count; c++)
                {
                    var cell = ws.Cell(row, c + 1);
                    cell.Value = report.Headers[c];
                    cell.Style.Font.FontName = "Segoe UI";
                    cell.Style.Font.FontSize = 10;
                    cell.Style.Font.Bold = true;
                    cell.Style.Font.FontColor = XLColor.White;
                    cell.Style.Fill.BackgroundColor = XLColor.FromHtml(HeaderBgHex);
                    cell.Style.Alignment.WrapText = true;
                    cell.Style.Alignment.Vertical = XLAlignmentVerticalValues.Center;
                    cell.Style.Alignment.Horizontal = report.RightAlignedColumns.Contains(c)
                        ? XLAlignmentHorizontalValues.Right
                        : XLAlignmentHorizontalValues.Left;
                    cell.Style.Border.OutsideBorder = XLBorderStyleValues.Thin;
                    cell.Style.Border.OutsideBorderColor = XLColor.FromHtml(BorderHex);
                }
                row++;

                if (report.Rows.Count == 0)
                {
                    WriteMergedText(ws, row, 1, report.Headers.Count, "Chưa có dữ liệu thống kê cho kỳ báo cáo này.", 10, false, TextSecondaryHex, ZebraBgHex, XLAlignmentHorizontalValues.Center);
                    ws.Row(row).Height = 28;
                    ws.Range(row, 1, row, report.Headers.Count).Style.Border.OutsideBorder = XLBorderStyleValues.Thin;
                    ws.Range(row, 1, row, report.Headers.Count).Style.Border.OutsideBorderColor = XLColor.FromHtml(BorderHex);
                }
                else
                {
                    for (int r = 0; r < report.Rows.Count; r++)
                    {
                        var rowCells = report.Rows[r];
                        var isHighlight = report.HighlightRowIndices.Contains(r);
                        var bg = isHighlight ? ProfitBgHex : (r % 2 == 1 ? ZebraBgHex : "#FFFFFF");
                        ws.Row(row).Height = 20;

                        for (int c = 0; c < report.Headers.Count; c++)
                        {
                            var cell = ws.Cell(row, c + 1);
                            var dc = c < rowCells.Count ? rowCells[c] : ExportCell.Text("");
                            SetTypedCellValue(cell, dc);

                            var isRight = report.RightAlignedColumns.Contains(c);
                            cell.Style.Font.FontName = "Segoe UI";
                            cell.Style.Font.FontSize = 10;
                            cell.Style.Font.Bold = isHighlight || (isRight && c == report.Headers.Count - 1);
                            cell.Style.Font.FontColor = XLColor.FromHtml(isHighlight ? SuccessHex : TextPrimaryHex);
                            cell.Style.Fill.BackgroundColor = XLColor.FromHtml(bg);
                            cell.Style.Alignment.WrapText = true;
                            cell.Style.Alignment.Vertical = XLAlignmentVerticalValues.Center;
                            cell.Style.Alignment.Horizontal = isRight ? XLAlignmentHorizontalValues.Right : XLAlignmentHorizontalValues.Left;
                            cell.Style.Border.OutsideBorder = XLBorderStyleValues.Thin;
                            cell.Style.Border.OutsideBorderColor = XLColor.FromHtml(BorderHex);
                        }
                        row++;
                    }

                    if (report.SummaryRow != null)
                    {
                        ws.Row(row).Height = 22;
                        for (int c = 0; c < report.Headers.Count; c++)
                        {
                            var cell = ws.Cell(row, c + 1);
                            var dc = c < report.SummaryRow.Count ? report.SummaryRow[c] : ExportCell.Text("");
                            SetTypedCellValue(cell, dc);

                            var isRight = report.RightAlignedColumns.Contains(c);
                            var isLast = c == report.Headers.Count - 1;
                            cell.Style.Font.FontName = "Segoe UI";
                            cell.Style.Font.FontSize = 10;
                            cell.Style.Font.Bold = true;
                            cell.Style.Font.FontColor = XLColor.FromHtml(isLast ? PrimaryHex : TextPrimaryHex);
                            cell.Style.Fill.BackgroundColor = XLColor.FromHtml(SummaryBgHex);
                            cell.Style.Alignment.WrapText = true;
                            cell.Style.Alignment.Vertical = XLAlignmentVerticalValues.Center;
                            cell.Style.Alignment.Horizontal = isRight ? XLAlignmentHorizontalValues.Right : XLAlignmentHorizontalValues.Left;
                            cell.Style.Border.OutsideBorder = XLBorderStyleValues.Thin;
                            cell.Style.Border.OutsideBorderColor = XLColor.FromHtml(BorderHex);
                            cell.Style.Border.TopBorder = XLBorderStyleValues.Medium;
                            cell.Style.Border.TopBorderColor = XLColor.FromHtml(PrimaryHex);
                        }
                    }
                }
            }

            // Đặt độ rộng cột rõ ràng (tránh ### mà không phụ thuộc font Linux)
            for (int c = 0; c < colCount; c++)
            {
                double width = c < report.ColumnWidthWeights.Count
                    ? Math.Clamp(report.ColumnWidthWeights[c] * 14.5, 13.0, 44.0)
                    : 18.0;

                if (c < report.Headers.Count)
                {
                    var maxLen = report.Headers[c].Length + 4;
                    foreach (var rowCells in report.Rows)
                    {
                        if (c < rowCells.Count) maxLen = Math.Max(maxLen, rowCells[c].DisplayText.Length + 3);
                    }
                    if (report.SummaryRow != null && c < report.SummaryRow.Count)
                    {
                        maxLen = Math.Max(maxLen, report.SummaryRow[c].DisplayText.Length + 3);
                    }
                    width = Math.Max(width, Math.Min(maxLen, 44.0));
                }
                ws.Column(c + 1).Width = width;
            }
        }

        using var ms = new MemoryStream();
        workbook.SaveAs(ms);
        return ms.ToArray();
    }

    // =========================================================================
    // 2. XUẤT PDF BẰNG QUESTPDF (DEJAVU SANS UNICODE)
    // =========================================================================

    private static byte[] BuildFullPdfBytes(
        int year,
        FinancialSummaryKpiDto kpi,
        DateTime exportedAtVn,
        string exportedBy,
        List<(string SheetName, string SectionTitle, ExportReport Report)> sections)
    {
        var exportedAtStr = exportedAtVn.ToString("dd/MM/yyyy HH:mm");
        return Document.Create(container =>
        {
            container.Page(page =>
            {
                page.Size(PageSizes.A4.Landscape());
                page.Margin(24);
                page.DefaultTextStyle(x => x.FontFamily("DejaVu Sans").FontSize(9).FontColor(TextPrimaryHex));

                page.Content().Column(col =>
                {
                    col.Item().Element(c => ComposePdfHeader(
                        c,
                        $"BÁO CÁO THỐNG KÊ KINH DOANH TỔNG HỢP NĂM {year}",
                        "Bao gồm đầy đủ 4 báo cáo: Tài chính 4 quý, Doanh số nhân viên, Sản phẩm và Loại sản phẩm",
                        year,
                        exportedAtStr,
                        exportedBy));
                    col.Item().PaddingTop(10).Element(c => ComposePdfKpiStrip(c, kpi, year));

                    foreach (var (_, sectionTitle, report) in sections)
                    {
                        col.Item().PaddingTop(14).Column(sec =>
                        {
                            sec.Item().PaddingBottom(4).Text(sectionTitle.ToUpperInvariant())
                                .FontSize(10.5f).Bold().FontColor(HeaderBgHex);
                            sec.Item().Element(c => ComposePdfTable(c, report));
                        });
                    }
                });

                page.Footer().Element(c => ComposePdfFooter(c, exportedAtStr));
            });
        }).GeneratePdf();
    }

    private static void ComposePdfHeader(
        IContainer container,
        string title,
        string subtitle,
        int year,
        string exportedAtStr,
        string exportedBy)
    {
        container.BorderBottom(1.5f).BorderColor(PrimaryHex).PaddingBottom(8).Row(row =>
        {
            row.RelativeItem().Column(left =>
            {
                left.Item().Text("TECHSTORE ADMIN · BÁO CÁO THỐNG KÊ").FontSize(8).Bold().FontColor(PrimaryHex);
                left.Item().PaddingTop(2).Text(title.ToUpperInvariant()).FontSize(13.5f).Bold().FontColor(TextPrimaryHex);
                left.Item().PaddingTop(2).Text(subtitle).FontSize(8.5f).FontColor(TextSecondaryHex);
            });
            row.ConstantItem(12);
            row.ConstantItem(190).Background(ZebraBgHex).Border(0.6f).BorderColor(BorderHex).Padding(7).Column(right =>
            {
                right.Item().AlignRight().Text($"Kỳ thống kê: Năm {year}").FontSize(8.5f).Bold().FontColor(TextPrimaryHex);
                right.Item().PaddingTop(2).AlignRight().Text($"Ngày xuất: {exportedAtStr}").FontSize(8).FontColor(TextSecondaryHex);
                right.Item().PaddingTop(1).AlignRight().Text($"Người xuất: {exportedBy}").FontSize(8).FontColor(TextSecondaryHex);
            });
        });
    }

    private static void ComposePdfKpiStrip(IContainer container, FinancialSummaryKpiDto kpi, int year)
    {
        var marginText = $"Biên lợi nhuận: {kpi.ProfitMargin:0.0}%";
        var peakText = kpi.PeakQuarterRevenue > 0
            ? $"{kpi.PeakQuarter} ({FormatCurrency(kpi.PeakQuarterRevenue)})"
            : "Chưa có dữ liệu";

        container.Row(row =>
        {
            row.RelativeItem().Element(c => ComposePdfKpiBox(c,
                $"TỔNG DOANH THU ({year})",
                FormatCurrency(kpi.TotalRevenue),
                kpi.RevenueGrowthRate.HasValue
                    ? $"So với năm {year - 1}: {(kpi.RevenueGrowthRate.Value >= 0 ? "+" : "")}{kpi.RevenueGrowthRate.Value:0.0}%"
                    : "Đơn hàng hoàn thành",
                PrimaryHex));
            row.ConstantItem(8);
            row.RelativeItem().Element(c => ComposePdfKpiBox(c,
                "GIÁ VỐN HÀNG BÁN (COGS)",
                FormatCurrency(kpi.TotalExpense),
                $"Nhập kho PO: {FormatCurrency(kpi.TotalImportCost)}",
                TextPrimaryHex));
            row.ConstantItem(8);
            row.RelativeItem().Element(c => ComposePdfKpiBox(c,
                "LỢI NHUẬN GỘP",
                FormatCurrency(kpi.NetProfit),
                marginText,
                kpi.NetProfit >= 0 ? SuccessHex : DangerHex));
            row.ConstantItem(8);
            row.RelativeItem().Element(c => ComposePdfKpiBox(c,
                "QUÝ ĐỈNH DOANH THU",
                peakText,
                $"Phân bổ 4 quý năm {year}",
                TextPrimaryHex));
        });
    }

    private static void ComposePdfKpiBox(IContainer container, string label, string value, string sub, string valueColor)
    {
        container.Background(ZebraBgHex).Border(0.6f).BorderColor(BorderHex).Padding(8).Column(col =>
        {
            col.Item().Text(label).FontSize(7.5f).Bold().FontColor(TextSecondaryHex);
            col.Item().PaddingTop(3).Text(value).FontSize(10.5f).Bold().FontColor(valueColor);
            col.Item().PaddingTop(2).Text(sub).FontSize(7.5f).FontColor(TextSecondaryHex);
        });
    }

    private static void ComposePdfTable(IContainer container, ExportReport report)
    {
        if (report.Rows.Count == 0)
        {
            container.Background(ZebraBgHex).Border(0.6f).BorderColor(BorderHex).Padding(16)
                .AlignCenter().Text("Chưa có dữ liệu thống kê cho kỳ báo cáo này.").FontSize(9).FontColor(TextSecondaryHex);
            return;
        }

        container.Table(table =>
        {
            table.ColumnsDefinition(cols =>
            {
                for (int i = 0; i < report.Headers.Count; i++)
                {
                    var weight = i < report.ColumnWidthWeights.Count ? report.ColumnWidthWeights[i] : 1.0f;
                    cols.RelativeColumn(weight);
                }
            });

            table.Header(header =>
            {
                for (int c = 0; c < report.Headers.Count; c++)
                {
                    var isRight = report.RightAlignedColumns.Contains(c);
                    var cell = header.Cell()
                        .Background(HeaderBgHex)
                        .Border(0.5f).BorderColor(BorderHex)
                        .PaddingVertical(6).PaddingHorizontal(6);
                    var text = isRight
                        ? cell.AlignRight().Text(report.Headers[c])
                        : cell.AlignLeft().Text(report.Headers[c]);
                    text.FontSize(8.5f).Bold().FontColor(Colors.White);
                }
            });

            for (int r = 0; r < report.Rows.Count; r++)
            {
                var rowCells = report.Rows[r];
                var isHighlight = report.HighlightRowIndices.Contains(r);
                var bg = isHighlight ? ProfitBgHex : (r % 2 == 1 ? ZebraBgHex : "#FFFFFF");

                for (int c = 0; c < report.Headers.Count; c++)
                {
                    var isRight = report.RightAlignedColumns.Contains(c);
                    var val = c < rowCells.Count ? rowCells[c].DisplayText : "";
                    var cell = table.Cell()
                        .Background(bg)
                        .Border(0.5f).BorderColor(BorderHex)
                        .PaddingVertical(5).PaddingHorizontal(6);
                    var text = isRight ? cell.AlignRight().Text(val) : cell.AlignLeft().Text(val);
                    text.FontSize(8.5f)
                        .FontColor(isHighlight ? SuccessHex : TextPrimaryHex);
                    if (isHighlight || (isRight && c == report.Headers.Count - 1))
                    {
                        text.Bold();
                    }
                }
            }

            if (report.SummaryRow != null)
            {
                for (int c = 0; c < report.Headers.Count; c++)
                {
                    var isRight = report.RightAlignedColumns.Contains(c);
                    var isLast = c == report.Headers.Count - 1;
                    var val = c < report.SummaryRow.Count ? report.SummaryRow[c].DisplayText : "";
                    var cell = table.Cell()
                        .Background(SummaryBgHex)
                        .Border(0.5f).BorderColor(BorderHex)
                        .PaddingVertical(6).PaddingHorizontal(6);
                    var text = isRight ? cell.AlignRight().Text(val) : cell.AlignLeft().Text(val);
                    text.FontSize(8.5f).Bold().FontColor(isLast ? PrimaryHex : TextPrimaryHex);
                }
            }
        });
    }

    private static void ComposePdfFooter(IContainer container, string exportedAtStr)
    {
        container.BorderTop(0.5f).BorderColor(BorderHex).PaddingTop(5).Row(row =>
        {
            row.RelativeItem().Text($"TechStore Admin · Hệ thống thống kê bán hàng (Xuất lúc {exportedAtStr})")
                .FontSize(7.5f).FontColor(TextSecondaryHex);
            row.RelativeItem().AlignRight().Text(x =>
            {
                x.Span("Trang ").FontSize(7.5f).FontColor(TextSecondaryHex);
                x.CurrentPageNumber().FontSize(7.5f).FontColor(TextSecondaryHex);
                x.Span(" / ").FontSize(7.5f).FontColor(TextSecondaryHex);
                x.TotalPages().FontSize(7.5f).FontColor(TextSecondaryHex);
            });
        });
    }

    // =========================================================================
    // HELPERS
    // =========================================================================

    private static string FormatCurrency(decimal amount)
    {
        var rounded = Math.Round(amount, 0, MidpointRounding.AwayFromZero);
        return $"{rounded.ToString("#,##0", ViCulture)} ₫";
    }

    private static void SetTypedCellValue(IXLCell cell, ExportCell dc)
    {
        if (dc.NumericValue.HasValue && dc.IsCurrency)
        {
            cell.Value = dc.NumericValue.Value;
            cell.Style.NumberFormat.Format = CurrencyNumberFormat;
        }
        else if (dc.NumericValue.HasValue && dc.IsPercentage)
        {
            cell.Value = dc.NumericValue.Value;
            cell.Style.NumberFormat.Format = PercentNumberFormat;
        }
        else
        {
            cell.Value = dc.DisplayText;
        }
    }

    private static void WriteMergedText(
        IXLWorksheet ws,
        int row,
        int fromCol,
        int toCol,
        string text,
        double fontSize,
        bool bold,
        string fontColor,
        string? bgColor = null,
        XLAlignmentHorizontalValues hAlign = XLAlignmentHorizontalValues.Left)
    {
        var range = ws.Range(row, fromCol, row, toCol);
        if (fromCol != toCol) range.Merge();
        range.FirstCell().Value = text;
        range.Style.Font.FontName = "Segoe UI";
        range.Style.Font.FontSize = fontSize;
        range.Style.Font.Bold = bold;
        range.Style.Font.FontColor = XLColor.FromHtml(fontColor);
        range.Style.Alignment.Horizontal = hAlign;
        range.Style.Alignment.Vertical = XLAlignmentVerticalValues.Center;
        if (bgColor != null)
        {
            range.Style.Fill.BackgroundColor = XLColor.FromHtml(bgColor);
        }
    }

    private static List<(int From, int To)> SplitColumnSpans(int totalCols, int cardCount)
    {
        var spans = new List<(int, int)>(cardCount);
        var baseW = totalCols / cardCount;
        var extra = totalCols % cardCount;
        var cursor = 1;
        for (int i = 0; i < cardCount; i++)
        {
            var width = baseW + (extra > 0 ? 1 : 0);
            if (extra > 0) extra--;
            spans.Add((cursor, cursor + width - 1));
            cursor += width;
        }
        return spans;
    }

    private static string SanitizeSheetName(string raw)
    {
        var cleaned = System.Text.RegularExpressions.Regex.Replace(raw, @"[:\\/?*\[\]]", "_");
        return cleaned.Length > 31 ? cleaned[..31] : cleaned;
    }
}
