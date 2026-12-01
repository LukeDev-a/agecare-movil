import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agecare_app/features/health/presentation/simulated_vitals_card.dart';

void main() {
  test('las lecturas dependen de la ficha, no de la cuenta que las consulta', () {
    final first = simulatedVitalsFor('misma-ficha');
    simulatedVitalsFor('otra-ficha');
    expect(simulatedVitalsFor('misma-ficha'), first);
  });
  for (final width in [320.0, 1000.0]) {
    testWidgets('ejemplo identificado y legible a $width px', (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(
        child: SimulatedVitalsCard(patientId: 'ficha-ejemplo', patientName: 'Persona cuidada'),
      ))));
      expect(find.text('Datos simulados'), findsOneWidget);
      expect(find.text('Últimos vitales'), findsOneWidget);
      expect(find.text('Persona cuidada · Lecturas de ejemplo'), findsOneWidget);
      final value = '${simulatedVitalsFor('ficha-ejemplo').heartRate} lpm';
      expect(find.text(value), findsOneWidget);
      await tester.tap(find.text('Ver salud'));
      await tester.pumpAndSettle();
      expect(find.text('Persona cuidada'), findsOneWidget);
      expect(find.text(value), findsOneWidget);
      expect(find.text('Ritmo cardíaco'), findsOneWidget);
      expect(find.text('Oxígeno en sangre'), findsOneWidget);
      expect(find.text('Temperatura'), findsOneWidget);
      expect(find.textContaining('No proviene de un dispositivo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
