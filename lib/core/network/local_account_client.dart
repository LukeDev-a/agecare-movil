import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'api_client.dart';

/// Recorrido local de cuentas/planes; nunca comparte sesiones administrativas.
class LocalAccountClient {
  LocalAccountClient(this.tokens, {Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 60),
        )),
        baseUrl = (baseUrl ?? AppConfig.catalogApiBaseUrl).replaceFirst(RegExp(r'/+$'), '');

  final TokenStorage tokens;
  final Dio _dio;
  final String baseUrl;

  Future<Map<String,dynamic>> support(String path,{Map<String,dynamic>? body}) =>
    call(path,body:body,supportRoute:true);

  Future<Map<String, dynamic>> call(String path,
      {Map<String, dynamic>? body, bool public = false, String? method, bool supportRoute=false}) async {
    try {
      final token = public ? null : await tokens.accessToken;
      final response = await _dio.request<dynamic>(
        '$baseUrl/api/v1/${supportRoute?'admin/support':'app-preview'}$path',
        data: body,
        options: Options(method: method ?? (body == null ? 'GET' : 'POST'), headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        }),
      );
      return response.data == null || response.data == ''
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (error) {
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        throw ApiException(statusCode: 0, code: 'LOCAL_API_UNAVAILABLE',
          message: 'No pudimos completar la solicitud con la API local. Comprueba que esté encendida y autorice esta app; luego intenta de nuevo.');
      }
      throw ApiException.fromDio(error);
    }
  }

  void dispose() => _dio.close();
}

final localAccountClientProvider = Provider<LocalAccountClient>((ref) {
  final client = LocalAccountClient(ref.watch(tokenStorageProvider));
  ref.onDispose(client.dispose);
  return client;
});
