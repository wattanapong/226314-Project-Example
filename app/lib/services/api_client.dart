import 'package:dio/dio.dart';

import '../config.dart';
import '../data/app_exception.dart';
import '../data/local_db.dart';
import 'token_storage.dart';

/// ตัวเรียก REST API กลางของแอป (dio)
/// - แนบ `Authorization: Bearer <token>` ให้ทุก request อัตโนมัติ (Interceptor)
/// - แปลงทุก error เป็น AppException ที่มีข้อความภาษาไทยพร้อมแสดง
class ApiClient {
  ApiClient({String baseUrl = apiBaseUrl, TokenStorage? tokens, this.onUnauthorized})
      : tokens = tokens ?? TokenStorage(),
        dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
          contentType: Headers.jsonContentType,
        )) {
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await this.tokens.read();
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
    ));
  }

  final Dio dio;
  final TokenStorage tokens;

  /// เรียกเมื่อ server ตอบ 401 (token หมดอายุ) → AuthState สั่ง logout
  void Function()? onUnauthorized;

  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => dio.get(path, queryParameters: _clean(query)));

  Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? data]) =>
      _send(() => dio.post(path, data: data));

  Future<Map<String, dynamic>> put(String path, [Map<String, dynamic>? data]) =>
      _send(() => dio.put(path, data: data));

  Future<Map<String, dynamic>> delete(String path, [Map<String, dynamic>? data]) =>
      _send(() => dio.delete(path, data: data));

  /// ตัดค่า null/ว่างออกจาก query string
  Map<String, dynamic>? _clean(Map<String, dynamic>? q) =>
      q == null ? null : (Map.of(q)..removeWhere((_, v) => v == null || (v is String && v.isEmpty)));

  Future<Map<String, dynamic>> _send(Future<Response<dynamic>> Function() request) async {
    try {
      final res = await request();
      LocalDb.offline.value = false; // ต่อ server ได้
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw _toAppException(e);
    }
  }

  AppException _toAppException(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    // ไม่มี response เลย = ออฟไลน์/ต่อ server ไม่ได้
    LocalDb.offline.value = e.response == null;
    if (status == 401) onUnauthorized?.call();
    if (data is Map && data['message'] != null) {
      return AppException(data['message'].toString(), statusCode: status);
    }
    final message = switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout =>
        'เชื่อมต่อ server นานเกินไป กรุณาลองใหม่',
      DioExceptionType.connectionError => 'ไม่มีอินเทอร์เน็ต หรือเชื่อมต่อ server ไม่ได้',
      _ => 'เกิดข้อผิดพลาด (HTTP ${status ?? '-'})',
    };
    return AppException(message, statusCode: status);
  }
}
