import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/speech/speech_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/adaptive_layout.dart';
import '../application/elder_providers.dart';
import '../domain/models.dart';
import '../../../core/config/app_config.dart';
import 'package:url_launcher/url_launcher.dart';

/// Feed "Para ti": tarjetas grandes de entretenimiento (chistes, recuerdos,
/// ejercicios suaves, consejos) con un botón "Escuchar" que lee el contenido
/// en voz alta.
class ElderContentScreen extends ConsumerWidget {
  const ElderContentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feedAsync = ref.watch(contentFeedProvider(null));
    final speech = ref.read(speechServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Para ti',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        toolbarHeight: 72,
        actions: [
          IconButton(
              tooltip: 'Actualizar contenido',
              onPressed: () => ref.invalidate(contentFeedProvider(null)),
              icon: const Icon(Icons.refresh))
        ],
      ),
      body: PageBody(
          maxWidth: 900,
          child: feedAsync.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorView(
              message: e is Exception
                  ? e.toString()
                  : 'No se pudo cargar el contenido.',
              onRetry: () => ref.invalidate(contentFeedProvider(null)),
            ),
            data: (items) {
              if (items.isEmpty) {
                return const EmptyView(
                  icon: Icons.favorite_rounded,
                  title: 'Nada por ahora',
                  subtitle: 'Vuelve más tarde para ver contenido nuevo.',
                );
              }
              return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(contentFeedProvider(null));
                    await ref.read(contentFeedProvider(null).future);
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 20),
                    itemBuilder: (context, i) =>
                        _ContentCard(item: items[i], speech: speech),
                  ));
            },
          )),
    );
  }
}

class _ContentCard extends StatelessWidget {
  const _ContentCard({required this.item, required this.speech});

  final ContentItem item;
  final SpeechService speech;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  item.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: item.type.color.withOpacity(.08),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: item.type.color.withOpacity(.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(item.type.icon,
                          size: 32, color: item.type.color),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      item.type.label,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: item.type.color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  item.body,
                  style: const TextStyle(
                    fontSize: 22,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                if (item.attribution?.isNotEmpty ?? false)
                  Text('Fuente y autoría: ${item.attribution}'),
                if (item.changes != null) Text(item.changes!),
                if (item.sourceUrl != null || item.licenseUrl != null)
                  Wrap(children: [
                    if (item.sourceUrl != null)
                      TextButton(
                          onPressed: () => _open(context, item.sourceUrl!),
                          child: const Text('Ver fuente')),
                    if (item.licenseUrl != null)
                      TextButton(
                          onPressed: () => _open(context, item.licenseUrl!),
                          child: const Text('Ver licencia')),
                  ]),
                if (AppConfig.connectAdminCatalogs && item.audioUrl == null)
                  const Text(
                      'Disponible para leer. Esta publicación no tiene audio.')
                else
                  SizedBox(
                    height: 68,
                    child: FilledButton.icon(
                      onPressed: () async {
                        try {
                          if (AppConfig.connectAdminCatalogs) {
                            await speech.playUrl(item.audioUrl!);
                          } else {
                            await speech.speak(item.spokenText);
                          }
                        } catch (_) {
                          if (context.mounted)
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'No se pudo reproducir el audio. Intenta de nuevo.')));
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: item.type.color,
                        minimumSize: const Size.fromHeight(68),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18)),
                      ),
                      icon: const Icon(Icons.volume_up_rounded, size: 32),
                      label: const Text(
                        'Escuchar',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                if (AppConfig.connectAdminCatalogs && item.audioUrl != null)
                  TextButton(
                      onPressed: speech.stopPlayback,
                      child: const Text('Detener audio')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, String value) async {
    final uri = Uri.tryParse(value);
    try {
      if (uri == null ||
          !{'https', 'http'}.contains(uri.scheme) ||
          uri.host.isEmpty ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication))
        throw StateError('Enlace no disponible');
    } catch (_) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No se pudo abrir el enlace.')));
    }
  }
}
