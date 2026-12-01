import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/core/network/local_account_client.dart';
import '../lib/features/auth/application/auth_controller.dart';
import '../lib/features/support/presentation/support_screen.dart';
import 'local_accounts_test.dart' as helpers;

Map<String,dynamic> ticket()=>{'id':'ticket-id','number':1001,'subject':'Ayuda con mi cuenta','description':'No encuentro mi plan.',
  'category':'billing_plans','status':'open','channel':'app','created_at':'2026-11-30T12:00:00Z','updated_at':'2026-11-30T12:00:00Z'};

void main(){
  for(final width in [320.0,390.0,1000.0]){
    testWidgets('soporte mantiene texto legible y botón visible con ancho $width',(tester)async{
      await tester.binding.setSurfaceSize(Size(width,800));addTearDown(()=>tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(ProviderScope(overrides:[supportTicketsProvider.overrideWith((ref,page)async=>{'items':[],'total':0})],
        child:MaterialApp(builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(1.4)),child:child!),home:const SupportScreen())));
      await tester.pumpAndSettle();
      final description=find.text('Tus solicitudes y las respuestas del equipo de soporte.');
      expect(tester.getSize(description).width,greaterThanOrEqualTo(260));
      expect(tester.getSize(description).height,lessThan(150));
      expect(find.text('Solicitar ayuda').hitTestable(),findsOneWidget);
      expect(find.text('Todavía no tienes solicitudes registradas.').hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('solicitud confirma envío con sesión propia y abre sus respuestas',(tester)async{
    await tester.binding.setSurfaceSize(const Size(650,1100));addTearDown(()=>tester.binding.setSurfaceSize(null));
    Map<String,dynamic>? sent;
    final adapter=helpers.LocalAdapter((request){
      final path=Uri.parse(request.path).path;
      if(request.method=='POST'){sent=Map<String,dynamic>.from(request.data as Map);return ticket();}
      if(path.endsWith('/replies'))return {'items':[],'total':0};
      if(path.endsWith('/ticket-id'))return ticket();
      return {'items':sent==null?[]:[ticket()],'total':sent==null?0:1};
    });
    final client=LocalAccountClient(helpers.MemoryTokens()..access='app-session',dio:Dio()..httpClientAdapter=adapter,baseUrl:'http://localhost:8000');
    addTearDown(client.dispose);
    await tester.pumpWidget(ProviderScope(overrides:[localAccountClientProvider.overrideWithValue(client),
      authControllerProvider.overrideWith(helpers.FixedAuth.new)],child:const MaterialApp(home:SupportScreen())));
    await tester.pumpAndSettle();expect(find.text('Todavía no tienes solicitudes registradas.'),findsOneWidget);
    await tester.tap(find.text('Solicitar ayuda'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0),'Ayuda con mi cuenta');
    await tester.enterText(find.byType(TextFormField).at(1),'No encuentro mi plan.');
    await tester.tap(find.text('Enviar solicitud'));await tester.pumpAndSettle();
    expect(sent,isNull);expect(find.text('Confirmar envío'),findsOneWidget);
    await tester.tap(find.text('Confirmar envío'));await tester.pumpAndSettle();
    expect(sent!['confirmed'],isTrue);expect(sent!['request_id'],isNotEmpty);
    expect(sent!.containsKey('user_email'),isFalse);expect(sent!.containsKey('channel'),isFalse);
    expect(find.text('Conversación'),findsOneWidget);
    expect(find.text('Todavía no hay respuestas.'),findsOneWidget);
    expect(adapter.requests.every((r)=>r.path.startsWith('http://localhost:8000/api/v1/admin/support/tickets')),isTrue);
    expect(adapter.requests.every((r)=>r.headers['Authorization']=='Bearer app-session'),isTrue);
  });
  testWidgets('actualizar conversación muestra respuesta y cambio de estado',(tester)async{
    var answered=false;
    final adapter=helpers.LocalAdapter((request){
      if(Uri.parse(request.path).path.endsWith('/replies'))return {'items':answered?[{
        'body':'Tu plan está disponible desde Más → Mi plan.','author_name':'Equipo de soporte','created_at':'2026-11-30T12:10:00Z','internal':false,
      }]:[],'total':answered?1:0};
      return {...ticket(),'channel':'email','status':answered?'resolved':'open'};
    });
    final client=LocalAccountClient(helpers.MemoryTokens()..access='app-session',dio:Dio()..httpClientAdapter=adapter,baseUrl:'http://localhost:8000');
    addTearDown(client.dispose);
    await tester.pumpWidget(ProviderScope(overrides:[localAccountClientProvider.overrideWithValue(client),
      authControllerProvider.overrideWith(helpers.FixedAuth.new)],child:const MaterialApp(home:SupportTicketScreen(ticketId:'ticket-id'))));
    await tester.pumpAndSettle();expect(find.text('Canal: Correo'),findsOneWidget);
    answered=true;await tester.tap(find.byTooltip('Actualizar conversación'));await tester.pumpAndSettle();
    expect(find.text('Resuelto'),findsOneWidget);expect(find.text('Tu plan está disponible desde Más → Mi plan.'),findsOneWidget);
    expect(find.text('Nota interna'),findsNothing);
  });
  testWidgets('responder conserva borrador y reintento; muestra el mensaje del usuario',(tester)async{
    await tester.binding.setSurfaceSize(const Size(390,1000));addTearDown(()=>tester.binding.setSurfaceSize(null));
    final sends=<Map<String,dynamic>>[];var saved=false;
    final adapter=helpers.LocalAdapter((request){
      if(request.method=='POST'){
        sends.add(Map<String,dynamic>.from(request.data as Map));
        if(sends.length==1)throw DioException(requestOptions:request,type:DioExceptionType.connectionError);
        saved=true;return {'id':'reply-1'};
      }
      if(Uri.parse(request.path).path.endsWith('/replies'))return {'items':saved?[{
        'id':'reply-1','author_name':'Elena Torres','author_type':'user','body':'Me falta aclarar un detalle.',
        'created_at':'2026-11-30T12:12:00Z','internal':false,
      }]:[],'total':saved?1:0};
      return {...ticket(),'status':saved?'in_progress':'waiting_user'};
    });
    final client=LocalAccountClient(helpers.MemoryTokens()..access='app-session',dio:Dio()..httpClientAdapter=adapter,baseUrl:'http://localhost:8000');
    addTearDown(client.dispose);
    await tester.pumpWidget(ProviderScope(overrides:[localAccountClientProvider.overrideWithValue(client),
      authControllerProvider.overrideWith(helpers.FixedAuth.new)],child:const MaterialApp(home:SupportTicketScreen(ticketId:'ticket-id'))));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextField));await tester.enterText(find.byType(TextField),'Me falta aclarar un detalle.');
    tester.testTextInput.hide();await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Enviar respuesta'));await tester.pumpAndSettle();await tester.tap(find.text('Enviar respuesta'));await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,'Me falta aclarar un detalle.');
    await tester.ensureVisible(find.text('Enviar respuesta'));await tester.pumpAndSettle();
    expect(find.text('Enviar respuesta').hitTestable(),findsOneWidget);
    await tester.tap(find.text('Enviar respuesta'));await tester.pumpAndSettle();
    expect(sends.length,2);expect(sends[0]['request_id'],sends[1]['request_id']);
    expect(sends[1].keys.toSet(),{'body','request_id'});
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,isEmpty);
    expect(find.text('Tú · Elena Torres'),findsOneWidget);expect(find.text('Respuesta enviada.'),findsOneWidget);
    expect(find.text('En atención'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('ticket cerrado indica nueva solicitud y no permite responder',(tester)async{
    await tester.pumpWidget(ProviderScope(overrides:[
      supportDetailProvider.overrideWith((ref,id)async=>{...ticket(),'status':'closed'}),
      supportRepliesProvider.overrideWith((ref,key)async=>{'items':[],'total':0}),
    ],child:const MaterialApp(home:SupportTicketScreen(ticketId:'ticket-id'))));
    await tester.pumpAndSettle();
    expect(find.byType(TextField),findsNothing);expect(find.text('Enviar respuesta'),findsNothing);
    expect(find.textContaining('Este ticket está cerrado.'),findsOneWidget);
  });
}
