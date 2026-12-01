import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/local_account_client.dart';
import '../application/auth_controller.dart';

// Memoria de esta ejecución, nunca almacenamiento del navegador.
final localInviteTokenProvider = StateProvider<String?>((ref) => null);

class LocalAcceptInviteScreen extends ConsumerStatefulWidget {
  const LocalAcceptInviteScreen({super.key, this.token});
  final String? token;
  @override
  ConsumerState<LocalAcceptInviteScreen> createState() => _LocalAcceptInviteScreenState();
}

class _LocalAcceptInviteScreenState extends ConsumerState<LocalAcceptInviteScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String _token = '';
  Map<String, dynamic>? _info;
  String? _error;
  bool _loading = true, _saving = false, _done = false, _obscure = true;

  @override
  void initState() {
    super.initState();
    _token = widget.token ?? ref.read(localInviteTokenProvider) ?? '';
    if (widget.token != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(localInviteTokenProvider.notifier).state = _token;
        context.go('/activar-acceso');
      });
    }
    _inspect();
  }

  @override
  void dispose() { _password.dispose(); _confirm.dispose(); super.dispose(); }

  Future<void> _inspect() async {
    if (_token.isEmpty) {
      setState(() { _error = 'Abre el enlace de invitación que recibiste por correo.'; _loading = false; });
      return;
    }
    try {
      final info = await ref.read(localAccountClientProvider).call('/invitations/inspect', body: {'token': _token}, public: true);
      if (mounted) setState(() => _info = info);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _activate() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; });
    try {
      await ref.read(localAccountClientProvider).call('/invitations/accept',
        body: {'token': _token, 'password': _password.text}, public: true);
      ref.read(localInviteTokenProvider.notifier).state = null;
      _token = '';
      _password.clear(); _confirm.clear();
      if (mounted) setState(() => _done = true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _login() async {
    ref.read(localInviteTokenProvider.notifier).state = null;
    await ref.read(authControllerProvider.notifier).logout();
    if (mounted) context.go('/login?email=${Uri.encodeComponent(_info?['email'] as String? ?? '')}');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Activar acceso a AgeCare')),
    body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 500),
      child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: _loading
        ? const CircularProgressIndicator() : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_done) ...[
            const Icon(Icons.verified, size: 60),
            const SizedBox(height: 16),
            const Text('Tu cuenta ya está activada', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text('Inicia sesión con ${_info?['email']} y la contraseña que acabas de crear.'),
          ] else if (_info != null) ...[
            Text(_info!['full_name'] as String, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(_info!['email'] as String),
            const SizedBox(height: 12),
            const Text('Crearás tu propio acceso, vinculado a la ficha que ya preparó tu familiar.'),
            const SizedBox(height: 24),
            Form(key: _form, child: Column(children: [
              TextFormField(controller: _password, obscureText: _obscure, maxLength: 128,
                decoration: InputDecoration(labelText: 'Crea tu contraseña', suffixIcon: IconButton(
                  tooltip: _obscure ? 'Mostrar contraseña' : 'Ocultar contraseña',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility))),
                validator: (value) => value != null && value.length >= 8 &&
                    value.contains(RegExp(r'[a-zA-Z]')) && value.contains(RegExp(r'[0-9]'))
                    ? null : 'Usa al menos 8 caracteres, letras y números'),
              const SizedBox(height: 16),
              TextFormField(controller: _confirm, obscureText: _obscure,
                decoration: const InputDecoration(labelText: 'Repite tu contraseña'),
                validator: (value) => value == _password.text ? null : 'Las contraseñas deben coincidir'),
            ])),
            const SizedBox(height: 24),
            FilledButton(onPressed: _saving ? null : _activate,
              child: Text(_saving ? 'Activando…' : 'Crear mi cuenta')),
          ],
          if (_error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          if (_done || _info == null) Padding(padding: const EdgeInsets.only(top: 24),
            child: FilledButton(onPressed: _login, child: const Text('Ir a iniciar sesión'))),
        ]),
      ),
    )),
  );
}
