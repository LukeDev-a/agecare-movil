import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agecare_app/core/network/catalog_client.dart';
import 'package:agecare_app/core/speech/speech_service.dart';
import 'package:agecare_app/core/theme/app_theme.dart';
import 'package:agecare_app/core/widgets/adaptive_layout.dart';
import 'package:agecare_app/features/auth/application/auth_controller.dart';
import 'package:agecare_app/features/auth/domain/models.dart';
import 'package:agecare_app/features/auth/presentation/login_screen.dart';
import 'package:agecare_app/features/patients/application/local_care_provider.dart';
import 'package:agecare_app/features/shell/main_shell.dart';

class SilentSpeech implements SpeechService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class PreviewAuth extends AuthController {
  @override
  AuthState build() => const Authenticated(User(
      userId: 'b36a6ec4-e831-49c8-baaa-1a87b29372dc',
      fullName: 'Elena Torres',
      email: 'elena@example.com'));
}

class PreviewCatalog extends CatalogClient {
  @override
  Future<List<Map<String, dynamic>>> caregivers(
          {String? zone,
          String? specialty,
          String profession = 'caregiver'}) async =>
      profession == 'doctor'
          ? []
          : [
              for (var i = 0; i < 3; i++)
                {
                  'caregiver_id': 'caregiver-$i',
                  'name': ['María Torres', 'Alberto Plaza', 'Ana González'][i],
                  'zone': 'Santiago',
                  'specialties': ['Acompañamiento', 'Movilidad'],
                  'languages': ['es'],
                  'certifications_verified': true,
                  'certifications_count': 2,
                  'rating_avg': 4.5,
                  'reviews_count': 2,
                  'accepts_requests': true,
                }
            ];
  @override
  Future<List<Map<String, dynamic>>> games() async => [
        for (var i = 0; i < 3; i++)
          {
            'id': 'game-$i',
            'title': ['Memoria de colores', 'Sopa de letras', 'Parejas'][i],
            'description': 'Disfruta de una actividad a tu ritmo.',
            'target_url': 'https://example.com',
          }
      ];
  @override
  Future<List<Map<String, dynamic>>> content() async => [];
  @override
  Future<List<Map<String, dynamic>>> products({String? category}) async => [];
}

Future<void> capture(WidgetTester tester, String name) async {
  if (Platform.environment['AGECARE_PREVIEW_IMAGES'] != 'true') return;
  await tester.runAsync(() async {
    final boundary = tester
        .renderObject<RenderRepaintBoundary>(find.byKey(const Key('preview')));
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('../../../outputs/app-ui-review/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    if (Platform.environment['AGECARE_PREVIEW_IMAGES'] == 'true') {
      final font = File(
          '../../../outputs/toolchains/flutter/bin/cache/artifacts/material_fonts/roboto-regular.ttf');
      await (FontLoader('MaterialIcons')
            ..addFont(Future.value(ByteData.sublistView(
                await File('build/web/assets/fonts/MaterialIcons-Regular.otf')
                    .readAsBytes()))))
          .load();
      await (FontLoader('Roboto')
            ..addFont(
                Future.value(ByteData.sublistView(await font.readAsBytes()))))
          .load();
    }
  });

  for (final width in [320.0, 390.0, 768.0, 1440.0, 1920.0]) {
    testWidgets('navegación y pantallas sin desbordes a $width px',
        (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(PreviewAuth.new),
            speechServiceProvider.overrideWithValue(SilentSpeech()),
            catalogClientProvider.overrideWithValue(PreviewCatalog()),
            localCareProvider.overrideWith((ref) async => [
                  {
                    'patient_id': 'patient-1',
                    'full_name': 'José Ramírez',
                    'role': 'family',
                    'is_owner': true,
                    'access': {'state': 'enabled'},
                    'circle': [
                      {'name': 'Elena Torres', 'role': 'family'},
                      {'name': 'Ana González', 'role': 'caregiver'}
                    ],
                  }
                ]),
          ],
          child: MaterialApp(
              theme: AppTheme.light(),
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(width < 400 ? 1.4 : 1)),
                  child: child!),
              home: const RepaintBoundary(
                  key: Key('preview'),
                  child: AppViewport(child: MainShell())))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(NavigationBar),
          width < 720 ? findsOneWidget : findsNothing);
      expect(tester.getTopLeft(find.byType(AdaptiveNavigationFrame)).dx, 0);
      expect(tester.getSize(find.byType(AdaptiveNavigationFrame)).width, width);
      await capture(tester, 'inicio-${width.toInt()}');
      for (final tab in ['Marketplace', 'Juegos', 'Más']) {
        await tester.tap(width >= 720
            ? find.byTooltip(tab).first
            : find.text(tab == 'Marketplace' ? 'Tienda' : tab).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: tab);
        await capture(tester,
            '${tab == 'Más' ? 'servicios' : tab.toLowerCase()}-${width.toInt()}');
      }
    });
  }

  testWidgets('cambiar ancho conserva el formulario y la selección',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: AdaptiveNavigationFrame(
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'Inicio'),
              NavigationDestination(
                  icon: Icon(Icons.storefront), label: 'Marketplace')
            ],
            selectedIndex: 1,
            onSelected: (_) {},
            accountName: 'Elena Torres',
            roleLabel: 'Familiar',
            child: const Scaffold(body: TextField()))));
    await tester.enterText(find.byType(TextField), 'Texto sin guardar');
    tester.view.physicalSize = const Size(320, 700);
    await tester.pumpAndSettle();
    expect(find.text('Texto sin guardar'), findsOneWidget);
    expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login vacío y formulario de ancho limitado', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
            theme: AppTheme.light(),
            home: const RepaintBoundary(
                key: Key('preview'), child: LoginScreen()))));
    await tester.pumpAndSettle();
    final fields = tester.widgetList<TextFormField>(find.byType(TextFormField));
    expect(fields.every((field) => field.controller!.text.isEmpty), isTrue);
    expect(tester.getSize(find.byType(Form)).width, lessThanOrEqualTo(460));
    await capture(tester, 'login-1440');
  });
}
