import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/widgets/adaptive_layout.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/local_account_client.dart';
import '../../../core/network/live_updates.dart';
import '../../auth/application/auth_controller.dart';
import '../../patients/application/local_care_provider.dart';

final careRequestsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final id = ref.watch(currentUserProvider.select((user) => user?.userId));
  if (id == null || id.startsWith('u-')) return [];
  return liveRead(ref, () async {
    final data =
        await ref.watch(localAccountClientProvider).call('/care-requests');
    return (data['items'] as List)
        .map((r) => Map<String, dynamic>.from(r as Map))
        .toList();
  });
});

final careRequestOptionsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, profileId) async {
  final id = ref.watch(currentUserProvider.select((user) => user?.userId));
  if (id == null || id.startsWith('u-'))
    return {'state': 'sign_in', 'eligible_patients': []};
  return liveRead(ref, () async {
    final result = await ref
        .watch(localAccountClientProvider)
        .call('/care-requests?caregiver_id=$profileId');
    return Map<String, dynamic>.from(result['request_options'] as Map);
  });
});

String careRequestStatus(Map<String, dynamic> options) =>
    switch (options['state']) {
      'own_profile' =>
        'Este es tu perfil profesional. No puedes enviarte una solicitud de cuidado.',
      'linked' =>
        'Este profesional ya participa en el cuidado de tus adultos mayores.',
      'pending' =>
        'Ya hay una solicitud pendiente para este profesional. Puedes consultarla en Solicitudes de cuidado.',
      'no_patients' =>
        'Solo el familiar responsable de una ficha puede solicitar cuidado para ese adulto mayor.',
      'sign_in' =>
        'Inicia sesión con tu cuenta para consultar si puedes solicitar cuidado.',
      _ => 'Este perfil no recibe nuevas solicitudes en este momento.',
    };

class CareRequestAction extends ConsumerWidget {
  const CareRequestAction(
      {super.key,
      required this.profileId,
      required this.name,
      this.profession = 'caregiver',
      this.acceptsRequests = true});
  final String profileId, name, profession;
  final bool acceptsRequests;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!acceptsRequests)
      return const Text('Este perfil aún no recibe solicitudes desde la app.');
    return ref.watch(careRequestOptionsProvider(profileId)).when(
          loading: () => const Text('Comprobando vínculo de cuidado…'),
          error: (_, __) => TextButton.icon(
              onPressed: () =>
                  ref.invalidate(careRequestOptionsProvider(profileId)),
              icon: const Icon(Icons.refresh),
              label: const Text('Volver a comprobar el vínculo')),
          data: (options) {
            final linked = (options['linked_patients'] as List? ?? []);
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (linked.isNotEmpty)
                    Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                            'Ya participa en el cuidado de: ${linked.map((p) => p['full_name']).join(', ')}.')),
                  if (options['state'] == 'available')
                    FilledButton.icon(
                        icon: const Icon(Icons.group_add_outlined),
                        label: Text(linked.isNotEmpty
                            ? 'Solicitar para otro adulto mayor'
                            : profession == 'doctor'
                                ? 'Solicitar vínculo médico'
                                : 'Solicitar cuidado'),
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                                builder: (_) => CareRequestFormScreen(
                                    caregiverId: profileId,
                                    caregiverName: name,
                                    profession: profession))))
                  else if (linked.isEmpty || options['state'] != 'linked')
                    Text(careRequestStatus(options)),
                ]);
          },
        );
  }
}

class CareRequestsScreen extends ConsumerStatefulWidget {
  const CareRequestsScreen({super.key});
  @override
  ConsumerState<CareRequestsScreen> createState() => _CareRequestsScreenState();
}

