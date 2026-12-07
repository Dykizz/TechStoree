import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import 'base_api_service.dart';

/// Kết quả tải ảnh lên Cloudinary (gồm URL bảo mật hoặc thông báo lỗi rõ ràng).
class CloudinaryUploadResult {
  final String? url;
  final String? errorMessage;

  const CloudinaryUploadResult({this.url, this.errorMessage});

  bool get isSuccess => url != null && url!.isNotEmpty;
}

class CloudinaryService {
  static const int maxImageBytes = 5 * 1024 * 1024; // 5 MB
  static const Set<String> allowedExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'avif',
  };

  static const String productsFolder = 'techstore/products';
  static const String variantsFolder = 'techstore/variants';

  /// Đọc cấu hình Cloudinary từ biến môi trường (Build-time --dart-define hoặc OS Environment Variables).
  /// Tuyệt đối KHÔNG hardcode API Key / Secret trong mã nguồn.
  static String get _cloudName {
    const fromDef = String.fromEnvironment('CLOUDINARY_CLOUD_NAME');
    if (fromDef.isNotEmpty) return fromDef;
    if (!kIsWeb) {
      return Platform.environment['CLOUDINARY_CLOUD_NAME'] ??
          Platform.environment['CLOUDINARY__CLOUDNAME'] ??
          '';
    }
    return '';
  }

  static String get _apiKey {
    const fromDef = String.fromEnvironment('CLOUDINARY_API_KEY');
    if (fromDef.isNotEmpty) return fromDef;
    if (!kIsWeb) {
      return Platform.environment['CLOUDINARY_API_KEY'] ??
          Platform.environment['CLOUDINARY__APIKEY'] ??
          '';
    }
    return '';
  }

  static String get _apiSecret {
    const fromDef = String.fromEnvironment('CLOUDINARY_API_SECRET');
    if (fromDef.isNotEmpty) return fromDef;
    if (!kIsWeb) {
      return Platform.environment['CLOUDINARY_API_SECRET'] ??
          Platform.environment['CLOUDINARY__APISECRET'] ??
          '';
    }
    return '';
  }

  /// Kiểm tra định dạng và dung lượng file ảnh trước khi upload.
  static String? validateImage({
    required Uint8List bytes,
    required String fileName,
  }) {
    if (bytes.isEmpty) {
      return 'File ảnh trống hoặc không đọc được dữ liệu.';
    }
    if (bytes.lengthInBytes > maxImageBytes) {
      final sizeMb = (bytes.lengthInBytes / (1024 * 1024)).toStringAsFixed(1);
      return 'Ảnh quá lớn ($sizeMb MB). Vui lòng chọn ảnh có dung lượng tối đa 5 MB.';
    }
    final dotIdx = fileName.lastIndexOf('.');
    if (dotIdx != -1 && dotIdx < fileName.length - 1) {
      final ext = fileName.substring(dotIdx + 1).toLowerCase();
      if (!allowedExtensions.contains(ext)) {
        return 'Định dạng .$ext không được hỗ trợ. Vui lòng chọn JPG, PNG, WEBP hoặc GIF.';
      }
    }
    return null;
  }

  /// Tải ảnh lên Cloudinary kèm kiểm tra hợp lệ và thông báo lỗi chi tiết.
  static Future<CloudinaryUploadResult> uploadImage({
    required Uint8List bytes,
    required String fileName,
    String? backendBaseUrl,
    String? token,
    String folder = 'techstore',
  }) async {
    final validationError = validateImage(bytes: bytes, fileName: fileName);
    if (validationError != null) {
      return CloudinaryUploadResult(errorMessage: validationError);
    }

    final effectiveToken =
        (token != null && token.isNotEmpty) ? token : BaseApiService.ramAccessToken;

    String? backendError;
    if (backendBaseUrl != null && backendBaseUrl.isNotEmpty) {
      final backendResult = await _uploadViaBackendSignature(
        bytes: bytes,
        fileName: fileName,
        backendBaseUrl: backendBaseUrl,
        token: effectiveToken,
        folder: folder,
      );
      if (backendResult.isSuccess) return backendResult;
      backendError = backendResult.errorMessage;
    }

    // Fallback dùng biến môi trường (nếu có)
    final cloudName = _cloudName;
    final apiKey = _apiKey;
    final apiSecret = _apiSecret;

    if (cloudName.isEmpty || apiKey.isEmpty || apiSecret.isEmpty) {
      return CloudinaryUploadResult(
        errorMessage: backendError ??
            'Không thể lấy chữ ký tải ảnh từ máy chủ. Vui lòng kiểm tra kết nối API hoặc đăng nhập lại.',
      );
    }

    try {
      final timestamp = (DateTime.now().millisecondsSinceEpoch ~/ 1000).toString();
      final stringToSign = 'folder=$folder&timestamp=$timestamp$apiSecret';
      final signature = sha1.convert(utf8.encode(stringToSign)).toString();
      final uploadUrl = 'https://api.cloudinary.com/v1_1/$cloudName/auto/upload';

      final req = http.MultipartRequest('POST', Uri.parse(uploadUrl))
        ..fields['api_key'] = apiKey
        ..fields['timestamp'] = timestamp
        ..fields['signature'] = signature
        ..fields['folder'] = folder
        ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));

      final streamedRes = await req.send().timeout(const Duration(seconds: 30));
      final res = await http.Response.fromStream(streamedRes);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final jsonRes = jsonDecode(utf8.decode(res.bodyBytes));
        if (jsonRes['secure_url'] != null) {
          return CloudinaryUploadResult(url: jsonRes['secure_url'].toString());
        }
      }
      debugPrint('Cloudinary Upload Failed HTTP ${res.statusCode}: ${res.body}');
      return CloudinaryUploadResult(
        errorMessage: 'Tải ảnh lên Cloudinary thất bại (HTTP ${res.statusCode}).',
      );
    } catch (e) {
      debugPrint('Lỗi kết nối upload Cloudinary: $e');
      return CloudinaryUploadResult(
        errorMessage: 'Lỗi kết nối khi tải ảnh lên Cloudinary: $e',
      );
    }
  }

  /// Giữ tương thích ngược: trả về `String?` (URL ảnh sau khi tải lên thành công).
  static Future<String?> uploadImageBytes({
    required Uint8List bytes,
    required String fileName,
    String? backendBaseUrl,
    String? token,
    String folder = 'techstore',
  }) async {
    final result = await uploadImage(
      bytes: bytes,
      fileName: fileName,
      backendBaseUrl: backendBaseUrl,
      token: token,
      folder: folder,
    );
    return result.url;
  }

  static Future<CloudinaryUploadResult> _uploadViaBackendSignature({
    required Uint8List bytes,
    required String fileName,
    required String backendBaseUrl,
    String? token,
    required String folder,
  }) async {
    try {
      var cleanBaseUrl = backendBaseUrl.replaceAll(RegExp(r'/+$'), '');
      if (!cleanBaseUrl.endsWith('/api')) {
        cleanBaseUrl = '$cleanBaseUrl/api';
      }

      final headers = <String, String>{
        'Content-Type': 'application/json',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      Uri sigUri = Uri.parse('$cleanBaseUrl/Media/signature');
      var sigResponse = await http
          .post(
            sigUri,
            headers: headers,
            body: jsonEncode({'folder': folder}),
          )
          .timeout(const Duration(seconds: 10));

      if (sigResponse.statusCode == 404) {
        sigUri = Uri.parse('$cleanBaseUrl/media/signature');
        sigResponse = await http
            .post(
              sigUri,
              headers: headers,
              body: jsonEncode({'folder': folder}),
            )
            .timeout(const Duration(seconds: 10));
      }

      if (sigResponse.statusCode == 200) {
        final sigData = jsonDecode(utf8.decode(sigResponse.bodyBytes));
        if (sigData['success'] == true && sigData['data'] != null) {
          final d = sigData['data'];
          final String uploadUrl = d['uploadUrl'] ?? '';
          final String signature = d['signature'] ?? '';
          final String timestamp = d['timestamp']?.toString() ?? '';
          final String apiKey = d['apiKey'] ?? '';
          final String targetFolder = d['folder'] ?? folder;

          if (uploadUrl.isNotEmpty && signature.isNotEmpty && apiKey.isNotEmpty) {
            final req = http.MultipartRequest('POST', Uri.parse(uploadUrl))
              ..fields['api_key'] = apiKey
              ..fields['timestamp'] = timestamp
              ..fields['signature'] = signature
              ..fields['folder'] = targetFolder
              ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));

            final streamedRes = await req.send().timeout(const Duration(seconds: 30));
            final res = await http.Response.fromStream(streamedRes);

            if (res.statusCode >= 200 && res.statusCode < 300) {
              final jsonRes = jsonDecode(utf8.decode(res.bodyBytes));
              if (jsonRes['secure_url'] != null) {
                return CloudinaryUploadResult(url: jsonRes['secure_url'].toString());
              }
            }
            debugPrint('Cloudinary Upload Failed HTTP ${res.statusCode}: ${res.body}');
            return CloudinaryUploadResult(
              errorMessage: 'Cloudinary từ chối tệp ảnh (HTTP ${res.statusCode}).',
            );
          }
        }
      } else {
        debugPrint('Backend signature status ${sigResponse.statusCode}: ${sigResponse.body}');
        if (sigResponse.statusCode == 401) {
          return const CloudinaryUploadResult(
            errorMessage: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại để tải ảnh.',
          );
        }
        return CloudinaryUploadResult(
          errorMessage: 'Máy chủ không cấp được chữ ký tải ảnh (HTTP ${sigResponse.statusCode}).',
        );
      }
    } catch (e) {
      debugPrint('Backend signature error: $e');
      return CloudinaryUploadResult(
        errorMessage: 'Không thể kết nối máy chủ tải ảnh: $e',
      );
    }
    return const CloudinaryUploadResult(
      errorMessage: 'Không thể tải ảnh lên. Vui lòng thử lại.',
    );
  }
}
