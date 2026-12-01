import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/local_account_client.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/adaptive_layout.dart';
import '../../auth/application/auth_controller.dart';
import '../application/local_care_provider.dart';
import '../../health/presentation/simulated_vitals_card.dart';

class LocalCareScreen extends ConsumerWidget {
  const LocalCareScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final people = ref.watch(localCareProvider);
    return Scaffold(
      appBar: AppBar(
          title: const Text('Mi círculo de cuidado', maxLines: 2),
          actions: [
            IconButton(
                tooltip: 'Actualizar círculo',
                onPressed: () => ref.invalidate(localCareProvider),
                icon: const Icon(Icons.refresh)),
          ]),
      body: people.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
            message: error is ApiException
                ? error.message
                : 'No se pudo cargar tu círculo.',
            onRetry: () => ref.invalidate(localCareProvider)),
        data: (items) => PageBody(
            maxWidth: double.infinity,
            child: ListView(
                padding: EdgeInsets.all(
                    MediaQuery.sizeOf(context).width >= 1000 ? 36 : 24),
                children: [
                  Text('Hola, ${user?.fullName ?? ''}',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 12),
                  const Text(
                      'Personas de tu círculo y tu relación con cada una.'),
                  const SizedBox(height: 24),
                  if (items.isEmpty)
                    const Card(
                        child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Column(
                              children: [
                                Icon(Icons.groups_outlined, size: 44),
                                SizedBox(height: 12),
                                Text('Aún no has agregado un adulto mayor'),
                                SizedBox(height: 8),
                                Text(
                                    'Puedes crear su ficha sin correo ni contraseña.',
                                    textAlign: TextAlign.center),
                              ],
                            ))),
                  for (final person in items)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: LayoutBuilder(builder: (context, constraints) {
                          final width = constraints.maxWidth >= 760
                              ? (constraints.maxWidth - 20) / 2
                              : constraints.maxWidth;
                          return Wrap(spacing: 20, runSpacing: 16, children: [
                            SizedBox(
                                width: width,
                                child: Card(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.all(20),
                                      leading: width < 360
                                          ? null
                                          : const CircleAvatar(
                                              child:
                                                  Icon(Icons.person_outline)),
                                      title: Text(person['full_name'] as String,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold)),
                                      subtitle: Padding(
                                          padding:
                                              const EdgeInsets.only(top: 6),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                  'Tu relación: ${careRoleLabel(person['role'] as String)}'),
                                              if (person['role'] == 'family' &&
                                                  person['is_owner'] == true)
                                                Text(_accessLabel(
                                                    person['access'] as Map?)),
                                              if ((person['circle'] as List?)
                                                      ?.isNotEmpty ==
                                                  true) ...[
                                                const SizedBox(height: 12),
                                                const Text('Círculo de cuidado',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold)),
                                                for (final member
                                                    in person['circle'] as List)
                                                  Text(
                                                      '${member['name']} · ${careRoleLabel(member['role'] as String)}'),
                                              ],
                                              if (person['role'] == 'family' &&
                                                  person['is_owner'] == true &&
                                                  (person['access']
                                                          as Map?)?['state'] !=
                                                      'enabled') ...[
                                                const SizedBox(height: 12),
                                                OutlinedButton.icon(
                                                  onPressed: (person['access']
                                                                  as Map?)?[
                                                              'delivery_status'] ==
                                                          'queued'
                                                      ? null
                                                      : () async {
                                                          final sent = await showDialog<
                                                                  bool>(
                                                              context: context,
                                                              builder: (_) =>
                                                                  LocalInviteAccessDialog(
                                                                      person:
                                                                          person));
                                                          if (sent == true)
                                                            ref.invalidate(
                                                                localCareProvider);
                                                        },
                                                  icon: const Icon(
                                                      Icons.mail_outline),
                                                  label: Text((person['access']
                                                                  as Map?)?[
                                                              'state'] ==
                                                          'invited'
                                                      ? 'Enviar otra invitación'
                                                      : 'Habilitar acceso'),
                                                ),
                                              ],
                                            ],
                                          )),
                                    ))),
                            SizedBox(
                                width: width,
                                child: SimulatedVitalsCard(
                                    patientId: person['patient_id'] as String,
                                    patientName:
                                        person['full_name'] as String)),
                          ]);
                        })),
                  const SizedBox(height: 20),
                  Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.icon(
                          onPressed: () => context.push('/patients/create'),
                          icon: const Icon(Icons.person_add_alt_1),
                          label: const Text('Agregar adulto mayor'))),
                ])),
      ),
    );
  }
}