class _CareRequestsScreenState extends ConsumerState<CareRequestsScreen> {
  bool _busy = false;
  String? _error;
  Future<void> _decide(Map<String, dynamic> row, String decision) async {
    final accepted = decision == 'accepted';
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title:
                  Text(accepted ? 'Aceptar solicitud' : 'Rechazar solicitud'),
              content: Text(accepted
                  ? 'Participarás como ${row['profession'] == 'doctor' ? 'Médico' : 'Cuidadora'} en el círculo de ${row['patient_name']}. El familiar conservará su vínculo.'
                  : 'No se creará un vínculo con ${row['patient_name']}.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Volver')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(accepted
                        ? 'Confirmar aceptación'
                        : 'Confirmar rechazo'))
              ],
            ));
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(localAccountClientProvider)
          .call('/care-requests/${row['id']}', method: 'PATCH', body: {
        'decision': decision,
        'version': row['version'],
        'confirmed': true,
      });
      ref.invalidate(localCareProvider);
      await ref.read(authControllerProvider.notifier).refreshProfile();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        ref.invalidate(careRequestsProvider);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(careRequestsProvider);
    return Scaffold(
        appBar: AppBar(title: const Text('Solicitudes de cuidado'), actions: [
          IconButton(
              tooltip: 'Actualizar solicitudes',
              onPressed:
                  _busy ? null : () => ref.invalidate(careRequestsProvider),
              icon: const Icon(Icons.refresh)),
        ]),
        body: PageBody(
            maxWidth: 900,
            child: requests.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(e is ApiException
                          ? e.message
                          : 'No se pudieron consultar las solicitudes.'),
                      TextButton(
                          onPressed: () => ref.invalidate(careRequestsProvider),
                          child: const Text('Reintentar')),
                    ])),
                data: (rows) =>
                    ListView(padding: const EdgeInsets.all(24), children: [
                      if (_error != null)
                        Text(_error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                      if (rows.isEmpty)
                        const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                                'Todavía no tienes solicitudes de cuidado.')),
                      for (final row in rows)
                        Card(
                            child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          row['direction'] == 'received'
                                              ? 'Solicitud recibida'
                                              : 'Solicitud enviada',
                                          style: TextStyle(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary)),
                                      const SizedBox(height: 8),
                                      Text(row['patient_name'] as String,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge),
                                      Text(
                                          'Familiar: ${row['requester_name']}'),
                                      Text(
                                          '${row['profession'] == 'doctor' ? 'Médico' : 'Cuidadora'}: ${row['caregiver_name']}'),
                                      const SizedBox(height: 12),
                                      Text(row['message'] as String),
                                      const SizedBox(height: 12),
                                      Text(
                                          switch (row['status']) {
                                            'accepted' =>
                                              'Aceptada · Vínculo de ${row['profession'] == 'doctor' ? 'Médico' : 'Cuidadora'} creado',
                                            'rejected' =>
                                              'Rechazada · Sin vínculo',
                                            _ => 'Pendiente de respuesta'
                                          },
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold)),
                                      if (row['can_decide'] == true)
                                        Padding(
                                            padding:
                                                const EdgeInsets.only(top: 16),
                                            child: Wrap(
                                                spacing: 12,
                                                runSpacing: 8,
                                                children: [
                                                  FilledButton(
                                                      onPressed: _busy
                                                          ? null
                                                          : () => _decide(
                                                              row, 'accepted'),
                                                      child: const Text(
                                                          'Aceptar')),
                                                  OutlinedButton(
                                                      onPressed: _busy
                                                          ? null
                                                          : () => _decide(
                                                              row, 'rejected'),
                                                      child: const Text(
                                                          'Rechazar')),
                                                ])),
                                    ]))),
                    ]))));
  }
}

class CareRequestFormScreen extends ConsumerStatefulWidget {
  const CareRequestFormScreen(
      {super.key,
      required this.caregiverId,
      required this.caregiverName,
      this.profession = 'caregiver'});
  final String profession;
  final String caregiverId, caregiverName;
  @override
  ConsumerState<CareRequestFormScreen> createState() =>
      _CareRequestFormScreenState();
}

