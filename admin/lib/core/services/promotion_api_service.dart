import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/order_promotion.dart';
import '../models/promotion.dart';
import '../models/promotion_campaign.dart';
import 'base_api_service.dart';

/// Service gọi API 2 cấp: Đợt khuyến mãi (Main) + KM Sản phẩm + KM Hóa đơn.
mixin PromotionApiService on BaseApiService {
  // ── 1. ĐỢT KHUYẾN MÃI (CAMPAIGNS - MAIN) ───────────────────────────────

  Future<List<PromotionCampaign>> getPromotionCampaigns({
    String? token,
    String? status,
    bool? isActive,
    String? search,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (status != null && status.isNotEmpty && status != 'Tất cả') {
        queryParams['status'] = status;
      }
      if (isActive != null) {
        queryParams['isActive'] = isActive.toString();
      }
      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }

      final uri = Uri.parse('$baseUrl/promotion-campaigns')
          .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
      final response = await httpGet(uri, token: token);

      if (response.statusCode == 401 || response.statusCode == 403) {
        return <PromotionCampaign>[];
      }

      final data = parseApiResponse(response);
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(PromotionCampaign.fromJson)
            .toList();
      }
    } catch (e) {
      if (kDebugMode) print('API Error getPromotionCampaigns: $e');
    }
    return <PromotionCampaign>[];
  }

  Future<PromotionCampaign?> getPromotionCampaignById(
    int id, {
    String? token,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/promotion-campaigns/$id');
      final response = await httpGet(uri, token: token);
      final data = parseApiResponse(response);
      if (data is Map<String, dynamic>) {
        return PromotionCampaign.fromJson(data);
      }
    } catch (e) {
      if (kDebugMode) print('API Error getPromotionCampaignById: $e');
    }
    return null;
  }

  Future<ApiResult> createPromotionCampaign(
    PromotionCampaign campaign, {
    String? token,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/promotion-campaigns');
      final response = await httpPost(
        uri,
        token: token,
        body: jsonEncode(campaign.toUpsertJson()),
      );
      if (response.statusCode == 201 || response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        notifyListeners();
        return ApiResult(
          success: true,
          message: body['message'] ?? 'Tạo đợt khuyến mãi thành công.',
          data: body['data'] != null
              ? PromotionCampaign.fromJson(body['data'])
              : null,
        );
      }
      return ApiResult(success: false, message: extractErrorMessage(response));
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Lỗi kết nối khi tạo đợt khuyến mãi: $e',
      );
    }
  }

  Future<ApiResult> updatePromotionCampaign(
    int id,
    PromotionCampaign campaign, {
    String? token,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/promotion-campaigns/$id');
      final response = await httpPut(
        uri,
        token: token,
        body: jsonEncode(campaign.toUpsertJson()),
      );
      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        notifyListeners();
        return ApiResult(
          success: true,
          message: body['message'] ?? 'Cập nhật đợt khuyến mãi thành công.',
          data: body['data'] != null
              ? PromotionCampaign.fromJson(body['data'])
              : null,
        );
      }
      return ApiResult(success: false, message: extractErrorMessage(response));
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Lỗi kết nối khi cập nhật đợt khuyến mãi: $e',
      );
    }
  }

  Future<ApiResult> togglePromotionCampaignActive(
    int id, {
    String? token,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/promotion-campaigns/$id/toggle-active');
      final response = await httpPatch(uri, token: token);
      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        notifyListeners();
        return ApiResult(
          success: true,
          message: body['message'] ?? 'Cập nhật trạng thái đợt khuyến mãi thành công.',
        );
      }
      return ApiResult(success: false, message: extractErrorMessage(response));
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Lỗi kết nối khi cập nhật trạng thái: $e',
      );
    }
  }

  Future<ApiResult> deletePromotionCampaign(
    int id, {
    String? token,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/promotion-campaigns/$id');
      final response = await httpDelete(uri, token: token);
      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        notifyListeners();
        return ApiResult(
          success: true,
          message: body['message'] ?? 'Xóa đợt khuyến mãi thành công.',
        );
      }
      return ApiResult(success: false, message: extractErrorMessage(response));
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Lỗi kết nối khi xóa đợt khuyến mãi: $e',
      );
    }
  }

  // ── 2. KHUYẾN MÃI SẢN PHẨM (PRODUCT PROMOTIONS) ─────────────────────────

  Future<List<Promotion>> getPromotions({
    String? token,
    int? campaignId,
    String? status,
    bool? isActive,
    String? search,
  }) {
    return _fetchPromotions(
      path: '$baseUrl/product-promotions',
      token: token,
      campaignId: campaignId,
      status: status,
      isActive: isActive,
      search: search,
      logLabel: 'getPromotions',
    );
  }

  Future<List<Promotion>> getAdminPromotions({
    String? token,
    int? campaignId,
    String? status,
    bool? isActive,
    String? search,
  }) {
    return _fetchPromotions(
      path: '$baseUrl/product-promotions/admin',
      token: token,
      campaignId: campaignId,
      status: status,
      isActive: isActive,
      search: search,
      logLabel: 'getAdminPromotions',
    );
  }

  Future<List<Promotion>> _fetchPromotions({
    required String path,
    String? token,
    int? campaignId,
    String? status,
    bool? isActive,
    String? search,
    required String logLabel,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (campaignId != null && campaignId > 0) {
        queryParams['campaignId'] = campaignId.toString();
      }
      if (status != null && status.isNotEmpty && status != 'Tất cả') {
        queryParams['status'] = status;
      }
      if (isActive != null) {
        queryParams['isActive'] = isActive.toString();
      }
      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }

      final uri = Uri.parse(path)
          .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
      final response = await httpGet(uri, token: token);

      if (response.statusCode == 401 || response.statusCode == 403) {
        return <Promotion>[];
      }

      final data = parseApiResponse(response);
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(Promotion.fromJson)
            .toList();
      }
    } catch (e) {
      if (kDebugMode) print('API Error $logLabel: $e');
    }
    return <Promotion>[];
  }

  Future<Promotion?> getPromotionById(int id, {String? token}) async {
    try {
      final uri = Uri.parse('$baseUrl/product-promotions/$id');
      final response = await httpGet(uri, token: token);

      final data = parseApiResponse(response);
      if (data is Map<String, dynamic>) {
        return Promotion.fromJson(data);
      }
    } catch (e) {
      if (kDebugMode) print('API Error getPromotionById: $e');
    }
    return null;
  }

  Future<ApiResult> createPromotion(Promotion promo, {String? token}) async {
    try {
      final uri = Uri.parse('$baseUrl/product-promotions');
      final response = await httpPost(
        uri,
        token: token,
        body: jsonEncode(promo.toUpsertJson()),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        notifyListeners();
        return ApiResult(
          success: true,
          message: body['message'] ?? 'Tạo khuyến mãi sản phẩm thành công.',
          data: body['data'] != null ? Promotion.fromJson(body['data']) : null,
        );
      }
      return ApiResult(success: false, message: extractErrorMessage(response));
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Lỗi kết nối khi tạo khuyến mãi: $e',
      );
    }
  }

  Future<ApiResult> updatePromotion(
    int id,
    Promotion promo, {
    String? token,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/product-promotions/$id');
      final response = await httpPut(
        uri,
        token: token,
        body: jsonEncode(promo.toUpsertJson()),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        notifyListeners();
        return ApiResult(
          success: true,
          message: body['message'] ?? 'Cập nhật khuyến mãi sản phẩm thành công.',
          data: body['data'] != null ? Promotion.fromJson(body['data']) : null,
        );
      }
      return ApiResult(success: false, message: extractErrorMessage(response));
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Lỗi kết nối khi cập nhật khuyến mãi: $e',
      );
    }
  }

  Future<ApiResult> deletePromotion(int id, {String? token}) async {
    try {
      final uri = Uri.parse('$baseUrl/product-promotions/$id');
      final response = await httpDelete(uri, token: token);

      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        notifyListeners();
        return ApiResult(
          success: true,
          message: body['message'] ?? 'Xóa khuyến mãi sản phẩm thành công.',
        );
      }
      return ApiResult(success: false, message: extractErrorMessage(response));
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Lỗi kết nối khi xóa khuyến mãi: $e',
      );
    }
  }

  Future<ApiResult> togglePromotionActive(int id, {String? token}) async {
    try {
      final uri = Uri.parse('$baseUrl/product-promotions/$id/toggle-active');
      final response = await httpPatch(uri, token: token);

      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        notifyListeners();
        return ApiResult(
          success: true,
          message: body['message'] ?? 'Cập nhật trạng thái khuyến mãi thành công.',
        );
      }
      return ApiResult(success: false, message: extractErrorMessage(response));
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Lỗi kết nối khi cập nhật trạng thái: $e',
      );
    }
  }

  // ── 3. KHUYẾN MÃI HÓA ĐƠN (ORDER PROMOTIONS) ───────────────────────────

  Future<List<OrderPromotion>> getOrderPromotions({
    String? token,
    int? campaignId,
    String? status,
    bool? isActive,
    String? search,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (campaignId != null && campaignId > 0) {
        queryParams['campaignId'] = campaignId.toString();
      }
      if (status != null && status.isNotEmpty && status != 'Tất cả') {
        queryParams['status'] = status;
      }
      if (isActive != null) {
        queryParams['isActive'] = isActive.toString();
      }
      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }

      final uri = Uri.parse('$baseUrl/order-promotions')
          .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
      final response = await httpGet(uri, token: token);

      if (response.statusCode == 401 || response.statusCode == 403) {
        return <OrderPromotion>[];
      }

      final data = parseApiResponse(response);
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(OrderPromotion.fromJson)
            .toList();
      }
    } catch (e) {
      if (kDebugMode) print('API Error getOrderPromotions: $e');
    }
    return <OrderPromotion>[];
  }

  Future<OrderPromotion?> getOrderPromotionById(int id, {String? token}) async {
    try {
      final uri = Uri.parse('$baseUrl/order-promotions/$id');
      final response = await httpGet(uri, token: token);
      final data = parseApiResponse(response);
      if (data is Map<String, dynamic>) {
        return OrderPromotion.fromJson(data);
      }
    } catch (e) {
      if (kDebugMode) print('API Error getOrderPromotionById: $e');
    }
    return null;
  }

  Future<ApiResult> createOrderPromotion(
    OrderPromotion promo, {
    String? token,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/order-promotions');
      final response = await httpPost(
        uri,
        token: token,
        body: jsonEncode(promo.toUpsertJson()),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        notifyListeners();
        return ApiResult(
          success: true,
          message: body['message'] ?? 'Tạo khuyến mãi hóa đơn thành công.',
          data: body['data'] != null
              ? OrderPromotion.fromJson(body['data'])
              : null,
        );
      }
      return ApiResult(success: false, message: extractErrorMessage(response));
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Lỗi kết nối khi tạo khuyến mãi hóa đơn: $e',
      );
    }
  }

  Future<ApiResult> updateOrderPromotion(
    int id,
    OrderPromotion promo, {
    String? token,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/order-promotions/$id');
      final response = await httpPut(
        uri,
        token: token,
        body: jsonEncode(promo.toUpsertJson()),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        notifyListeners();
        return ApiResult(
          success: true,
          message: body['message'] ?? 'Cập nhật khuyến mãi hóa đơn thành công.',
          data: body['data'] != null
              ? OrderPromotion.fromJson(body['data'])
              : null,
        );
      }
      return ApiResult(success: false, message: extractErrorMessage(response));
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Lỗi kết nối khi cập nhật khuyến mãi hóa đơn: $e',
      );
    }
  }

  Future<ApiResult> toggleOrderPromotionActive(
    int id, {
    String? token,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/order-promotions/$id/toggle-active');
      final response = await httpPatch(uri, token: token);

      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        notifyListeners();
        return ApiResult(
          success: true,
          message: body['message'] ?? 'Cập nhật trạng thái khuyến mãi hóa đơn thành công.',
        );
      }
      return ApiResult(success: false, message: extractErrorMessage(response));
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Lỗi kết nối khi cập nhật trạng thái: $e',
      );
    }
  }

  Future<ApiResult> deleteOrderPromotion(int id, {String? token}) async {
    try {
      final uri = Uri.parse('$baseUrl/order-promotions/$id');
      final response = await httpDelete(uri, token: token);

      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        notifyListeners();
        return ApiResult(
          success: true,
          message: body['message'] ?? 'Xóa khuyến mãi hóa đơn thành công.',
        );
      }
      return ApiResult(success: false, message: extractErrorMessage(response));
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Lỗi kết nối khi xóa khuyến mãi hóa đơn: $e',
      );
    }
  }
}
