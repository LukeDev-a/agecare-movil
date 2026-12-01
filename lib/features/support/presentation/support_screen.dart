import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/network/local_account_client.dart';
import '../../../core/network/live_updates.dart';
import '../../../core/network/api_client.dart';
import '../../auth/application/auth_controller.dart';

const supportCategories={
  'account_access':'Acceso y cuenta','wearable_sync':'Sincronización del dispositivo',
  'alerts_push':'Alertas y notificaciones','billing_plans':'Planes y suscripciones',
  'medications':'Medicamentos','other':'Otra consulta',
};
const supportStates={'open':'Abierto','in_progress':'En atención','waiting_user':'Esperando información',
  'resolved':'Resuelto','closed':'Cerrado'};
String supportDate(dynamic value)=>value==null?'':DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(value as String).toLocal());

final supportTicketsProvider=FutureProvider.autoDispose.family<Map<String,dynamic>,int>((ref,page){
  ref.watch(currentUserProvider.select((u)=>u?.userId));
  return liveRead(ref, () => ref.watch(localAccountClientProvider).support('/tickets?page=$page&page_size=25'));
});
final supportDetailProvider=FutureProvider.autoDispose.family<Map<String,dynamic>,String>((ref,id){
  ref.watch(currentUserProvider.select((u)=>u?.userId));
  return liveRead(ref, () => ref.watch(localAccountClientProvider).support('/tickets/$id'));
});
final supportRepliesProvider=FutureProvider.autoDispose.family<Map<String,dynamic>,({String id,int page})>((ref,key){
  ref.watch(currentUserProvider.select((u)=>u?.userId));
  return liveRead(ref, () => ref.watch(localAccountClientProvider).support('/tickets/${key.id}/replies?page=${key.page}&page_size=25'));
});

class SupportScreen extends ConsumerStatefulWidget{
  const SupportScreen({super.key});
  @override
  ConsumerState<SupportScreen> createState()=>_SupportScreenState();
}
class _SupportScreenState extends ConsumerState<SupportScreen>{
  int _page=1;
  void _refresh()=>ref.invalidate(supportTicketsProvider(_page));
  Future<void> _create()async{
    final id=await Navigator.push<String>(context,MaterialPageRoute(builder:(_)=>const NewSupportTicketScreen()));
    if(!mounted)return;
    setState(()=>_page=1);ref.invalidate(supportTicketsProvider);
    if(id!=null){await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>SupportTicketScreen(ticketId:id)));_refresh();}
  }
  @override
  Widget build(BuildContext context){
    final data=ref.watch(supportTicketsProvider(_page));
    return Scaffold(appBar:AppBar(title:const Text('Ayuda y soporte'),actions:[
      IconButton(tooltip:'Actualizar solicitudes',onPressed:_refresh,icon:const Icon(Icons.refresh)),
    ]),body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:760),child:Column(children:[
      Padding(padding:const EdgeInsets.all(20),child:LayoutBuilder(builder:(context,constraints){
        const description=Text('Tus solicitudes y las respuestas del equipo de soporte.');
        final action=FilledButton.icon(onPressed:_create,icon:const Icon(Icons.add),label:const Text('Solicitar ayuda'));
        if(constraints.maxWidth<560){
          return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[description,const SizedBox(height:16),action]);
        }
        return Row(children:[const Expanded(child:description),const SizedBox(width:16),action]);
      })),Expanded(child:data.when(loading:()=>const Center(child:CircularProgressIndicator()),
        error:(e,_)=>_SupportError(error:e,retry:_refresh),data:(result){
          final rows=result['items'] as List;
          return ListView(padding:const EdgeInsets.fromLTRB(20,0,20,24),children:[
            if(rows.isEmpty)const Padding(padding:EdgeInsets.all(24),child:Text('Todavía no tienes solicitudes registradas.')),
            for(final row in rows)Card(margin:const EdgeInsets.only(bottom:12),child:ListTile(contentPadding:const EdgeInsets.all(16),
              title:Text('#${row['number']} · ${row['subject']}'),
              subtitle:Padding(padding:const EdgeInsets.only(top:8),child:Text('${supportStates[row['status']]??row['status']} · ${supportDate(row['created_at'])}')),
              trailing:const Icon(Icons.chevron_right),onTap:()async{
                await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>SupportTicketScreen(ticketId:row['id'] as String)));
                if(mounted)_refresh();
              })),
            Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,spacing:12,runSpacing:8,children:[
              TextButton(onPressed:_page>1?()=>setState(()=>_page--):null,child:const Text('Anterior')),
              Text('Página $_page'),TextButton(onPressed:_page*25<(result['total'] as int)?()=>setState(()=>_page++):null,child:const Text('Siguiente')),
            ]),
          ]);
        })),
    ]))));
  }
}