class _CareRequestFormScreenState extends ConsumerState<CareRequestFormScreen> {
  final _form = GlobalKey<FormState>();
  final _message = TextEditingController();
  final _request = List.generate(16,
          (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'))
      .join();
  String? _patient, _error;
  bool _busy = false, _sent = false;
  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send(List<Map<String, dynamic>> people) async {
    if (_busy || !_form.currentState!.validate()) return;
    final person = people.firstWhere((row) => row['patient_id'] == _patient);
    final patientId = person['patient_id'] as String;
    final message = _message.text.trim();
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Enviar solicitud de cuidado'),
                content: Text(
                    'Compartirás el nombre de ${person['full_name']} y tu mensaje con ${widget.caregiverName}. El vínculo solo se creará si acepta.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Volver')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Confirmar envío'))
                ]));
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(localAccountClientProvider).call('/care-requests', body: {
        'caregiver_id': widget.caregiverId,
        'patient_id': patientId,
        'request_id': _request,
        'message': message,
        'confirmed': true
      });
      ref.invalidate(careRequestsProvider);
      ref.invalidate(careRequestOptionsProvider(widget.caregiverId));
      if (mounted) setState(() => _sent = true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
      if (['ALREADY_LINKED', 'REQUEST_PENDING', 'SELF_REQUEST']
          .contains(error.code)) {
        ref.invalidate(careRequestOptionsProvider(widget.caregiverId));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = ref.watch(careRequestOptionsProvider(widget.caregiverId));
    return Scaffold(
        appBar: AppBar(
            title: Text(widget.profession == 'doctor'
                ? 'Solicitar vínculo médico'
                : 'Solicitar cuidado')),
        body: options.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
              child: Text(e is ApiException
                  ? e.message
                  : 'No se pudo consultar tu círculo.')),
          data: (options) {
            final eligible = (options['eligible_patients'] as List? ?? [])
                .map((row) => Map<String, dynamic>.from(row as Map))
                .toList();
            if (!eligible.any((p) => p['patient_id'] == _patient))
              _patient = null;
            return Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child:
                        ListView(padding: const EdgeInsets.all(24), children: [
                      Text(widget.caregiverName,
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 16),
                      if (_sent) ...[
                        const Text(
                            'Solicitud enviada. El profesional debe aceptarla para incorporarse al círculo.'),
                        const SizedBox(height: 16),
                        FilledButton(
                            onPressed: () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const CareRequestsScreen())),
                            child: const Text('Ver mis solicitudes')),
                      ] else if (eligible.isEmpty)
                        Text(careRequestStatus(options))
                      else
                        Form(
                            key: _form,
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  DropdownButtonFormField<String>(
                                      key: ValueKey(eligible
                                          .map((p) => p['patient_id'])
                                          .join('|')),
                                      initialValue: _patient,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                          labelText: 'Adulto mayor'),
                                      items: [
                                        for (final p in eligible)
                                          DropdownMenuItem(
                                              value: p['patient_id'] as String,
                                              child: Text(
                                                  p['full_name'] as String))
                                      ],
                                      onChanged: _busy
                                          ? null
                                          : (value) =>
                                              setState(() => _patient = value),
                                      validator: (value) => value == null
                                          ? 'Selecciona un adulto mayor'
                                          : null),
                                  const SizedBox(height: 20),
                                  TextFormField(
                                      controller: _message,
                                      maxLength: 1000,
                                      maxLines: 4,
                                      enabled: !_busy,
                                      decoration: const InputDecoration(
                                          labelText:
                                              'Mensaje para el profesional',
                                          helperText:
                                              'Describe el apoyo que buscas. Evita datos médicos o personales innecesarios.'),
                                      validator: (value) => value != null &&
                                              value.trim().length >= 5
                                          ? null
                                          : 'Escribe al menos 5 caracteres'),
                                  if (_error != null)
                                    Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12),
                                        child: Text(_error!,
                                            style: TextStyle(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .error))),
                                  FilledButton(
                                      onPressed:
                                          _busy ? null : () => _send(eligible),
                                      child: Text(_busy
                                          ? 'Enviando…'
                                          : 'Enviar solicitud')),
                                ])),
                    ])));
          },
        ));
  }
}
