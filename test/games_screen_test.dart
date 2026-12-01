import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agecare_app/core/network/catalog_client.dart';
import 'package:agecare_app/features/games/presentation/games_screen.dart';

class ChangingCatalog extends CatalogClient {
  ChangingCatalog() : super(baseUrl: 'https://example.com');
  var items = <Map<String, dynamic>>[
    {
      'id': 'memoria',
      'title': 'Memoria de colores',
      'description': 'Encuentra las parejas.',
      'target_url': 'https://example.com/juego'
    },
  ];
  @override
  Future<List<Map<String, dynamic>>> games() async => List.of(items);
}

void main() {
  testWidgets(
      'actualizar retira el juego desactivado y permite consultar una lista vacía',
      (tester) async {
    final client = ChangingCatalog();
    await tester.pumpWidget(ProviderScope(overrides: [
      catalogClientProvider.overrideWithValue(client),
    ], child: const MaterialApp(home: GamesScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Memoria de colores'), findsOneWidget);
    expect(find.text('Jugar'), findsOneWidget);
    client.items = [];
    await tester.tap(find.byTooltip('Actualizar juegos'));
    await tester.pumpAndSettle();
    expect(find.text('Memoria de colores'), findsNothing);
    expect(find.text('No hay juegos disponibles.'), findsOneWidget);
    expect(find.text('Actualizar'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    client.dispose();
  });
}
