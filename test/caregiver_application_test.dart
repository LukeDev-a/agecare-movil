import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/features/marketplace/presentation/caregiver_application_screen.dart';
import '../lib/features/auth/application/auth_controller.dart';
import '../lib/core/network/local_account_client.dart';
import 'local_accounts_test.dart' as helpers;

class CertificateFile extends XFile {
  CertificateFile():super('certificado.pdf');
  @override
  Future<int> length() async => utf8.encode('%PDF-1.4\nEjemplo\n%%EOF').length;
  @override
  Future<Uint8List> readAsBytes() async => Uint8List.fromList(utf8.encode('%PDF-1.4\nEjemplo\n%%EOF'));
}

void main(){
  testWidgets('postulación adjunta archivo y consulta aprobación sin crear otra cuenta', (tester) async {
    await tester.binding.setSurfaceSize(const Size(600,1400));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    Map<String,dynamic>? profile;
    Map<String,dynamic>? sent;
    final adapter=helpers.LocalAdapter((request){
      if(request.method=='POST'){
        sent=Map<String,dynamic>.from(request.data as Map);
        profile={'name':'Elena Torres','status':'pending','zone':'Providencia','specialties':['Acompañamiento'],
          'languages':['Español'],'certificates':[{'filename':'certificado.pdf','verified':false}]};
      }
      return {'profile':profile};
    });
    final client=LocalAccountClient(helpers.MemoryTokens()..access='local-token',
      dio:Dio()..httpClientAdapter=adapter,baseUrl:'http://localhost:8000');
    addTearDown(client.dispose);
    await tester.pumpWidget(ProviderScope(overrides:[localAccountClientProvider.overrideWithValue(client),
      authControllerProvider.overrideWith(helpers.FixedAuth.new)],child:MaterialApp(home:CaregiverApplicationScreen(
        selectFiles:() async=>[CertificateFile()],
      ))));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0),'Providencia');
    await tester.enterText(find.byType(TextFormField).at(1),'Acompañamiento');
    await tester.ensureVisible(find.text('Adjuntar certificados'));
    await tester.tap(find.text('Adjuntar certificados'));await tester.pumpAndSettle();
    expect(find.text('certificado.pdf'),findsOneWidget);
    await tester.tap(find.byType(CheckboxListTile));await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Enviar postulación'));
    await tester.tap(find.text('Enviar postulación'));await tester.pumpAndSettle();
    expect(find.text('Perfil pendiente de revisión'),findsOneWidget);
    expect(sent!['confirmed'],isTrue);
    expect((sent!['certificates'] as List).single['filename'],'certificado.pdf');
    profile!['status']='approved';
    await tester.tap(find.byTooltip('Actualizar estado'));await tester.pumpAndSettle();
    expect(find.text('Perfil aprobado'),findsOneWidget);
    profile!['status']='suspended';profile!['suspension_reason']='Revisión de antecedentes pendiente';
    await tester.tap(find.byTooltip('Actualizar estado'));await tester.pumpAndSettle();
    expect(find.text('Perfil suspendido'),findsOneWidget);
    expect(find.textContaining('Tu cuenta se conserva'),findsOneWidget);
    expect(adapter.requests.every((r)=>r.path.endsWith('/caregiver-profile')),isTrue);
  });
}
