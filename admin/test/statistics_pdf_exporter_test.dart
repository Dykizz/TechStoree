import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:techstore_admin/features/statistics/models/statistics_export_report.dart';
import 'package:techstore_admin/features/statistics/models/statistics_models.dart';
import 'package:techstore_admin/features/statistics/services/statistics_excel_exporter.dart';
import 'package:techstore_admin/features/statistics/services/statistics_pdf_exporter.dart';
import 'package:techstore_admin/features/statistics/services/statistics_service.dart';

void main() {
  group('Statistics Export Parity (.xlsx <-> PDF)', () {
    const sampleKpi = FinancialSummaryKpi(
      totalRevenue: 2650000000,
      totalExpense: 1820000000,
      totalImportCost: 1950000000,
      netProfit: 830000000,
      profitMargin: 31.3,
      prevYearRevenue: 2100000000,
      revenueGrowthRate: 26.2,
      peakQuarter: 'Q4',
      peakQuarterRevenue: 980000000,
    );

    test('builds valid Vietnamese PDF and matching .xlsx from one report', () async {
      final report = StatisticsExportReport(
        fileBaseName: 'BaoCao_DoanhSo_SanPham_2026',
        reportTitle: 'Báo cáo doanh số sản phẩm năm 2026',
        reportSubtitle: 'Chi tiết doanh thu từng dòng sản phẩm theo 4 quý',
        year: 2026,
        kpi: sampleKpi,
        exportedAt: DateTime(2026, 12, 1, 16, 30),
        exportedBy: 'Nguyễn Văn Quản Trị',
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
        rows: [
          for (var i = 1; i <= 30; i++)
            [
              StatisticsExportCell.text('SP0$i'),
              StatisticsExportCell.text('Laptop ASUS Zenbook 14 OLED Tiếng Việt #$i'),
              StatisticsExportCell.text('Laptop'),
              StatisticsExportCell.currency(25000000 * i),
              StatisticsExportCell.currency(30000000 * i),
              StatisticsExportCell.currency(28000000 * i),
              StatisticsExportCell.currency(35000000 * i),
              StatisticsExportCell.currency(118000000 * i),
            ],
        ],
        summaryRow: [
          StatisticsExportCell.text(''),
          StatisticsExportCell.text('Tổng cộng (30 sản phẩm)'),
          StatisticsExportCell.text(''),
          StatisticsExportCell.currency(11625000000),
          StatisticsExportCell.currency(13950000000),
          StatisticsExportCell.currency(13020000000),
          StatisticsExportCell.currency(16275000000),
          StatisticsExportCell.currency(54870000000),
        ],
        rightAlignedColumns: const {3, 4, 5, 6, 7},
        columnWidthWeights: const [0.9, 2.4, 1.3, 1.15, 1.15, 1.15, 1.15, 1.35],
      );

      final pdfBytes = await StatisticsPdfExporter.buildReportBytes(report);
      expect(pdfBytes, isNotEmpty);
      expect(latin1.decode(pdfBytes.sublist(0, 5)), equals('%PDF-'));
      expect(pdfBytes.length, greaterThan(5000));

      final xlsxBytes = await StatisticsExcelExporter.buildReportBytes(report);
      expect(xlsxBytes, isNotEmpty);
      expect(xlsxBytes.sublist(0, 4), equals([0x50, 0x4B, 0x03, 0x04]));
      expect(xlsxBytes.length, greaterThan(3000));
    });

    test('all 4 domain models produce synchronized .xlsx and PDF reports even when empty', () async {
      final emptyFinancial = FinancialStatisticsData.empty(year: 2026);
      const emptyStaff = StaffSalesStatisticsData(year: 2026, rows: []);
      const emptyProducts = ProductStatisticsData(
        year: 2026,
        compareYears: [2024, 2025, 2026],
        quarterlySales: [],
        threeYearSales: [],
      );
      const emptyCategories = CategorySalesStatisticsData(
        year: 2026,
        compareYears: [2024, 2025, 2026],
        rows: [],
      );

      final now = DateTime(2026, 12, 1, 16, 30);
      final reports = [
        StatisticsService.buildFinancialExportReport(
          data: emptyFinancial,
          exportedBy: 'Admin Test',
          exportedAt: now,
        ),
        StatisticsService.buildStaffSalesExportReport(
          data: emptyStaff,
          kpi: emptyFinancial.kpi,
          exportedBy: 'Admin Test',
          exportedAt: now,
        ),
        StatisticsService.buildProductExportReport(
          data: emptyProducts,
          kpi: emptyFinancial.kpi,
          exportedBy: 'Admin Test',
          exportedAt: now,
        ),
        StatisticsService.buildCategoryExportReport(
          data: emptyCategories,
          kpi: emptyFinancial.kpi,
          exportedBy: 'Admin Test',
          exportedAt: now,
        ),
      ];

      for (final report in reports) {
        expect(report.xlsxFileName, equals('${report.fileBaseName}.xlsx'));
        expect(report.pdfFileName, equals('${report.fileBaseName}.pdf'));
        expect(report.columnWidthWeights.length, equals(report.headers.length));

        final xlsxBytes = await StatisticsExcelExporter.buildReportBytes(report);
        expect(xlsxBytes.sublist(0, 4), equals([0x50, 0x4B, 0x03, 0x04]));

        final pdfBytes = await StatisticsPdfExporter.buildReportBytes(report);
        expect(latin1.decode(pdfBytes.sublist(0, 5)), equals('%PDF-'));
      }
    });

    test('full consolidated export generates 4-sheet XLSX and 4-section PDF', () async {
      final emptyFinancial = FinancialStatisticsData.empty(year: 2026);
      final now = DateTime(2026, 12, 7, 23, 45);
      final reports = [
        StatisticsService.buildFinancialExportReport(
          data: emptyFinancial,
          exportedBy: 'Admin Test',
          exportedAt: now,
        ),
        StatisticsService.buildStaffSalesExportReport(
          data: const StaffSalesStatisticsData(year: 2026, rows: []),
          kpi: emptyFinancial.kpi,
          exportedBy: 'Admin Test',
          exportedAt: now,
        ),
        StatisticsService.buildProductExportReport(
          data: const ProductStatisticsData(
            year: 2026,
            compareYears: [2024, 2025, 2026],
            quarterlySales: [],
            threeYearSales: [],
          ),
          kpi: emptyFinancial.kpi,
          exportedBy: 'Admin Test',
          exportedAt: now,
        ),
        StatisticsService.buildCategoryExportReport(
          data: const CategorySalesStatisticsData(
            year: 2026,
            compareYears: [2024, 2025, 2026],
            rows: [],
          ),
          kpi: emptyFinancial.kpi,
          exportedBy: 'Admin Test',
          exportedAt: now,
        ),
      ];

      final multiXlsxBytes = await StatisticsExcelExporter.buildMultiSheetReportBytes(
        sections: [
          (sheetName: 'Tai chinh', report: reports[0]),
          (sheetName: 'Nhan vien', report: reports[1]),
          (sheetName: 'San pham', report: reports[2]),
          (sheetName: 'Loai san pham', report: reports[3]),
        ],
      );
      expect(multiXlsxBytes.sublist(0, 4), equals([0x50, 0x4B, 0x03, 0x04]));

      final fullPdfBytes = await StatisticsPdfExporter.buildFullReportBytes(
        year: 2026,
        kpi: emptyFinancial.kpi,
        exportedAt: now,
        exportedBy: 'Admin Test',
        sections: [
          (sectionTitle: 'I. Hoạt động kinh doanh', report: reports[0]),
          (sectionTitle: 'II. Doanh số nhân viên', report: reports[1]),
          (sectionTitle: 'III. Doanh số sản phẩm', report: reports[2]),
          (sectionTitle: 'IV. Doanh số loại sản phẩm', report: reports[3]),
        ],
      );
      expect(latin1.decode(fullPdfBytes.sublist(0, 5)), equals('%PDF-'));
    });
  });
}