String careRoleLabel(String role) => switch (role) {
      'caregiver' => 'Cuidadora',
      'elder' => 'Adulto mayor',
      'doctor' => 'Médico',
      _ => 'Familiar'
    };

String _accessLabel(Map? access) {
  if (access?['state'] == 'enabled') return 'Cuenta de acceso habilitada';
  if (access?['state'] == 'expired') return 'La invitación venció';
  if (access?['state'] == 'invited') {
    return switch (access?['delivery_status']) {
      'queued' => 'Enviando invitación…',
      'sent' => 'Invitación enviada. Pendiente de activación.',
      _ => 'No se pudo enviar la invitación. Puedes intentarlo nuevamente.',
    };
  }
  return 'Ficha sin cuenta de acceso';
}

class LocalInviteAccessDialog extends ConsumerStatefulWidget {
  const LocalInviteAccessDialog({super.key, required this.person});
  final Map<String, dynamic> person;
  @override
  ConsumerState<LocalInviteAccessDialog> createState() =>
      _LocalInviteAccessDialogState();
}

class _LocalInviteAccessDialogState
    extends ConsumerState<LocalInviteAccessDialog> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _request = List.generate(16,
          (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'))
      .join();
  bool _sending = false;
  String? _error;
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || !_form.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(localAccountClientProvider)
          .call('/patients/${widget.person['patient_id']}/access', body: {
        'email': _email.text.trim(),
        'request_id': _request,
        'confirmed': true,
      });
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Habilitar acceso'),
        content: SizedBox(
            width: 400,
            child: Form(
                key: _form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                        'Enviaremos a ${widget.person['full_name']} un enlace para crear su contraseña. Su ficha y tu vínculo Familiar se conservarán.'),
                    const SizedBox(height: 20),
                    TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                            labelText: 'Correo para el adulto mayor',
                            helperText: 'Debe ser diferente al de tu cuenta.'),
                        validator: (value) =>
                            value != null && value.contains('@')
                                ? null
                                : 'Escribe un correo válido'),
                    const SizedBox(height: 12),
                    const Text(
                        'El enlace es válido por 48 horas. En esta presentación debe abrirse en este computador.'),
                    if (_error != null)
                      Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(_error!,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error))),
                  ],
                ))),
        actions: [
          TextButton(
              onPressed: _sending ? null : () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: _sending ? null : _send,
              child: Text(_sending ? 'Solicitando…' : 'Enviar invitación')),
        ],
      );
}

class LocalAddAdultScreen extends ConsumerStatefulWidget {
  const LocalAddAdultScreen({super.key});
  @override
  ConsumerState<LocalAddAdultScreen> createState() =>
      _LocalAddAdultScreenState();
}

class _LocalAddAdultScreenState extends ConsumerState<LocalAddAdultScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _requestId = List.generate(16,
          (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'))
      .join();
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(localAccountClientProvider).call('/patients', body: {
        'full_name': _name.text.trim(),
        'request_id': _requestId,
      });
      ref.invalidate(localCareProvider);
      await ref.read(authControllerProvider.notifier).refreshProfile();
      if (mounted) {
        showAppSnackBar(
            context, 'Adulto mayor agregado. Tu relación es Familiar.');
        context.go('/home');
      }
    } on ApiException catch (error) {
      if (mounted) showAppSnackBar(context, error.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Agregar adulto mayor')),
        body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                        'Crea su ficha de cuidado. No necesita una cuenta, correo ni contraseña.'),
                    const SizedBox(height: 24),
                    TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 120,
                        decoration: const InputDecoration(
                            labelText: 'Nombre del adulto mayor',
                            prefixIcon: Icon(Icons.person_outline)),
                        validator: (value) =>
                            value != null && value.trim().length >= 2
                                ? null
                                : 'Escribe el nombre del adulto mayor'),
                    const SizedBox(height: 16),
                    const Card(
                        child: ListTile(
                            leading: Icon(Icons.family_restroom),
                            title: Text('Tu relación'),
                            subtitle: Text('Familiar'))),
                    const SizedBox(height: 24),
                    FilledButton(
                        onPressed: _saving ? null : _save,
                        child: Text(
                            _saving ? 'Guardando…' : 'Agregar adulto mayor')),
                  ],
                ))),
      );
}
