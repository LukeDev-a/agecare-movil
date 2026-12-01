import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../lib/core/network/local_account_client.dart';
import '../lib/core/storage/token_storage.dart';
import '../lib/features/auth/application/auth_controller.dart';
import '../lib/features/auth/data/auth_repository.dart';
import '../lib/features/auth/domain/models.dart';
import '../lib/features/premium/presentation/local_plans_screen.dart';
import '../lib/features/patients/presentation/local_care_screen.dart';
import '../lib/features/auth/presentation/local_accept_invite_screen.dart';
import '../lib/features/elder/presentation/local_elder_space_screen.dart';

class MemoryTokens extends TokenStorage {
  String? access;
  @override
  Future<String?> get accessToken async => access;
  @override
  Future<void> save({required String access,required String refresh}) async { this.access=access; }
}

class LocalAdapter implements HttpClientAdapter {
  LocalAdapter(this.respond);
  final Object? Function(RequestOptions) respond;
  final requests=<RequestOptions>[];
  @override
  Future<ResponseBody> fetch(RequestOptions options,Stream<Uint8List>? stream,Future<void>? cancelFuture) async {
    requests.add(options);
    return ResponseBody.fromString(jsonEncode(respond(options)),200,
      headers:{Headers.contentTypeHeader:['application/json']});
  }
  @override
  void close({bool force=false}) {}
}

const user=User(userId:'b36a6ec4-e831-49c8-baaa-1a87b29372dc',fullName:'Elena Torres',email:'elena@example.com');

class FixedAuth extends AuthController {
  @override
  AuthState build()=>const Authenticated(user);
}

class FixedElderAuth extends AuthController {
  @override
  AuthState build() => const Authenticated(User(
    userId: 'bf244322-76bf-45bc-8cdd-2ea2d328fbd0', fullName: 'José Ramírez', email: 'jose@example.com',
    memberships: [Membership(patientId: 'patient-jose', patientName: 'José Ramírez', role: RoleType.elder)],
  ));
}

