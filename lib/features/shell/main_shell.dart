import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/application/auth_controller.dart';
import '../auth/domain/models.dart';
import '../caregiver/presentation/caregiver_log_screen.dart';
import '../caregiver/presentation/caregiver_tasks_screen.dart';
import '../caregiver/presentation/caregiver_today_screen.dart';
import '../comms/presentation/comms_screen.dart';
import '../elder/presentation/elder_home_screen.dart';
import '../elder/presentation/local_elder_space_screen.dart';
import '../health/presentation/health_screen.dart';
import '../home/presentation/family_home_screen.dart';
import '../../core/config/app_config.dart';
import '../patients/presentation/local_care_screen.dart';
import '../medications/presentation/medications_screen.dart';
import 'more_screen.dart';
import '../../core/widgets/adaptive_layout.dart';
import '../marketplace/presentation/marketplace_screen.dart';
import '../games/presentation/games_screen.dart';
import '../elder/presentation/elder_content_screen.dart';

/// Contenedor principal con navegación inferior según el rol del usuario.
/// - familiar/médico: Inicio · Salud · Medicamentos · Comunicación · Más
/// - cuidadora:       Hoy · Tareas · Bitácora · Comunicación · Más
/// - adulto mayor:    experiencia de mosaico a pantalla completa
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final role = user?.primaryRole ?? RoleType.family;

    final localAccount = AppConfig.useMocks &&
        AppConfig.connectLocalAccounts &&
        user != null &&
        !user.userId.startsWith('u-');
    if (role == RoleType.elder && !localAccount) return const ElderHomeScreen();
    final tabs = localAccount
        ? (role == RoleType.elder ? _localElderTabs : _localTabs)
        : role == RoleType.caregiver
            ? _caregiverTabs
            : _familyTabs;
    final safeIndex = _index.clamp(0, tabs.length - 1);

    return AdaptiveNavigationFrame(
      accountName: user?.fullName ?? 'Mi cuenta',
      roleLabel: role.label,
      selectedIndex: safeIndex,
      onSelected: (i) => setState(() => _index = i),
      destinations: [
        for (final t in tabs)
          NavigationDestination(
              icon: Icon(t.icon),
              selectedIcon: Icon(t.selectedIcon),
              label: t.label)
      ],
      child: IndexedStack(
          index: safeIndex, children: [for (final t in tabs) t.screen]),
    );
  }

  static const _familyTabs = <_Tab>[
    _Tab('Inicio', Icons.home_outlined, Icons.home_rounded, FamilyHomeScreen()),
    _Tab('Salud', Icons.favorite_outline, Icons.favorite_rounded,
        HealthScreen()),
    _Tab('Medicinas', Icons.medication_outlined, Icons.medication_rounded,
        MedicationsScreen()),
    _Tab('Chat', Icons.forum_outlined, Icons.forum_rounded, CommsScreen()),
    _Tab('Más', Icons.menu_rounded, Icons.menu_rounded, MoreScreen()),
  ];

  static const _localTabs = <_Tab>[
    _Tab('Inicio', Icons.home_outlined, Icons.home_rounded, LocalCareScreen()),
    _Tab('Marketplace', Icons.storefront_outlined, Icons.storefront,
        MarketplaceScreen()),
    _Tab('Noticias', Icons.newspaper_outlined, Icons.newspaper,
        ElderContentScreen()),
    _Tab('Juegos', Icons.sports_esports_outlined, Icons.sports_esports,
        GamesScreen()),
    _Tab('Más', Icons.menu_rounded, Icons.menu_rounded, MoreScreen()),
  ];
  static const _localElderTabs = <_Tab>[
    _Tab('Inicio', Icons.home_outlined, Icons.home_rounded,
        LocalElderSpaceScreen()),
    _Tab('Marketplace', Icons.storefront_outlined, Icons.storefront,
        MarketplaceScreen()),
    _Tab('Noticias', Icons.newspaper_outlined, Icons.newspaper,
        ElderContentScreen()),
    _Tab('Juegos', Icons.sports_esports_outlined, Icons.sports_esports,
        GamesScreen()),
    _Tab('Más', Icons.menu_rounded, Icons.menu_rounded, MoreScreen()),
  ];

  static const _caregiverTabs = <_Tab>[
    _Tab('Hoy', Icons.today_outlined, Icons.today_rounded,
        CaregiverTodayScreen()),
    _Tab('Tareas', Icons.checklist_outlined, Icons.checklist_rounded,
        CaregiverTasksScreen()),
    _Tab('Bitácora', Icons.edit_note_outlined, Icons.edit_note_rounded,
        CaregiverLogScreen()),
    _Tab('Chat', Icons.forum_outlined, Icons.forum_rounded, CommsScreen()),
    _Tab('Más', Icons.menu_rounded, Icons.menu_rounded, MoreScreen()),
  ];
}

class _Tab {
  const _Tab(this.label, this.icon, this.selectedIcon, this.screen);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget screen;
}