class NewSupportTicketScreen extends ConsumerStatefulWidget{
  const NewSupportTicketScreen({super.key});
  @override
  ConsumerState<NewSupportTicketScreen> createState()=>_NewSupportTicketScreenState();
}
class _NewSupportTicketScreenState extends ConsumerState<NewSupportTicketScreen>{
  final _form=GlobalKey<FormState>();
  final _subject=TextEditingController(),_description=TextEditingController();
  final _request=List.generate(16,(_)=>Random.secure().nextInt(256).toRadixString(16).padLeft(2,'0')).join();
  String _category='other';String? _error;bool _busy=false;
  @override
  void dispose(){_subject.dispose();_description.dispose();super.dispose();}
  Future<void> _send()async{
    if(_busy||!_form.currentState!.validate())return;
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Enviar solicitud'),
      content:const Text('La solicitud quedará asociada a tu cuenta. Podrás consultar las respuestas en Ayuda y soporte.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Volver')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Confirmar envío'))]));
    if(yes!=true||!mounted)return;
    setState((){_busy=true;_error=null;});
    try{
      final result=await ref.read(localAccountClientProvider).support('/tickets',body:{
        'request_id':_request,'subject':_subject.text.trim(),'description':_description.text.trim(),'category':_category,'confirmed':true,
      });
      if(mounted){setState(()=>_busy=false);WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)Navigator.pop(context,result['id'] as String);});}
    }on ApiException catch(error){if(mounted)setState(()=>_error=error.message);}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  @override
  Widget build(BuildContext context)=>PopScope(canPop:!_busy,child:Scaffold(appBar:AppBar(title:const Text('Solicitar ayuda')),
    body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:650),child:ListView(padding:const EdgeInsets.all(24),children:[
      Text('¿En qué podemos ayudarte?',style:Theme.of(context).textTheme.headlineSmall),const SizedBox(height:12),
      const Text('Describe el problema. No incluyas contraseñas, códigos de acceso ni datos médicos innecesarios.'),const SizedBox(height:24),
      Form(key:_form,child:Column(children:[
        TextFormField(controller:_subject,enabled:!_busy,maxLength:160,decoration:const InputDecoration(labelText:'Asunto'),
          validator:(v)=>v!=null&&v.trim().length>=5?null:'Escribe al menos 5 caracteres'),const SizedBox(height:16),
        DropdownButtonFormField<String>(initialValue:_category,isExpanded:true,decoration:const InputDecoration(labelText:'Categoría'),
          items:[for(final item in supportCategories.entries)DropdownMenuItem(value:item.key,child:Text(item.value))],
          onChanged:_busy?null:(v)=>setState(()=>_category=v??'other')),const SizedBox(height:16),
        TextFormField(controller:_description,enabled:!_busy,maxLength:8000,minLines:4,maxLines:8,decoration:const InputDecoration(labelText:'Descripción'),
          validator:(v)=>v!=null&&v.trim().isNotEmpty?null:'Describe el problema'),
      ])),const SizedBox(height:20),
      if(_error!=null)Padding(padding:const EdgeInsets.only(bottom:16),child:Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
      FilledButton(onPressed:_busy?null:_send,child:Text(_busy?'Enviando…':'Enviar solicitud')),
    ])))));
}

