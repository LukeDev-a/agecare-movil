import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agecare_app/core/network/catalog_client.dart';
import 'package:agecare_app/features/marketplace/domain/models.dart';
import 'package:agecare_app/features/elder/domain/models.dart';

class CatalogAdapter implements HttpClientAdapter {
  CatalogAdapter(this.respond);
  final Object Function(RequestOptions) respond;
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? stream,
      Future<void>? cancelFuture) async {
    requests.add(options);
    return ResponseBody.fromString(jsonEncode(respond(options)), 200, headers: {
      Headers.contentTypeHeader: ['application/json']
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('cuidadoras consulta aprobadas y detalle revalida sin sesión admin', () async {
    final adapter = CatalogAdapter((request) => {
      'items': [{'caregiver_id':'perfil','name':'Ana','zone':'Ñuñoa'}], 'total':1,
    });
    final client = CatalogClient(dio:Dio()..httpClientAdapter=adapter,baseUrl:'https://api.example.com');
    expect((await client.caregivers(zone:'Ñuñoa',specialty:'Movilidad')).single['name'],'Ana');
    expect((await client.caregiver('perfil'))['caregiver_id'],'perfil');
    expect(adapter.requests.first.queryParameters['zone'],'Ñuñoa');
    expect(adapter.requests.first.queryParameters['specialty'],'Movilidad');
    expect(adapter.requests.last.queryParameters['caregiver_id'],'perfil');
    expect(adapter.requests.every((r)=>r.queryParameters['status']=='approved'),isTrue);
    expect(adapter.requests.every((r)=>!r.headers.keys.any((k)=>k.toLowerCase()=='authorization')),isTrue);
    client.dispose();
  });

  test('perfil suspendido no reutiliza datos de ejemplo', () async {
    final client = CatalogClient(dio:Dio()..httpClientAdapter=CatalogAdapter((_)=>{'items':[],'total':0}),baseUrl:'https://api.example.com');
    await expectLater(client.caregiver('suspendida'),throwsA(predicate((e)=>e.toString().contains('PROFILE_UNAVAILABLE'))));
    client.dispose();
  });
  test('usa las rutas existentes sin enviar autorización administrativa',
      () async {
    final adapter = CatalogAdapter((request) => []);
    final client = CatalogClient(
        dio: Dio()..httpClientAdapter = adapter,
        baseUrl: 'https://api.example.com/');
    await client.games();
    final request = adapter.requests.single;
    expect(request.uri.path, '/api/v1/admin/games-apps/active');
    expect(request.queryParameters['item_type'], 'game');
    expect(request.headers.keys.map((key) => key.toLowerCase()),
        isNot(contains('authorization')));
    expect(client.resolve('/static/juegos/memoria/index.html'),
        'https://api.example.com/static/juegos/memoria/index.html');
    client.dispose();
  });

  test('recorre todas las páginas de productos publicados', () async {
    final adapter = CatalogAdapter((request) => {
          'items': [
            {'id': request.queryParameters['page'].toString()}
          ],
          'total': 2,
        });
    final client = CatalogClient(
        dio: Dio()..httpClientAdapter = adapter,
        baseUrl: 'https://api.example.com');
    expect((await client.products()).map((row) => row['id']), ['1', '2']);
    expect(
        adapter.requests
            .every((r) => r.queryParameters['status'] == 'published'),
        isTrue);
    expect(
        adapter.requests
            .every((r) => r.uri.path == '/api/v1/admin/marketplace/products'),
        isTrue);
    client.dispose();
  });

  test('no termina el feed por una página vacía con más resultados', () async {
    final adapter =
        CatalogAdapter((request) => request.queryParameters['page'] == 1
            ? {'items': [], 'has_more': true}
            : {
                'items': [
                  {'id': 'noticia'}
                ],
                'has_more': false
              });
    final client = CatalogClient(
        dio: Dio()..httpClientAdapter = adapter,
        baseUrl: 'https://api.example.com');
    expect((await client.content()).single['id'], 'noticia');
    expect(adapter.requests.length, 2);
    client.dispose();
  });

  test('conserva precio ausente y cero como datos distintos', () {
    Map<String, dynamic> product(Object? price) => {
          'id': 'producto',
          'name': 'Bastón de apoyo',
          'price_clp': price,
          'external_url': 'https://example.com/baston',
        };
    expect(MarketProduct.fromJson(product(null)).price, isNull);
    expect(MarketProduct.fromJson(product(0)).price, 0);
    expect(MarketProduct.fromJson(product(2000)).price, 2000);
    expect(MarketProduct.fromJson(product(0)).externalUrl,
        'https://example.com/baston');
  });

  test('la noticia sin audio sigue disponible para leer', () {
    final item = ContentItem.fromJson({
      'id': 'noticia',
      'type': 'news',
      'title': 'Noticia publicada',
      'body': 'Texto aprobado',
      'audio_url': null,
      'attribution': 'Autor',
      'source_url': 'https://example.com/noticia',
      'license_url': 'https://creativecommons.org/licenses/by-sa/4.0/',
      'changes': 'Texto adaptado'
    });
    expect(item.audioUrl, isNull);
    expect(item.body, 'Texto aprobado');
    expect(item.attribution, 'Autor');
    expect(item.changes, 'Texto adaptado');
  });
}
