import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agecare_app/core/network/local_account_client.dart';
import 'package:agecare_app/core/storage/tab_storage.dart';
import 'package:agecare_app/core/storage/token_storage.dart';
import 'package:agecare_app/features/auth/application/auth_controller.dart';
import 'package:agecare_app/features/auth/domain/models.dart';
import 'package:agecare_app/features/marketplace/presentation/connected_caregiver_reviews.dart';
import 'local_accounts_test.dart' show LocalAdapter;

class ReviewAuth extends AuthController {
  @override
  AuthState build() => const Authenticated(User(
      userId: 'user-one', fullName: 'Elena Torres', email: 'test@example.com'));
}

void main() {
  for (final status in [null, 'visible', 'hidden']) {
    testWidgets('estado propio $status coincide con la opción de publicar',
        (tester) async {
      final storage = TokenStorage(tabStorage: TabStorage(), tabScoped: true);
      await storage.save(access: 'own-session', refresh: 'local-session');
      final adapter =
          LocalAdapter((request) => {'items': [], 'own_review_status': status});
      final client =
          LocalAccountClient(storage, dio: Dio()..httpClientAdapter = adapter);
      addTearDown(client.dispose);
      await tester.pumpWidget(ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(ReviewAuth.new),
            localAccountClientProvider.overrideWithValue(client),
          ],
          child: const MaterialApp(
              home: Scaffold(
                  body: ConnectedCaregiverReviews(profileId: 'profile-one')))));
      await tester.pumpAndSettle();
      expect(adapter.requests.single.headers['Authorization'],
          'Bearer own-session');
      expect(find.text('Dejar reseña'),
          status == null ? findsOneWidget : findsNothing);
      if (status == 'hidden') {
        expect(find.textContaining('Tu reseña fue ocultada por moderación'),
            findsOneWidget);
        expect(find.text('Todavía no hay reseñas visibles.'), findsOneWidget);
      }
      if (status == 'visible')
        expect(find.text('Ya dejaste una reseña para este perfil.'),
            findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
