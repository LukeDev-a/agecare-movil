import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/application/auth_controller.dart';
import '../auth/domain/models.dart';
import '../patients/application/patients_providers.dart';
import '../../core/config/app_config.dart';
import '../games/presentation/games_screen.dart';
import '../elder/presentation/elder_content_screen.dart';
import '../marketplace/presentation/caregiver_application_screen.dart';
import '../marketplace/presentation/care_requests_screen.dart';
import '../support/presentation/support_screen.dart';
import '../../core/theme/app_theme.dart';

/// Pestaña "Más": accesos a perfil, expediente, marketplace, premium y ajustes.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final role = user?.primaryRole ?? RoleType.family;
    final localAccount = AppConfig.useMocks &&
        AppConfig.connectLocalAccounts &&
        user != null &&
        !user.userId.startsWith('u-');
    final patient = ref.watch(selectedPatientProvider);
    final pq = patient != null ? '?patient=${patient.patientId}' : '';

    final items = <_MoreItem>[
      if (AppConfig.connectAdminCatalogs) ...[
        _MoreItem(
            Icons.sports_esports,
            'Juegos',
            () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const GamesScreen()))),
        _MoreItem(
            Icons.newspaper,
            'Noticias y entretenimiento',
            () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ElderContentScreen()))),
      ],
      if (!localAccount)
        _MoreItem(
            Icons.person_outline, 'Mi perfil', () => context.push('/profile')),
      if (localAccount)
        _MoreItem(
            Icons.help_outline,
            'Ayuda y soporte',
            () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => const SupportScreen()))),
      if (localAccount)
        _MoreItem(
            Icons.badge_outlined,
            'Mi perfil de cuidadora',
            () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => const CaregiverApplicationScreen()))),
      if (localAccount)
        _MoreItem(
            Icons.medical_services_outlined,
            'Mi perfil de médico',
            () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => const CaregiverApplicationScreen(
                        profession: 'doctor')))),
      if (localAccount)
        _MoreItem(
            Icons.group_add_outlined,
            'Solicitudes de cuidado',
            () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => const CareRequestsScreen()))),
      if (AppConfig.useMocks && AppConfig.connectLocalAccounts)
        _MoreItem(Icons.workspace_premium_outlined, 'Mi plan',
            () => context.push('/premium')),
      if (!localAccount)
        _MoreItem(Icons.folder_outlined, 'Expediente y documentos',
            () => context.push('/documents$pq')),
      _MoreItem(Icons.storefront_outlined, 'Marketplace de cuidado',
          () => context.push('/marketplace')),
      if (role == RoleType.family && !localAccount)
        _MoreItem(Icons.group_add_outlined, 'Invitar al círculo de cuidado',
            () => context.push('/invite')),
      if (role == RoleType.caregiver && !localAccount) ...[
        if (!AppConfig.connectLocalAccounts)
          _MoreItem(Icons.workspace_premium_outlined, 'AgeCare Premium',
              () => context.push('/premium')),
        _MoreItem(Icons.insights_outlined, 'Mis reportes',
            () => context.push('/cg/reports')),
      ],
      if (!localAccount)
        _MoreItem(Icons.notifications_outlined, 'Notificaciones',
            () => context.push('/settings/notifications')),
    ];

    final groups = <String, List<_MoreItem>>{
      'Explorar': [],
      'Cuidado y profesionales': [],
      'Mi cuenta': [],
    };
    for (final item in items) {
      final group = [
        'Juegos',
        'Noticias y entretenimiento',
        'Marketplace de cuidado'
      ].contains(item.label)
          ? 'Explorar'
          : [
              'Mi perfil',
              'Ayuda y soporte',
              'Mi plan',
              'AgeCare Premium',
              'Notificaciones'
            ].contains(item.label)
              ? 'Mi cuenta'
              : 'Cuidado y profesionales';
      groups[group]!.add(item);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Mi cuenta y servicios')),
      body: LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 850
            ? 3
            : constraints.maxWidth >= 580
                ? 2
                : 1;
        final width =
            (constraints.maxWidth - 40 - (columns - 1) * 16) / columns;
        return ListView(padding: const EdgeInsets.all(20), children: [
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(children: [
                    CircleAvatar(
                        radius: 26,
                        backgroundColor: AppColors.brandSoft,
                        backgroundImage: user?.avatarUrl != null
                            ? NetworkImage(user!.avatarUrl!)
                            : null,
                        child: user?.avatarUrl == null
                            ? Text(_initials(user?.fullName ?? '?'),
                                style: const TextStyle(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.bold))
                            : null),
                    const SizedBox(width: 16),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(user?.fullName ?? '',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(role.label,
                              style: const TextStyle(
                                  color: AppColors.textSecondary)),
                        ])),
                  ]))),
          for (final group in groups.entries)
            if (group.value.isNotEmpty) ...[
              Padding(
                  padding: const EdgeInsets.only(top: 28, bottom: 12),
                  child: Text(group.key,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700))),
              Wrap(spacing: 16, runSpacing: 16, children: [
                for (final item in group.value)
                  SizedBox(
                      width: width,
                      child: Card(
                          child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                                color: AppColors.brandSoft,
                                borderRadius: BorderRadius.circular(12)),
                            child:
                                Icon(item.icon, color: AppColors.primaryDark)),
                        title: Text(item.label,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: const Icon(Icons.chevron_right, size: 20),
                        onTap: item.onTap,
                      ))),
              ]),
            ],
          const SizedBox(height: 28),
          Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                  icon: const Icon(Icons.logout),
                  label: const Text('Cerrar sesión'),
                  style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.critical),
                  onPressed: () =>
                      ref.read(authControllerProvider.notifier).logout())),
        ]);
      }),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}

class _MoreItem {
  _MoreItem(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}