void main() {
  testWidgets('activar cuenta retira token de URL y conserva la sesión del familiar',(tester) async {
    final token=List.filled(64,'a').join();
    final tokens=MemoryTokens()..access='parent-token';
    final adapter=LocalAdapter((request) => request.path.endsWith('/inspect')
      ? {'full_name':'José Ramírez','email':'jose@example.com','expires_at':'2026-11-29T12:00:00Z'}
      : {'activated':true,'email':'jose@example.com'});
    final client=LocalAccountClient(tokens,dio:Dio()..httpClientAdapter=adapter,baseUrl:'http://localhost:8000');
    final router=GoRouter(initialLocation:'/activar-acceso?token=$token',routes:[
      GoRoute(path:'/activar-acceso',builder:(_,state)=>LocalAcceptInviteScreen(token:state.uri.queryParameters['token'])),
    ]);
    addTearDown(router.dispose); addTearDown(client.dispose);
    await tester.pumpWidget(ProviderScope(overrides:[
      localAccountClientProvider.overrideWithValue(client),
      authControllerProvider.overrideWith(FixedAuth.new),
    ],child:MaterialApp.router(routerConfig:router)));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.queryParameters.containsKey('token'),isFalse);
    expect(find.text('José Ramírez'),findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0),'LocalTest123!');
    await tester.enterText(find.byType(TextFormField).at(1),'LocalTest123!');
    await tester.tap(find.widgetWithText(FilledButton,'Crear mi cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Tu cuenta ya está activada'),findsOneWidget);
    expect(tokens.access,'parent-token');
    expect(adapter.requests.where((request)=>request.path.endsWith('/accept')).length,1);
    expect(adapter.requests.every((request)=>!request.headers.containsKey('Authorization')),isTrue);
  });

  testWidgets('el espacio del adulto muestra su ficha y etiqueta los vitales como simulados',(tester) async {
    final container=ProviderContainer(overrides:[authControllerProvider.overrideWith(FixedElderAuth.new)]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container:container,
      child:const MaterialApp(home:LocalElderSpaceScreen())));
    await tester.pumpAndSettle();
    expect(find.text('José Ramírez'),findsOneWidget);
    expect(find.text('Tu ficha de cuidado'),findsOneWidget);
    expect(find.text('Últimos vitales'),findsOneWidget);
    expect(find.text('Ritmo cardíaco'),findsOneWidget);
    expect(find.text('Datos simulados'),findsOneWidget);
    await tester.tap(find.text('Ver salud'));
    await tester.pumpAndSettle();
    expect(find.text('Ritmo cardíaco'),findsOneWidget);
  });
  testWidgets('agregar adulto mayor reintenta sin duplicar y vuelve al círculo como Familiar',(tester) async {
    final tokens=MemoryTokens()..access='local-token';
    final people=<Map<String,dynamic>>[];
    final attempts=<Map<String,dynamic>>[];
    final adapter=LocalAdapter((request) {
      if (request.path.endsWith('/me')) return {
        'user_id':user.userId,'full_name':user.fullName,'email':user.email,
        'memberships':people.map((p)=>{'patient_id':p['patient_id'],'patient_name':p['full_name'],'role':'family'}).toList(),
      };
      if (request.method=='POST') {
        attempts.add(Map<String,dynamic>.from(request.data as Map));
        if (attempts.length==1) throw DioException(requestOptions:request,type:DioExceptionType.connectionError);
        final person={'patient_id':'d4d93f48-c454-49ca-9d4a-6e120c992760','full_name':request.data['full_name'],'role':'family','is_owner':true};
        people.add(person);
        return person;
      }
      return {'items':people};
    });
    final client=LocalAccountClient(tokens,dio:Dio()..httpClientAdapter=adapter,baseUrl:'http://localhost:8000');
    final router=GoRouter(initialLocation:'/patients/create',routes:[
      GoRoute(path:'/patients/create',builder:(_,__)=>const LocalAddAdultScreen()),
      GoRoute(path:'/home',builder:(_,__)=>const LocalCareScreen()),
    ]);
    addTearDown(router.dispose);
    addTearDown(client.dispose);
    await tester.pumpWidget(ProviderScope(overrides:[
      localAccountClientProvider.overrideWithValue(client),
      authControllerProvider.overrideWith(FixedAuth.new),
      authRepositoryProvider.overrideWithValue(AuthRepositoryLocal(client)),
    ],child:MaterialApp.router(routerConfig:router)));
    await tester.pumpAndSettle();
    expect(find.text('Familiar'),findsOneWidget);
    expect(find.byType(TextFormField),findsOneWidget); // Solo nombre, sin correo/contraseña.
    await tester.enterText(find.byType(TextFormField),'José Ramírez');
    await tester.tap(find.widgetWithText(FilledButton,'Agregar adulto mayor'));
    await tester.pumpAndSettle();
    expect(find.textContaining('API local'),findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton,'Agregar adulto mayor'));
    await tester.pumpAndSettle();
    expect(people.length,1);
    expect(attempts[0]['request_id'],attempts[1]['request_id']);
    expect(attempts[0].keys,unorderedEquals(['full_name','request_id']));
    expect(find.text('Mi círculo de cuidado'),findsOneWidget);
    expect(find.text('José Ramírez'),findsOneWidget);
    expect(find.textContaining('Tu relación: Familiar'),findsOneWidget);
  });
  test('registro y sesión usan exclusivamente el contrato local',() async {
    final tokens=MemoryTokens();
    final adapter=LocalAdapter((request) {
      if (request.path.endsWith('/register')) return {'user':{'user_id':user.userId,'full_name':user.fullName,'email':user.email},'access_token':'local-opaque-token'};
      return {'user_id':user.userId,'full_name':user.fullName,'email':user.email};
    });
    final client=LocalAccountClient(tokens,dio:Dio()..httpClientAdapter=adapter,baseUrl:'http://localhost:8000');
    final repo=AuthRepositoryLocal(client);
    final session=await repo.register(fullName:user.fullName,email:user.email,password:'LocalTest123!');
    expect(session.user.userId,user.userId);
    expect(adapter.requests.single.uri.path,'/api/v1/app-preview/register');
    expect(adapter.requests.single.headers.containsKey('Authorization'),isFalse);
    await tokens.save(access:session.accessToken,refresh:session.refreshToken);
    expect((await repo.me()).fullName,user.fullName);
    expect(adapter.requests.last.headers['Authorization'],'Bearer local-opaque-token');
    expect(adapter.requests.last.uri.path,'/api/v1/app-preview/me');
    client.dispose();
  });

  testWidgets('confirmar plan actualiza la tarjeta y recargar conserva el plan',(tester) async {
    Map<String,dynamic>? subscription;
    final tokens=MemoryTokens()..access='local-token';
    final adapter=LocalAdapter((request) {
      if (request.path.endsWith('/subscription')) {
        subscription={'plan':'Dorado','price':1000,'active':true,'state':'active','code':'SUS-APP-1','ends_at':'2026-12-26T12:00:00Z'};
        return subscription;
      }
      return {'version':1,'plans':[{'code':'gold','name':'Dorado','price':1000}],'subscription':subscription};
    });
    final client=LocalAccountClient(tokens,dio:Dio()..httpClientAdapter=adapter,baseUrl:'http://localhost:8000');
    await tester.pumpWidget(ProviderScope(overrides:[
      authControllerProvider.overrideWith(FixedAuth.new),
      localAccountClientProvider.overrideWithValue(client),
    ],child:const MaterialApp(home:LocalPlansScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elegir Dorado'));
    await tester.pumpAndSettle();
    expect(adapter.requests.where((r)=>r.path.endsWith('/subscription')),isEmpty);
    await tester.tap(find.text('Confirmar plan'));
    await tester.pumpAndSettle();
    expect(find.text('Plan Dorado'),findsOneWidget);
    expect(find.text('Activo'),findsOneWidget);
    final request=adapter.requests.singleWhere((r)=>r.path.endsWith('/subscription'));
    expect(request.data,{'plan':'gold','price':1000,'version':1,'confirmed':true});
    await tester.tap(find.byTooltip('Actualizar plan'));
    await tester.pumpAndSettle();
    expect(find.text('Plan Dorado'),findsOneWidget);
    expect(adapter.requests.where((r)=>r.path.endsWith('/subscription')).length,1);
    client.dispose();
  });
}
