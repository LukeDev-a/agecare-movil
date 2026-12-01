import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/core/network/local_account_client.dart';
import '../lib/features/auth/application/auth_controller.dart';
import '../lib/features/patients/application/local_care_provider.dart';
import '../lib/features/marketplace/presentation/care_requests_screen.dart';
import 'local_accounts_test.dart' as helpers;

class FixedCareAuth extends helpers.FixedAuth {
  @override
  Future<void> refreshProfile() async {}
}

void main(){
  testWidgets('solicitar cuidado selecciona solo fichas propias y confirma el envío',(tester)async{
    await tester.binding.setSurfaceSize(const Size(600,1200));addTearDown(()=>tester.binding.setSurfaceSize(null));
    final requests=<Map<String,dynamic>>[];
    final adapter=helpers.LocalAdapter((r){requests.add(Map<String,dynamic>.from(r.data as Map));return {'status':'pending'};});
    final client=LocalAccountClient(helpers.MemoryTokens()..access='local',dio:Dio()..httpClientAdapter=adapter,baseUrl:'http://localhost:8000');
    addTearDown(client.dispose);
    await tester.pumpWidget(ProviderScope(overrides:[localAccountClientProvider.overrideWithValue(client),
      authControllerProvider.overrideWith(FixedCareAuth.new),careRequestOptionsProvider.overrideWith((ref,id) async => {'state':'available','eligible_patients':[{'patient_id':'p1','full_name':'José Ramírez'}]}),localCareProvider.overrideWith((ref)async=>[
        {'patient_id':'p1','full_name':'José Ramírez','role':'family','is_owner':true},
        {'patient_id':'p2','full_name':'Otro círculo','role':'caregiver','is_owner':false},
      ])],child:const MaterialApp(home:CareRequestFormScreen(caregiverId:'cuidadora1',caregiverName:'Ana Torres'))));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));await tester.pumpAndSettle();
    expect(find.text('Otro círculo'),findsNothing);
    await tester.tap(find.text('José Ramírez').last);await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'Necesitamos acompañamiento por las tardes.');
    await tester.tap(find.text('Enviar solicitud'));await tester.pumpAndSettle();
    expect(requests,isEmpty);expect(find.textContaining('solo se creará si acepta'),findsOneWidget);
    await tester.tap(find.text('Confirmar envío'));await tester.pumpAndSettle();
    expect(requests.single['patient_id'],'p1');expect(requests.single['caregiver_id'],'cuidadora1');
    expect(requests.single['confirmed'],isTrue);
    expect(find.textContaining('Solicitud enviada.'),findsOneWidget);
  });
  for(final decision in ['accepted','rejected']){
    testWidgets('solicitud recibida confirma $decision y conserva versión',(tester)async{
      var status='pending';final calls=<RequestOptions>[];
      final adapter=helpers.LocalAdapter((r){calls.add(r);if(r.method=='PATCH')status=decision;
        if(r.method=='PATCH')return {'status':status};
        return {'items':[{'id':'r1','patient_name':'José Ramírez','requester_name':'Familiar','caregiver_name':'Ana Torres',
          'message':'Acompañamiento por las tardes.','direction':'received','status':status,'version':1,'can_decide':status=='pending'}]};});
      final client=LocalAccountClient(helpers.MemoryTokens()..access='local',dio:Dio()..httpClientAdapter=adapter,baseUrl:'http://localhost:8000');
      addTearDown(client.dispose);
      await tester.pumpWidget(ProviderScope(overrides:[localAccountClientProvider.overrideWithValue(client),
        authControllerProvider.overrideWith(FixedCareAuth.new)],child:const MaterialApp(home:CareRequestsScreen())));
      await tester.pumpAndSettle();
      await tester.tap(find.text(decision=='accepted'?'Aceptar':'Rechazar'));await tester.pumpAndSettle();
      expect(calls.where((r)=>r.method=='PATCH'),isEmpty);
      await tester.tap(find.text(decision=='accepted'?'Confirmar aceptación':'Confirmar rechazo'));await tester.pumpAndSettle();
      final sent=Map<String,dynamic>.from(calls.singleWhere((r)=>r.method=='PATCH').data as Map);
      expect(sent['version'],1);expect(sent['confirmed'],isTrue);expect(sent['decision'],decision);
      expect(find.textContaining(decision=='accepted'?'Vínculo de Cuidadora creado':'Sin vínculo'),findsOneWidget);
    });
  }
}
