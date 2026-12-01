import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agecare_app/features/marketplace/presentation/care_requests_screen.dart';

void main() {
  for (final state in [
    'linked',
    'pending',
    'own_profile',
    'no_patients',
    'unavailable'
  ]) {
    testWidgets('$state no ofrece una solicitud que será rechazada',
        (tester) async {
      await tester.pumpWidget(ProviderScope(
          overrides: [
            careRequestOptionsProvider.overrideWith((ref, id) async => {
                  'state': state,
                  'eligible_patients': [],
                  'linked_patients': state == 'linked'
                      ? [
                          {'patient_id': 'p1', 'full_name': 'Marco Polo'}
                        ]
                      : [],
                }),
          ],
          child: const MaterialApp(
              home: Scaffold(
                  body: CareRequestAction(
                      profileId: 'alberto', name: 'Alberto Plaza')))));
      await tester.pumpAndSettle();
      expect(find.text('Solicitar cuidado'), findsNothing);
      expect(find.text('Solicitar para otro adulto mayor'), findsNothing);
      if (state == 'linked')
        expect(find.textContaining('Ya participa en el cuidado de: Marco Polo'),
            findsOneWidget);
      if (state == 'own_profile')
        expect(find.textContaining('Este es tu perfil profesional'),
            findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'si existe otro adulto elegible permite solicitar solo para ese adulto',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
        overrides: [
          careRequestOptionsProvider.overrideWith((ref, id) async => {
                'state': 'available',
                'eligible_patients': [
                  {'patient_id': 'p2', 'full_name': 'Pedro Silva'}
                ],
                'linked_patients': [
                  {'patient_id': 'p1', 'full_name': 'Marco Polo'}
                ],
              }),
        ],
        child: const MaterialApp(
            home: Scaffold(
                body: CareRequestAction(
                    profileId: 'alberto', name: 'Alberto Plaza')))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Solicitar para otro adulto mayor'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Marco Polo'), findsNothing);
    expect(find.text('Pedro Silva'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'si el vínculo cambia con el formulario abierto no conserva una selección inválida',
      (tester) async {
    var people = [
      {'patient_id': 'p1', 'full_name': 'Marco Polo'},
      {'patient_id': 'p2', 'full_name': 'Pedro Silva'}
    ];
    final container = ProviderContainer(overrides: [
      careRequestOptionsProvider.overrideWith((ref, id) async => {
            'state': 'available',
            'eligible_patients': people,
          })
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
            home: CareRequestFormScreen(
                caregiverId: 'alberto', caregiverName: 'Alberto Plaza'))));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marco Polo').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Mensaje sin enviar');
    people = [
      {'patient_id': 'p2', 'full_name': 'Pedro Silva'}
    ];
    container.invalidate(careRequestOptionsProvider('alberto'));
    await tester.pumpAndSettle();
    expect(find.text('Marco Polo'), findsNothing);
    expect(find.text('Mensaje sin enviar'), findsOneWidget);
    expect(
        tester
            .widget<DropdownButtonFormField<String>>(
                find.byType(DropdownButtonFormField<String>))
            .initialValue,
        isNull);
    expect(tester.takeException(), isNull);
  });
}
