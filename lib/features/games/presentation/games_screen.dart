import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/network/catalog_client.dart';
import '../../../core/network/live_updates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/adaptive_layout.dart';

final gamesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (ref) => liveRead(ref, () => ref.watch(catalogClientProvider).games()));

class GamesScreen extends ConsumerWidget {
  const GamesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gamesProvider);
    Future<void> refresh() async {
      ref.invalidate(gamesProvider);
      await ref.read(gamesProvider.future);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Juegos'), actions: [
        IconButton(
            tooltip: 'Actualizar juegos',
            onPressed: refresh,
            icon: const Icon(Icons.refresh)),
      ]),
      body: games.when(
        loading: () => const LoadingView(),
        error: (error, _) =>
            ErrorView(message: error.toString(), onRetry: refresh),
        data: (items) => items.isEmpty
            ? Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('No hay juegos disponibles.'),
                TextButton(onPressed: refresh, child: const Text('Actualizar')),
              ]))
            : RefreshIndicator(
                onRefresh: refresh,
                child: AdaptiveCardList(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final game = items[index];
                    return AppCard(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                          const Icon(Icons.sports_esports, size: 48),
                          Text(game['title'] as String,
                              style: const TextStyle(
                                  fontSize: 24, fontWeight: FontWeight.bold)),
                          if (game['description'] != null)
                            Text(game['description'] as String,
                                style: const TextStyle(fontSize: 18)),
                          const SizedBox(height: 12),
                          FilledButton(
                              onPressed: () async {
                                try {
                                  // Revalidar disponibilidad antes de abrir una tarjeta antigua.
                                  final client =
                                      ref.read(catalogClientProvider);
                                  final current = await client.games();
                                  final matching = current
                                      .where((row) => row['id'] == game['id']);
                                  if (matching.isEmpty)
                                    throw StateError(
                                        'Este juego ya no está disponible. Actualiza la lista.');
                                  final value =
                                      matching.first['target_url'] as String?;
                                  if (value == null)
                                    throw StateError(
                                        'El juego no tiene un enlace disponible.');
                                  final uri = Uri.parse(client.resolve(value));
                                  if (!{'https', 'http'}.contains(uri.scheme) ||
                                      uri.host.isEmpty ||
                                      !await launchUrl(uri,
                                          mode:
                                              LaunchMode.externalApplication)) {
                                    throw StateError(
                                        'No se pudo abrir el juego.');
                                  }
                                } catch (error) {
                                  if (context.mounted)
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                            content: Text(error.toString())));
                                }
                              },
                              child: const Text('Jugar',
                                  style: TextStyle(fontSize: 22))),
                        ]));
                  },
                )),
      ),
    );
  }
}
