import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agecare_app/core/storage/tab_storage.dart';
import 'package:agecare_app/core/storage/token_storage.dart';
import 'package:agecare_app/core/network/api_client.dart';
import 'package:agecare_app/core/network/live_updates.dart';
import 'package:agecare_app/core/network/catalog_client.dart';
import 'package:agecare_app/features/auth/data/auth_repository.dart';
import 'package:agecare_app/features/auth/domain/models.dart';
import 'package:agecare_app/features/auth/application/auth_controller.dart';
import 'package:agecare_app/features/games/presentation/games_screen.dart';
import 'games_screen_test.dart' show ChangingCatalog;
import 'local_accounts_test.dart' show LocalAdapter;
import 'support_integration_test.dart' as support;
import 'package:agecare_app/features/support/presentation/support_screen.dart';
import 'package:dio/dio.dart';
import 'package:agecare_app/core/network/local_account_client.dart';

class RestoringRepository extends AuthRepository {
  RestoringRepository(this.tokens);
  final TokenStorage tokens;
  ApiException? error;
  @override
  Future<User> me() async {
    if (error != null) throw error!;
    final first = await tokens.accessToken == 'account-one';
    return User(
        userId: first ? 'user-one' : 'user-two',
        fullName: first ? 'Elena Torres' : 'Ana González',
        email: 'test@example.com');
  }

