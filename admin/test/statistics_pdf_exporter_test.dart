import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:techstore_admin/features/statistics/models/statistics_export_report.dart';
import 'package:techstore_admin/features/statistics/models/statistics_models.dart';
import 'package:techstore_admin/features/statistics/services/statistics_pdf_exporter.dart';
import 'package:techstore_admin/features/statistics/services/statistics_service.dart';

void main() {
  group('Statistics Export Parity (Excel CSV <-> PDF)', () {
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

    test('builds valid Vietnamese PDF and matching UTF-8 BOM CSV from one report', () async {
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

      final csv = StatisticsService.buildCsvContent(report);
      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv, contains('BÁO CÁO DOANH SỐ SẢN PHẨM NĂM 2026'));
      expect(csv, contains('TÓM TẮT CHỈ SỐ KPI NĂM 2026'));
      expect(csv, contains('"2650000000"'));
      expect(csv, contains('"Mã SP","Tên sản phẩm","Ngành hàng","Quý 1","Quý 2","Quý 3","Quý 4","Tổng cộng"'));
      expect(csv, contains('"Tổng cộng (30 sản phẩm)"'));
      expect(csv, contains('"54870000000"'));
    });

    test('all 4 tabs produce synchronized CSV and PDF reports even on empty dataset', () async {
      final emptyDataset = StatisticsDataset.empty();
      for (var tabIndex = 0; tabIndex < 4; tabIndex++) {
        final report = StatisticsService.buildExportReport(
          dataset: emptyDataset,
          tabIndex: tabIndex,
          year: 2026,
          productYears: const [2024, 2025, 2026],
          exportedBy: 'Admin Test',
          exportedAt: DateTime(2026, 12, 1, 16, 30),
        );

        expect(report.csvFileName, equals('${report.fileBaseName}.csv'));
        expect(report.pdfFileName, equals('${report.fileBaseName}.pdf'));
        expect(report.columnWidthWeights.length, equals(report.headers.length));

        final csv = StatisticsService.buildCsvContent(report);
        expect(csv, contains(report.reportTitle.toUpperCase()));
        expect(csv, contains(report.headers.map((h) => '"$h"').join(',')));

        final pdfBytes = await StatisticsPdfExporter.buildReportBytes(report);
        expect(latin1.decode(pdfBytes.sublist(0, 5)), equals('%PDF-'));
      }
    });
  });
}
