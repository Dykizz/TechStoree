/// Tiện ích phân tích và chuẩn hóa chuỗi số tiền.
class AmountHelper {
  AmountHelper._();

  /// Chuyển đổi chuỗi số tiền đã định dạng (VD: "1,000,000") thành double.
  static double? parseAmount(String text) {
    final clean = text.replaceAll(RegExp(r'[^0-9]'), '').trim();
    return clean.isNotEmpty ? double.tryParse(clean) : null;
  }
}