  @override
  Future<void> logout(String refreshToken) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
      'recargar conserva dos cuentas independientes y cerrar una no afecta a la otra',
      (tester) async {
    final tabOne = TabStorage(), tabTwo = TabStorage();
    await TokenStorage(tabStorage: tabOne, tabScoped: true)
        .save(access: 'account-one', refresh: 'local-session');
    await TokenStorage(tabStorage: tabTwo, tabScoped: true)
        .save(access: 'account-two', refresh: 'local-session');
    // Una recarga crea objetos nuevos, pero conserva el almacén de esa pestaña.
    final one = TokenStorage(tabStorage: tabOne, tabScoped: true);
    final two = TokenStorage(tabStorage: tabTwo, tabScoped: true);
    final c1 = ProviderContainer(overrides: [
      tokenStorageProvider.overrideWithValue(one),
      authRepositoryProvider.overrideWithValue(RestoringRepository(one))
    ]);
    final c2 = ProviderContainer(overrides: [
      tokenStorageProvider.overrideWithValue(two),
      authRepositoryProvider.overrideWithValue(RestoringRepository(two))
    ]);
    addTearDown(c1.dispose);
    addTearDown(c2.dispose);
    c1.read(authControllerProvider);
    c2.read(authControllerProvider);
    await tester.pump();
    expect((c1.read(authControllerProvider) as Authenticated).user.userId,
        'user-one');
    expect((c2.read(authControllerProvider) as Authenticated).user.userId,
        'user-two');
    await c1.read(authControllerProvider.notifier).logout();
    expect(await one.hasSession, false);
    expect(await two.accessToken, 'account-two');
    expect(c2.read(authControllerProvider), isA<Authenticated>());
    // Las peticiones posteriores de la segunda ventana conservan su identidad.
    final adapter = LocalAdapter((request) => {'ok': true});
    final client =
        LocalAccountClient(two, dio: Dio()..httpClientAdapter = adapter);
    addTearDown(client.dispose);
    await tester.runAsync(() => client.call('/me'));
    expect(
        adapter.requests.single.headers['Authorization'], 'Bearer account-two');
  });

  testWidgets(
      'un fallo de red al restaurar conserva el acceso y permite reintentar; un 401 lo borra',
      (tester) async {
    final storage = TokenStorage(tabStorage: TabStorage(), tabScoped: true);
    await storage.save(access: 'account-one', refresh: 'local-session');
    final repository = RestoringRepository(storage)
      ..error = ApiException(
          statusCode: 0, code: 'NETWORK_ERROR', message: 'Sin conexión');
    final container = ProviderContainer(overrides: [
      tokenStorageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(repository)
    ]);
    addTearDown(container.dispose);
    container.read(authControllerProvider);
    await tester.pump();
    expect(container.read(authControllerProvider), isA<AuthRestoreFailed>());
    expect(await storage.hasSession, true);
    repository.error = null;
    await container.read(authControllerProvider.notifier).retryRestoreSession();
    expect(container.read(authControllerProvider), isA<Authenticated>());
    repository.error = ApiException(
        statusCode: 401, code: 'APP_SESSION_EXPIRED', message: 'Expiró');
    await container.read(authControllerProvider.notifier).retryRestoreSession();
    expect(container.read(authControllerProvider), isA<Unauthenticated>());
    expect(await storage.hasSession, false);
  });

  testWidgets(
      'los juegos desaparecen automáticamente sin recargar ni pulsar Actualizar',
      (tester) async {
    final catalog = ChangingCatalog();
    await tester.pumpWidget(ProviderScope(
        overrides: [catalogClientProvider.overrideWithValue(catalog)],
        child: const MaterialApp(home: GamesScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Memoria de colores'), findsOneWidget);
    catalog.items = [];
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();
    expect(find.text('Memoria de colores'), findsNothing);
    expect(find.text('No hay juegos disponibles.'), findsOneWidget);
  });

  testWidgets('la actualización conserva el borrador del formulario',
      (tester) async {
    var value = 'Primera respuesta';
    final source = FutureProvider.autoDispose<String>(
        (ref) => liveRead(ref, () async => value));
    await tester.pumpWidget(ProviderScope(child:
        MaterialApp(home: Scaffold(body: Consumer(builder: (context, ref, _) {
      final result = ref.watch(source);
      return Column(
          children: [Text(result.valueOrNull ?? ''), const TextField()]);
    })))));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Mensaje sin enviar');
    value = 'Respuesta nueva';
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();
    expect(find.text('Respuesta nueva'), findsOneWidget);
    expect(find.text('Mensaje sin enviar'), findsOneWidget);
  });

  testWidgets(
      'una respuesta de soporte aparece sola y conserva el mensaje que se estaba escribiendo',
      (tester) async {
    final replies = <Map<String, dynamic>>[];
    final adapter = LocalAdapter((request) =>
        Uri.parse(request.path).path.endsWith('/replies')
            ? {'items': replies, 'total': replies.length}
            : support.ticket());
    final storage = TokenStorage(tabStorage: TabStorage(), tabScoped: true);
    await storage.save(access: 'account-one', refresh: 'local-session');
    final client =
        LocalAccountClient(storage, dio: Dio()..httpClientAdapter = adapter);
    addTearDown(client.dispose);
    await tester.pumpWidget(ProviderScope(
        overrides: [
          localAccountClientProvider.overrideWithValue(client),
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider.overrideWithValue(RestoringRepository(storage))
        ],
        child: const MaterialApp(
            home: SupportTicketScreen(ticketId: 'ticket-id'))));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Todavía estoy escribiendo');
    replies.add({
      'id': 'reply-1',
      'author_type': 'admin',
      'author_name': 'Equipo de soporte',
      'body': 'Ya revisamos tu solicitud.',
      'created_at': '2026-12-01T12:00:00Z'
    });
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();
    expect(find.text('Ya revisamos tu solicitud.'), findsOneWidget);
    expect(find.text('Todavía estoy escribiendo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'no superpone peticiones, se pausa al ocultarse y actualiza al volver',
      (tester) async {
    var calls = 0;
    final pending = Completer<void>();
    final updates = LiveUpdates(() {
      calls++;
      return pending.future;
    });
    addTearDown(updates.dispose);
    updates.start();
    await tester.pump(const Duration(seconds: 16));
    expect(calls, 1);
    await tester.pump(const Duration(seconds: 60));
    expect(calls, 1);
    pending.complete();
    await tester.pump();
    updates.didChangeAppLifecycleState(AppLifecycleState.hidden);
    await tester.pump(const Duration(seconds: 60));
    expect(calls, 1);
    updates.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, 2);
  });
}
