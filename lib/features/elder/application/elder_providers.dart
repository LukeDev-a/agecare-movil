import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../data/elder_repository.dart';
import '../domain/models.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/catalog_client.dart';
import '../../../core/network/live_updates.dart';

/// Id del paciente para el adulto mayor: él mismo es el paciente, tomado de su
/// primera membresía. Devuelve null si aún no hay paciente asociado.
final elderPatientIdProvider = Provider<String?>((ref) {
  final user = ref.watch(currentUserProvider);
  final memberships = user?.memberships ?? const [];
  return memberships.isEmpty ? null : memberships.first.patientId;
});

/// Fotos familiares compartidas con el adulto mayor.
final photosProvider =
    FutureProvider.autoDispose<List<FamilyPhoto>>((ref) async {
  final patientId = ref.watch(elderPatientIdProvider);
  if (patientId == null) return const [];
  return ref.watch(elderRepositoryProvider).listPhotos(patientId);
});

/// Feed de contenido de entretenimiento ("Para ti"). Opcionalmente filtrable
/// por categoría (ContentType.apiValue).
final contentFeedProvider = FutureProvider.autoDispose
    .family<List<ContentItem>, String?>((ref, category) async {
  if (AppConfig.connectAdminCatalogs) {
    return liveRead(ref, () async {
      final client = ref.watch(catalogClientProvider);
      final rows = await client.content();
      return rows
          .where((row) =>
              category == null || category.isEmpty || row['type'] == category)
          .map((row) => ContentItem.fromJson({
                ...row,
                'attribution': [row['attribution'], row['source_name']]
                    .whereType<String>()
                    .toSet()
                    .join(' · '),
                if (row['audio_url'] != null)
                  'audio_url': client.resolve(row['audio_url'] as String),
              }))
          .toList();
    });
  }
  return ref.watch(elderRepositoryProvider).contentFeed(category: category);
});
