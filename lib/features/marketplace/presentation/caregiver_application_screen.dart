import 'dart:convert';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/local_account_client.dart';
import '../../../core/network/live_updates.dart';
import '../../../core/network/api_client.dart';
import '../../auth/application/auth_controller.dart';
import 'care_requests_screen.dart';

final caregiverApplicationProvider =
    FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
  final id = ref.watch(currentUserProvider.select((user) => user?.userId));
  if (id == null || id.startsWith('u-')) return null;
  return liveRead(ref, () async {
    final data =
        await ref.watch(localAccountClientProvider).call('/caregiver-profile');
    return data['profile'] == null
        ? null
        : Map<String, dynamic>.from(data['profile'] as Map);
  });
});

class CaregiverApplicationScreen extends ConsumerStatefulWidget {
  const CaregiverApplicationScreen(
      {super.key, this.selectFiles, this.profession = 'caregiver'});
  final String profession;
  final Future<List<XFile>> Function()? selectFiles;
  @override
  ConsumerState<CaregiverApplicationScreen> createState() =>
      _CaregiverApplicationScreenState();
}

class _CaregiverApplicationScreenState
    extends ConsumerState<CaregiverApplicationScreen> {
  final _form = GlobalKey<FormState>();
  final _zone = TextEditingController(),
      _specialties = TextEditingController(),
      _languages = TextEditingController(text: 'Español');
  final _files = <Map<String, String>>[];
  final _registration = TextEditingController();
  bool get _doctor => widget.profession == 'doctor';
  bool _busy = false, _confirmed = false;
  String? _error;
  @override
  void dispose() {
    _registration.dispose();
    _zone.dispose();
    _specialties.dispose();
    _languages.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() => _error = null);
    try {
      final chosen = await (widget.selectFiles?.call() ??
          openFiles(acceptedTypeGroups: [
            const XTypeGroup(
                label: 'Certificados',
                extensions: ['pdf', 'png', 'jpg', 'jpeg'])
          ]));
      if (!mounted) return;
      if (_files.length + chosen.length > 3) {
        setState(() => _error = 'Puedes adjuntar hasta 3 certificados.');
        return;
      }
      final incoming = <Map<String, String>>[];
      for (final file in chosen) {
        if (await file.length() > 1024 * 1024) {
          if (mounted)
            setState(() => _error = 'Cada certificado debe pesar hasta 1 MB.');
          return;
        }
        incoming.add({
          'filename': file.name,
          'data': base64Encode(await file.readAsBytes())
        });
      }
      if (mounted) setState(() => _files.addAll(incoming));
    } catch (_) {
      if (mounted)
        setState(() => _error =
            'No se pudieron leer los archivos. Intenta seleccionarlos nuevamente.');
    }
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (_files.isEmpty || !_confirmed) {
      setState(() =>
          _error = 'Adjunta al menos un certificado y confirma el envío.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(localAccountClientProvider)
          .call('/caregiver-profile', body: {
        'profession': widget.profession,
        if (_doctor) 'registration_number': _registration.text.trim(),
        'zone': _zone.text.trim(),
        'specialties': _specialties.text
            .split(',')
            .map((v) => v.trim())
            .where((v) => v.isNotEmpty)
            .toList(),
        'languages': _languages.text
            .split(',')
            .map((v) => v.trim())
            .where((v) => v.isNotEmpty)
            .toList(),
        'certificates':
            _files.map((file) => Map<String, String>.from(file)).toList(),
        'confirmed': true,
      });
      if (mounted) {
        setState(() => _files.clear());
        ref.invalidate(caregiverApplicationProvider);
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final local = user != null && !user.userId.startsWith('u-');
    final profile = ref.watch(caregiverApplicationProvider);
    return Scaffold(
        appBar: AppBar(
            title: Text(
                _doctor ? 'Mi perfil de médico' : 'Mi perfil de cuidadora'),
            actions: [
              IconButton(
                  tooltip: 'Actualizar estado',
                  onPressed: _busy
                      ? null
                      : () => ref.invalidate(caregiverApplicationProvider),
                  icon: const Icon(Icons.refresh)),
            ]),
        body: Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: !local
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                      'Entra con una cuenta creada desde la app para solicitar tu perfil de cuidadora.'))
              : profile.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(e is ApiException
                            ? e.message
                            : 'No se pudo consultar tu perfil.'),
                        TextButton(
                            onPressed: () =>
                                ref.invalidate(caregiverApplicationProvider),
                            child: const Text('Reintentar')),
                      ])),
                  data: (value) => value == null
                      ? _application(user.fullName)
                      : (value['profession'] ?? 'caregiver') !=
                              widget.profession
                          ? _otherProfession(
                              value['profession'] as String? ?? 'caregiver')
                          : _status(value)),
        )));
  }

  Widget _otherProfession(String profession) {
    final medical = profession == 'doctor';
    final label = medical ? 'médico' : 'cuidador';
    return ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.badge_outlined, size: 56),
      const SizedBox(height: 20),
      Text('Tu perfil registrado es de $label',
          style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 16),
      Text(medical
          ? 'Esta cuenta tiene una postulación médica. No tiene una postulación de cuidador.'
          : 'Esta cuenta tiene un perfil de cuidador. No tiene una postulación médica.'),
      const SizedBox(height: 12),
      const Text(
          'Actualmente se admite un perfil profesional por cuenta. Puedes consultar el estado de tu perfil existente.'),
      const SizedBox(height: 24),
      FilledButton(
          onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute<void>(
                  builder: (_) =>
                      CaregiverApplicationScreen(profession: profession))),
          child: Text('Ver mi perfil de $label')),
    ]);
  }

  Widget _status(Map<String, dynamic> profile) {
    final status = profile['status'];
    final rejected = status == 'rejected';
    final actualDoctor = profile['profession'] == 'doctor';
    final approved = status == 'approved';
    return ListView(padding: const EdgeInsets.all(24), children: [
      Icon(
          approved
              ? Icons.verified_outlined
              : status == 'suspended'
                  ? Icons.pause_circle_outline
                  : Icons.pending_actions,
          size: 56),
      const SizedBox(height: 20),
      Text(
          approved
              ? 'Perfil aprobado'
              : rejected
                  ? 'Postulación rechazada'
                  : status == 'suspended'
                      ? 'Perfil suspendido'
                      : 'Perfil pendiente de revisión',
          style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      Text(profile['name'] as String),
      Text(actualDoctor ? 'Perfil médico' : 'Perfil de cuidadora'),
      if (actualDoctor)
        Text(
            'Registro profesional: ${profile['registration_number'] ?? 'Sin informar'}'),
      const SizedBox(height: 12),
      Text(approved
          ? 'Tu perfil está disponible en el marketplace.'
          : rejected
              ? 'La postulación no fue aprobada. Tu cuenta se conserva.'
              : status == 'suspended'
                  ? 'Tu cuenta se conserva. Tu perfil no está visible en el marketplace.'
                  : 'El equipo revisará tus datos y certificados antes de publicar el perfil.'),
      if (profile['suspension_reason'] != null)
        Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text('Motivo: ${profile['suspension_reason']}')),
      const SizedBox(height: 24),
      Text('Zona: ${profile['zone']}'),
      if (approved)
        Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: FilledButton.icon(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => const CareRequestsScreen())),
                icon: const Icon(Icons.group_add_outlined),
                label: const Text('Ver solicitudes de cuidado'))),
      Text('Especialidades: ${(profile['specialties'] as List).join(', ')}'),
      Text('Idiomas: ${(profile['languages'] as List).join(', ')}'),
      const SizedBox(height: 24),
      const Text('Tus certificados',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      for (final file in profile['certificates'] as List)
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(file['verified'] == true
                ? Icons.verified_outlined
                : Icons.description_outlined),
            title: Text(file['filename'] as String),
            subtitle: Text(file['verified'] == true
                ? 'Verificado'
                : 'Pendiente de verificación')),
      const SizedBox(height: 16),
      OutlinedButton.icon(
          onPressed: () => ref.invalidate(caregiverApplicationProvider),
          icon: const Icon(Icons.refresh),
          label: const Text('Actualizar estado')),
    ]);
  }

  Widget _application(String name) =>
      ListView(padding: const EdgeInsets.all(24), children: [
        Text(
            _doctor
                ? 'Solicita tu perfil de médico'
                : 'Ofrece servicios de cuidado',
            style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        Text(name),
        const SizedBox(height: 12),
        Text(_doctor
            ? 'Adjunta un documento que acredite tu profesión. Administración revisará los antecedentes; no es una validación automática contra un registro externo.'
            : 'Completa tu perfil profesional. Tu cuenta ya existe; el perfil aparecerá en el marketplace solo después de su aprobación.'),
        const SizedBox(height: 24),
        Form(
            key: _form,
            child: Column(children: [
              if (_doctor) ...[
                TextFormField(
                    controller: _registration,
                    maxLength: 60,
                    enabled: !_busy,
                    decoration: const InputDecoration(
                        labelText: 'Número de registro profesional',
                        helperText:
                            'Se revisará junto con el documento adjunto.'),
                    validator: (v) => v != null &&
                            RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9.-]{2,59}$')
                                .hasMatch(v.trim())
                        ? null
                        : 'Indica un registro válido (3–60 caracteres)'),
                const SizedBox(height: 16)
              ],
              TextFormField(
                  controller: _zone,
                  maxLength: 80,
                  enabled: !_busy,
                  decoration:
                      const InputDecoration(labelText: 'Zona de atención'),
                  validator: (v) => v != null && v.trim().length >= 2
                      ? null
                      : 'Indica tu zona'),
              const SizedBox(height: 16),
              TextFormField(
                  controller: _specialties,
                  maxLength: 600,
                  enabled: !_busy,
                  decoration: InputDecoration(
                      labelText: 'Especialidades',
                      helperText: _doctor
                          ? 'Separa con comas. Ej.: Medicina general, Geriatría'
                          : 'Separa con comas. Ej.: Acompañamiento, Movilidad'),
                  validator: _listValid),
              const SizedBox(height: 16),
              TextFormField(
                  controller: _languages,
                  maxLength: 600,
                  enabled: !_busy,
                  decoration: const InputDecoration(
                      labelText: 'Idiomas', helperText: 'Separa con comas'),
                  validator: _listValid),
            ])),
        const SizedBox(height: 24),
        const Text('Certificados',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 8),
        const Text(
            'Adjunta de 1 a 3 archivos PDF, PNG o JPG, de hasta 1 MB cada uno. Subirlos no significa que estén verificados.'),
        for (var index = 0; index < _files.length; index++)
          ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_files[index]['filename']!),
              trailing: IconButton(
                  tooltip: 'Quitar archivo',
                  onPressed: _busy
                      ? null
                      : () => setState(() => _files.removeAt(index)),
                  icon: const Icon(Icons.close))),
        const SizedBox(height: 12),
        OutlinedButton.icon(
            onPressed: _busy || _files.length >= 3 ? null : _pick,
            icon: const Icon(Icons.attach_file),
            label: const Text('Adjuntar certificados')),
        const SizedBox(height: 16),
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _confirmed,
            onChanged:
                _busy ? null : (v) => setState(() => _confirmed = v ?? false),
            title: const Text(
                'Revisé los datos y confirmo el envío para revisión.')),
        if (_error != null)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(_error!,
                  style:
                      TextStyle(color: Theme.of(context).colorScheme.error))),
        FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? 'Enviando…' : 'Enviar postulación')),
      ]);
  String? _listValid(String? value) {
    final parts = (value ?? '')
        .split(',')
        .map((v) => v.trim())
        .where((v) => v.isNotEmpty)
        .toList();
    return parts.isNotEmpty &&
            parts.length <= 10 &&
            parts.every((v) => v.length >= 2 && v.length <= 60)
        ? null
        : 'Indica de 1 a 10 opciones, de 2 a 60 caracteres cada una';
  }
}
