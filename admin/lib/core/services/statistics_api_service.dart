import 'dart:convert';
import 'dart:typed_data';
import '../../features/statistics/models/statistics_models.dart';
import 'base_api_service.dart';

/// Service gọi API thống kê tổng hợp trực tiếp từ Backend PostgreSQL
/// (Không giới hạn số lượng đơn hàng, không phát sinh N+1 request trên client)
mixin StatisticsApiService on BaseApiService {
  Future<({Uint8List bytes, String fileName})> downloadStatisticsExport({
    int? year,
    int? compareEndYear,
    String format = 'xlsx',
    String? token,
  }) async {
    final params = <String, String>{
      'format': format,
    };
    if (year != null) params['year'] = '$year';
    if (compareEndYear != null) params['compareEndYear'] = '$compareEndYear';

    final uri = Uri.parse('$baseUrl/statistics/export').replace(
      queryParameters: params,
    );

    final response = await httpGet(
      uri,
      token: token,
      timeout: const Duration(seconds: 60),
    );

    if (response.statusCode != 200) {
      throw Exception('Xuất báo cáo thất bại (HTTP ${response.statusCode})');
    }

    final fileName = _extractExportFileName(
      response.headers['content-disposition'],
      fallbackExtension: format,
      year: year,
    );

    return (bytes: response.bodyBytes, fileName: fileName);
  }

  String _extractExportFileName(
    String? contentDisposition, {
    required String fallbackExtension,
    int? year,
  }) {
    if (contentDisposition != null && contentDisposition.isNotEmpty) {
      final utf8Match = RegExp(
        r"filename\*=UTF-8''([^;]+)",
        caseSensitive: false,
      ).firstMatch(contentDisposition);
      if (utf8Match != null) {
        return Uri.decodeComponent(utf8Match.group(1)!.trim());
      }
      final plainMatch = RegExp(
        r'filename="?([^";]+)"?',
        caseSensitive: false,
      ).firstMatch(contentDisposition);
      if (plainMatch != null) {
        return plainMatch.group(1)!.trim();
      }
    }

    final y = year ?? DateTime.now().year;
    return 'BaoCao_ThongKe_TongHop_$y.$fallbackExtension';
  }
  /// GET /api/statistics/years
  Future<AvailableYearsData> getAvailableStatisticsYears({String? token}) async {
    final data = await _getStatisticsJsonData('/statistics/years', token: token);
    return AvailableYearsData.fromJson(data);
  }

  /// GET /api/statistics/financial?year={year}
  Future<FinancialStatisticsData> getFinancialStatistics({
    int? year,
    String? token,
  }) async {
    final params = <String, String>{};
    if (year != null) params['year'] = '$year';

    final data = await _getStatisticsJsonData(
      '/statistics/financial',
      queryParams: params,
      token: token,
    );
    return FinancialStatisticsData.fromJson(data);
  }

  /// GET /api/statistics/staff-sales?year={year}
  Future<StaffSalesStatisticsData> getStaffSalesStatistics({
    int? year,
    String? token,
  }) async {
    final params = <String, String>{};
    if (year != null) params['year'] = '$year';

    final data = await _getStatisticsJsonData(
      '/statistics/staff-sales',
      queryParams: params,
      token: token,
    );
    return StaffSalesStatisticsData.fromJson(data);
  }

  /// GET /api/statistics/products?year={year}&compareEndYear={compareEndYear}
  Future<ProductStatisticsData> getProductStatistics({
    int? year,
    int? compareEndYear,
    String? token,
  }) async {
    final params = _buildPeriodParams(year: year, compareEndYear: compareEndYear);
    final data = await _getStatisticsJsonData(
      '/statistics/products',
      queryParams: params,
      token: token,
    );
    return ProductStatisticsData.fromJson(data);
  }

  /// GET /api/statistics/categories?year={year}&compareEndYear={compareEndYear}
  Future<CategorySalesStatisticsData> getCategoryStatistics({
    int? year,
    int? compareEndYear,
    String? token,
  }) async {
    final params = _buildPeriodParams(year: year, compareEndYear: compareEndYear);
    final data = await _getStatisticsJsonData(
      '/statistics/categories',
      queryParams: params,
      token: token,
    );
    return CategorySalesStatisticsData.fromJson(data);
  }

  Map<String, String> _buildPeriodParams({int? year, int? compareEndYear}) {
    final params = <String, String>{};
    if (year != null) params['year'] = '$year';
    if (compareEndYear != null) params['compareEndYear'] = '$compareEndYear';
    return params;
  }

  Future<Map<String, dynamic>> _getStatisticsJsonData(
    String path, {
    Map<String, String>? queryParams,
    String? token,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(
      queryParameters: (queryParams == null || queryParams.isEmpty) ? null : queryParams,
    );

    final response = await httpGet(uri, token: token);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = json.decode(utf8.decode(response.bodyBytes));
      final data = decoded is Map<String, dynamic> ? decoded['data'] : null;
      if (data is Map<String, dynamic>) {
        return data;
      }
      throw Exception('Dữ liệu thống kê trả về từ máy chủ không hợp lệ.');
    }

    throw Exception('Không thể tải báo cáo thống kê (HTTP ${response.statusCode}).');
  }
}
