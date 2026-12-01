import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import 'api_client.dart';

/// Solo catálogos publicados. Nunca utiliza tokens ni sesiones administrativas.
class CatalogClient {
  CatalogClient({Dio? dio, String? baseUrl})
      : baseUrl = (baseUrl ?? AppConfig.catalogApiBaseUrl)
            .replaceFirst(RegExp(r'/+$'), ''),
        _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 60),
              headers: {'Cache-Control': 'no-cache'},
            ));

  final String baseUrl;
  final Dio _dio;

  String resolve(String value) =>
      Uri.parse('$baseUrl/').resolve(value).toString();

  Future<dynamic> _get(String path, Map<String, dynamic> query) async {
    try {
      return (await _dio.get<dynamic>(resolve('/api/v1/admin$path'),
              queryParameters: query))
          .data;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<List<Map<String, dynamic>>> games() async {
    final data = await _get('/games-apps/active', {'item_type': 'game'});
    return (data as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> products({String? category}) =>
      _pages('/marketplace/products', {
        'status': 'published',
        if (category != null && category.isNotEmpty) 'category': category,
      });

  Future<List<Map<String, dynamic>>> content() => _pages('/content/feed', {});

  Future<List<Map<String, dynamic>>> caregivers({String? zone, String? specialty, String profession = 'caregiver'}) =>
      _pages('/marketplace/caregivers', {
        'profession': profession,
        'status': 'approved',
        if (zone != null && zone.isNotEmpty) 'zone': zone,
        if (specialty != null && specialty.isNotEmpty) 'specialty': specialty,
      });

  Future<Map<String, dynamic>> caregiver(String id) async {
    final rows = await _pages('/marketplace/caregivers', {'caregiver_id': id, 'status': 'approved'});
    if (rows.isEmpty) {
      throw ApiException(statusCode: 404, code: 'PROFILE_UNAVAILABLE',
        message: 'Este perfil ya no está disponible en el catálogo. Vuelve a la lista y actualízala.');
    }
    return rows.single;
  }

  Future<List<Map<String, dynamic>>> _pages(
      String path, Map<String, dynamic> query) async {
    final result = <Map<String, dynamic>>[];
    for (var page = 1;; page++) {
      final data = Map<String, dynamic>.from(
          await _get(path, {...query, 'page': page, 'page_size': 100}) as Map);
      final items = (data['items'] as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
      result.addAll(items);
      final total = data['total'] as int?;
      final more = data['has_more'] as bool?;
      if (more == false ||
          (total != null && result.length >= total) ||
          (more == null && total == null && items.length < 100)) return result;
    }
  }

  void dispose() => _dio.close();
}

final catalogClientProvider = Provider<CatalogClient>((ref) {
  final client = CatalogClient();
  ref.onDispose(client.dispose);
  return client;
});
