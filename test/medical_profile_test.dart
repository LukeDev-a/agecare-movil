import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/core/network/local_account_client.dart';
import '../lib/features/auth/application/auth_controller.dart';
import '../lib/features/marketplace/presentation/caregiver_application_screen.dart';
import '../lib/features/marketplace/presentation/doctors_directory.dart';
import '../lib/features/marketplace/presentation/care_requests_screen.dart';
import '../lib/features/patients/application/local_care_provider.dart';
import 'local_accounts_test.dart' as helpers;
import 'caregiver_application_test.dart' show CertificateFile;

void main(){
  for(final profession in ['caregiver','doctor']){
    testWidgets('un perfil $profession aprobado no se presenta como otra profesión',(tester) async {
      final adapter=helpers.LocalAdapter((request)=>{'profile':{
        'profession':profession,'name':'Persona de prueba','status':'approved',
      }});
      final client=LocalAccountClient(helpers.MemoryTokens()..access='local-token',
        dio:Dio()..httpClientAdapter=adapter,baseUrl:'http://localhost:8000');
      addTearDown(client.dispose);
      await tester.pumpWidget(ProviderScope(overrides:[localAccountClientProvider.overrideWithValue(client),
        authControllerProvider.overrideWith(helpers.FixedAuth.new)],child:MaterialApp(home:
          CaregiverApplicationScreen(profession:profession=='doctor'?'caregiver':'doctor'))));
      await tester.pumpAndSettle();
      expect(find.text('Perfil aprobado'),findsNothing);
      expect(find.text('Tu perfil registrado es de ${profession=='doctor'?'médico':'cuidador'}'),findsOneWidget);
      expect(find.text('Enviar postulación'),findsNothing);
      expect(adapter.requests.every((request)=>request.method=='GET'),isTrue);
    });
  }
  testWidgets('médico presenta registro y archivo; conserva cuenta ante rechazo',(tester) async {
    await tester.binding.setSurfaceSize(const Size(700,1700));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    Map<String,dynamic>? sent,profile;
    final adapter=helpers.LocalAdapter((request){
      if(request.method=='POST'){
        sent=Map<String,dynamic>.from(request.data as Map);
        profile={...sent!,'name':'Elena Torres','status':'pending','certificates':[{'filename':'certificado.pdf','verified':false}]};
      }
      return {'profile':profile};
    });
    final client=LocalAccountClient(helpers.MemoryTokens()..access='local-token',
      dio:Dio()..httpClientAdapter=adapter,baseUrl:'http://localhost:8000');
    addTearDown(client.dispose);
    await tester.pumpWidget(ProviderScope(overrides:[localAccountClientProvider.overrideWithValue(client),
      authControllerProvider.overrideWith(helpers.FixedAuth.new)],child:MaterialApp(home:CaregiverApplicationScreen(
        profession:'doctor',selectFiles:() async=>[CertificateFile()]))));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0),'MED-1234');
    await tester.enterText(find.byType(TextFormField).at(1),'Providencia');
    await tester.enterText(find.byType(TextFormField).at(2),'Geriatría');
    await tester.ensureVisible(find.text('Adjuntar certificados'));
    await tester.tap(find.text('Adjuntar certificados'));await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxListTile));await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Enviar postulación'));
    await tester.tap(find.text('Enviar postulación'));await tester.pumpAndSettle();
    expect(sent!['profession'],'doctor');expect(sent!['registration_number'],'MED-1234');
    expect(find.text('Perfil pendiente de revisión'),findsOneWidget);
    profile!['status']='rejected';profile!['suspension_reason']='No se pudo acreditar la profesión.';
    await tester.tap(find.byTooltip('Actualizar estado'));await tester.pumpAndSettle();
    expect(find.text('Postulación rechazada'),findsOneWidget);
    expect(find.textContaining('Tu cuenta se conserva'),findsOneWidget);
    expect(find.textContaining('No se pudo acreditar'),findsOneWidget);
  });
  testWidgets('catálogo médico muestra solicitud y vacío sin mezclar cuidadoras',(tester) async {
    await tester.pumpWidget(ProviderScope(overrides:[careRequestOptionsProvider.overrideWith((ref,id)async=>{'state':'available','eligible_patients':[{'patient_id':'p1','full_name':'José Ramírez'}]}),localCareProvider.overrideWith((ref)async=>[]),
      authControllerProvider.overrideWith(helpers.FixedAuth.new),doctorsProvider.overrideWith((ref)async=>[
      {'caregiver_id':'doctor-id','name':'Laura Méndez','specialties':['Geriatría'],
       'zone':'Centro','languages':['Español'],'accepts_requests':true},
    ])],child:const MaterialApp(home:Scaffold(body:DoctorsDirectory()))));
    await tester.pumpAndSettle();
    expect(find.text('Laura Méndez'),findsOneWidget);
    await tester.tap(find.text('Solicitar vínculo médico'));await tester.pumpAndSettle();
    expect(find.byType(CareRequestFormScreen),findsOneWidget);
    final form=tester.widget<CareRequestFormScreen>(find.byType(CareRequestFormScreen));
    expect(form.profession,'doctor');expect(form.caregiverId,'doctor-id');
  });
}