class SupportTicketScreen extends ConsumerStatefulWidget{
  const SupportTicketScreen({super.key,required this.ticketId});
  final String ticketId;
  @override
  ConsumerState<SupportTicketScreen> createState()=>_SupportTicketScreenState();
}
class _SupportTicketScreenState extends ConsumerState<SupportTicketScreen>{
  int _page=1;
  final _reply=TextEditingController();
  bool _sending=false;
  String? _replyError,_replyNotice,_replyRequest,_pendingText;
  @override
  void dispose(){_reply.dispose();super.dispose();}
  void _refresh(){ref.invalidate(supportDetailProvider(widget.ticketId));ref.invalidate(supportRepliesProvider((id:widget.ticketId,page:_page)));}
  Future<void> _sendReply()async{
    final text=_reply.text.trim();
    if(_sending||text.isEmpty||text.length>8000)return;
    if(_replyRequest==null||_pendingText!=text){
      _replyRequest=List.generate(16,(_)=>Random.secure().nextInt(256).toRadixString(16).padLeft(2,'0')).join();
      _pendingText=text;
    }
    setState((){_sending=true;_replyError=null;_replyNotice=null;});
    try{
      final client=ref.read(localAccountClientProvider);
      await client.support('/tickets/${widget.ticketId}/replies',body:{'body':text,'request_id':_replyRequest});
      if(!mounted)return;
      _reply.clear();_replyRequest=null;_pendingText=null;
      setState(()=>_replyNotice='Respuesta enviada.');
      // Consultar el total público para mostrar el mensaje nuevo incluso en hilos largos.
      try{
        final latest=await client.support('/tickets/${widget.ticketId}/replies?page=1&page_size=1');
        if(mounted)setState(()=>_page=max(1,((latest['total'] as int)+24)~/25));
      }on ApiException catch(_){/* El envío ya está confirmado; el refresco muestra su propio error. */}
      if(mounted)_refresh();
    }on ApiException catch(error){if(mounted){setState(()=>_replyError=error.message);if(error.code=='TICKET_CLOSED')_refresh();}}
    finally{if(mounted)setState(()=>_sending=false);}
  }
  @override
  Widget build(BuildContext context){
    final detail=ref.watch(supportDetailProvider(widget.ticketId));
    final replies=ref.watch(supportRepliesProvider((id:widget.ticketId,page:_page)));
    return PopScope(canPop:!_sending,child:Scaffold(appBar:AppBar(title:const Text('Mi solicitud'),actions:[
      IconButton(tooltip:'Actualizar conversación',onPressed:_sending?null:_refresh,icon:const Icon(Icons.refresh)),
    ]),body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:760),child:detail.when(
      loading:()=>const Center(child:CircularProgressIndicator()),error:(e,_)=>_SupportError(error:e,retry:_refresh),
      data:(ticket)=>ListView(padding:const EdgeInsets.all(24),children:[
        Text('#${ticket['number']} · ${ticket['subject']}',style:Theme.of(context).textTheme.headlineSmall),const SizedBox(height:16),
        Wrap(spacing:12,runSpacing:8,children:[
          Chip(label:Text(supportStates[ticket['status']]??ticket['status'] as String)),
          Chip(label:Text(supportCategories[ticket['category']]??ticket['category'] as String)),
        ]),const SizedBox(height:16),Text('Creada: ${supportDate(ticket['created_at'])}'),
        Text('Canal: ${const {'app':'App','email':'Correo','phone':'Teléfono','console':'Consola'}[ticket['channel']]??ticket['channel']}'),
        const SizedBox(height:20),const Text('Tu solicitud',style:TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),
        SelectableText(ticket['description'] as String),const Divider(height:40),
        Text('Conversación',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:16),
        replies.when(loading:()=>const Center(child:CircularProgressIndicator()),error:(e,_)=>_SupportError(error:e,retry:_refresh),data:(result)=>Column(children:[
          if((result['items'] as List).isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('Todavía no hay respuestas.')),
          for(final reply in result['items'] as List)Card(margin:const EdgeInsets.only(bottom:12),child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text(reply['author_type']=='user'?'Tú · ${reply['author_name']}':reply['author_name'] as String,style:const TextStyle(fontWeight:FontWeight.bold)),
            Text(supportDate(reply['created_at']),style:Theme.of(context).textTheme.bodySmall),const SizedBox(height:12),
            SelectableText(reply['body'] as String),
          ]))),
          Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,spacing:12,runSpacing:8,children:[
            TextButton(onPressed:_page>1?()=>setState(()=>_page--):null,child:const Text('Anterior')),
            Text('Página $_page'),TextButton(onPressed:_page*25<(result['total'] as int)?()=>setState(()=>_page++):null,child:const Text('Siguiente')),
          ]),
        ])),
        const SizedBox(height:24),
        if(_replyNotice!=null)Padding(padding:const EdgeInsets.only(bottom:12),child:Text(_replyNotice!)),
        if(_replyError!=null)Padding(padding:const EdgeInsets.only(bottom:12),child:Text(_replyError!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
        if(ticket['status']=='closed')...[
          const Text('Este ticket está cerrado. Para continuar, crea una nueva solicitud.'),
          if(_reply.text.isNotEmpty)...[const SizedBox(height:12),const Text('Tu mensaje no se envió:'),SelectableText(_reply.text)],
        ]else...[
          TextField(controller:_reply,enabled:!_sending,minLines:3,maxLines:6,maxLength:8000,
            decoration:const InputDecoration(labelText:'Escribe tu respuesta',helperText:'No incluyas contraseñas ni códigos de acceso.'),
            onChanged:(_)=>setState(()=>_replyNotice=null)),
          const SizedBox(height:12),FilledButton.icon(onPressed:_sending||_reply.text.trim().isEmpty?null:_sendReply,
            icon:_sending?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.send_outlined),
            label:Text(_sending?'Enviando…':'Enviar respuesta')),
        ],
      ]),
    )))));
  }
}

class _SupportError extends StatelessWidget{
  const _SupportError({required this.error,required this.retry});
  final Object error;final VoidCallback retry;
  @override
  Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
    Text(error is ApiException?(error as ApiException).message:'No se pudo consultar la solicitud.'),
    TextButton(onPressed:retry,child:const Text('Reintentar')),
  ]));
}
