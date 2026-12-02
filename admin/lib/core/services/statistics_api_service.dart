import 'dart:convert';
import '../../features/statistics/models/statistics_models.dart';
import 'base_api_service.dart';

/// Service gọi API thống kê tổng hợp trực tiếp từ Backend PostgreSQL
/// (Không giới hạn số lượng đơn hàng, không phát sinh N+1 request trên client)
mixin StatisticsApiService on BaseApiService {
  /// GET /api/statistics/overview?year={year}&compareEndYear={compareEndYear}
  Future<StatisticsOverviewData> getStatisticsOverview({
    int? year,
    int? compareEndYear,
    String? token,
  }) async {
    final queryParams = <String, String>{};
    if (year != null) {
      queryParams['year'] = year.toString();
    }
    if (compareEndYear != null) {
      queryParams['compareEndYear'] = compareEndYear.toString();
    }

    final uri = Uri.parse('$baseUrl/statistics/overview').replace(
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );

    final response = await httpGet(uri, token: token);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = json.decode(utf8.decode(response.bodyBytes));
      final data = decoded is Map<String, dynamic> ? decoded['data'] : null;
      if (data is Map<String, dynamic>) {
        return StatisticsOverviewData.fromJson(data);
      }
      throw Exception('Dữ liệu thống kê trả về từ máy chủ không hợp lệ.');
    }

    throw Exception('Không thể tải báo cáo thống kê (HTTP ${response.statusCode}).');
  }
}
