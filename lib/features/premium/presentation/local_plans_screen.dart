import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/local_account_client.dart';
import '../../../core/network/live_updates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/adaptive_layout.dart';
import '../../auth/application/auth_controller.dart';

class LocalPlansScreen extends ConsumerStatefulWidget {
  const LocalPlansScreen({super.key});

  @override
  ConsumerState<LocalPlansScreen> createState() => _LocalPlansScreenState();
}

class _LocalPlansScreenState extends ConsumerState<LocalPlansScreen> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;
  String? _saving;
  late final LiveUpdates _updates;
  bool _fetching = false;
  final _money =
      NumberFormat.currency(locale: 'es_CL', symbol: '\$', decimalDigits: 0);

  bool get _isDemo =>
      ref.read(currentUserProvider)?.userId.startsWith('u-') ?? true;

  @override
  void initState() {
    super.initState();
    _updates = LiveUpdates(() async {
      if (!_loading && _saving == null) await _load(background: true);
    });
    _updates.start();
    _load();
  }

  @override
  void dispose() {
    _updates.dispose();
    super.dispose();
  }

  Future<void> _load({bool background = false}) async {
    if (_fetching) return;
    if (_isDemo) {
      setState(() => _loading = false);
      return;
    }
    _fetching = true;
    setState(() {
      if (!background) _loading = true;
      _error = null;
    });
    try {
      final data = await ref.read(localAccountClientProvider).call('/plans');
      if (mounted) setState(() => _data = data);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      _fetching = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _choose(Map<String, dynamic> plan) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: Text('Elegir ${plan['name']}'),
              content: Text(
                  'Se asociará este plan a tu cuenta por ${_money.format(plan['price'])} CLP al mes. '
                  'En esta presentación no se realizará un cobro real.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Volver')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Confirmar plan')),
              ],
            ));
    if (confirmed != true || !mounted) return;
    setState(() => _saving = plan['code'] as String);
    try {
      await ref.read(localAccountClientProvider).call('/subscription', body: {
        'plan': plan['code'],
        'price': plan['price'],
        'version': _data!['version'],
        'confirmed': true,
      });
      await _load();
      if (mounted) showAppSnackBar(context, 'Tu plan quedó registrado.');
    } on ApiException catch (error) {
      if (mounted) showAppSnackBar(context, error.message, error: true);
      await _load();
    } finally {
      if (mounted) setState(() => _saving = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final subscription = _data?['subscription'] as Map<String, dynamic>?;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Mi plan'), actions: [
        IconButton(
            tooltip: 'Actualizar plan',
            onPressed: _loading || _saving != null ? null : _load,
            icon: const Icon(Icons.refresh)),
      ]),
      body: PageBody(
          maxWidth: 760,
          child: _loading
              ? const LoadingView()
              : ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Text(user?.fullName ?? '',
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    if (_isDemo) ...[
                      const Text(
                          'Crea una cuenta para elegir y guardar tu plan.'),
                      const SizedBox(height: 20),
                      FilledButton(
                          onPressed: () async {
                            await ref
                                .read(authControllerProvider.notifier)
                                .logout();
                            if (context.mounted) context.go('/register');
                          },
                          child: const Text('Crear cuenta')),
                    ] else if (_error != null) ...[
                      Text(_error!, style: TextStyle(color: colors.error)),
                      const SizedBox(height: 16),
                      OutlinedButton(
                          onPressed: _load, child: const Text('Reintentar')),
                    ] else if (subscription != null) ...[
                      Card(
                          child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                      subscription['active'] == true
                                          ? Icons.verified
                                          : Icons.info_outline,
                                      color: colors.primary,
                                      size: 40),
                                  const SizedBox(height: 16),
                                  Text('Plan ${subscription['plan']}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall),
                                  const SizedBox(height: 8),
                                  Text(
                                      '${_money.format(subscription['price'])} CLP / mes'),
                                  const SizedBox(height: 16),
                                  Text(
                                      switch (subscription['state']) {
                                        'active' => 'Activo',
                                        'cancelled' => 'Renovación cancelada',
                                        'past_due' => 'Pago pendiente',
                                        _ => 'Período finalizado',
                                      },
                                      style: TextStyle(
                                          color: colors.primary,
                                          fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 8),
                                  Text(
                                      'Fin del período: ${DateFormat('dd/MM/yyyy').format(DateTime.parse(subscription['ends_at'] as String).toLocal())}'),
                                  Text('Referencia: ${subscription['code']}'),
                                ],
                              ))),
                    ] else ...[
                      const Text(
                          'Aún no tienes un plan de pago. Elige el que quedará asociado a tu cuenta.'),
                      const SizedBox(height: 20),
                      for (final raw in (_data?['plans'] as List? ?? []))
                        Card(
                            margin: const EdgeInsets.only(bottom: 16),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(raw['name'] as String,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge),
                                  const SizedBox(height: 8),
                                  Text(
                                      '${_money.format(raw['price'])} CLP / mes'),
                                  const SizedBox(height: 16),
                                  FilledButton(
                                      onPressed: _saving != null ||
                                              (raw['price'] as num) <= 0
                                          ? null
                                          : () => _choose(
                                              Map<String, dynamic>.from(
                                                  raw as Map)),
                                      child: Text(_saving == raw['code']
                                          ? 'Registrando plan…'
                                          : 'Elegir ${raw['name']}')),
                                ],
                              ),
                            )),
                    ],
                  ],
                )),
    );
  }
}
