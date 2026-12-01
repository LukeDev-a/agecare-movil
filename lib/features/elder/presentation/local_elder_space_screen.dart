import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/application/auth_controller.dart';
import '../../games/presentation/games_screen.dart';
import 'elder_content_screen.dart';
import '../../health/presentation/simulated_vitals_card.dart';

class LocalElderSpaceScreen extends ConsumerWidget {
  const LocalElderSpaceScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(appBar: AppBar(title: const Text('Mi espacio')), body: ListView(
      padding: const EdgeInsets.all(24), children: [
        Text('Hola, ${user?.fullName ?? ''}', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 24),
        Card(child: Padding(padding: const EdgeInsets.all(24), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.account_circle_outlined, size: 48),
            const SizedBox(height: 12),
            const Text('Tu ficha de cuidado', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            for (final member in user?.memberships ?? []) Text(member.patientName, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 8),
            const Text('Tu cuenta está vinculada al mismo círculo de cuidado que preparó tu familiar.'),
          ],
        ))),
        for (final member in user?.memberships ?? [])
          SimulatedVitalsCard(patientId: member.patientId, patientName: member.patientName),
        const SizedBox(height: 24),
        FilledButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ElderContentScreen())),
            icon: const Icon(Icons.newspaper), label: const Padding(padding: EdgeInsets.all(12), child: Text('Noticias y entretenimiento'))),
        const SizedBox(height: 16),
        OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const GamesScreen())),
            icon: const Icon(Icons.sports_esports_outlined), label: const Padding(padding: EdgeInsets.all(12), child: Text('Juegos'))),
      ],
    ));
  }
}
