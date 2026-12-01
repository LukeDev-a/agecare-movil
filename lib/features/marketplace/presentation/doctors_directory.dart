import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/catalog_client.dart';
import '../../../core/network/live_updates.dart';
import '../../../core/network/api_client.dart';
import 'care_requests_screen.dart';

final doctorsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (ref) => liveRead(
        ref,
        () =>
            ref.watch(catalogClientProvider).caregivers(profession: 'doctor')));

/// El catálogo público solo entrega perfiles aprobados; nunca documentos privados.
class DoctorsDirectory extends ConsumerWidget {
  const DoctorsDirectory({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(doctorsProvider);
    return result.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(error is ApiException
                  ? error.message
                  : 'No se pudieron consultar los médicos.'),
              TextButton(
                  onPressed: () => ref.invalidate(doctorsProvider),
                  child: const Text('Reintentar')),
            ])),
        data: (rows) => RefreshIndicator(
            onRefresh: () => ref.refresh(doctorsProvider.future).then((_) {}),
            child: ListView(
                padding: const EdgeInsets.all(20),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Row(children: [
                    Expanded(
                        child: Text('Médicos aprobados',
                            style: Theme.of(context).textTheme.titleLarge)),
                    IconButton(
                        tooltip: 'Actualizar médicos',
                        onPressed: () => ref.invalidate(doctorsProvider),
                        icon: const Icon(Icons.refresh))
                  ]),
                  const SizedBox(height: 12),
                  if (rows.isEmpty)
                    const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child:
                            Text('Todavía no hay perfiles médicos aprobados.')),
                  for (final row in rows)
                    Card(
                        child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    const Icon(Icons.medical_services_outlined),
                                    const SizedBox(width: 12),
                                    Expanded(
                                        child: Text(row['name'] as String,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium))
                                  ]),
                                  const SizedBox(height: 12),
                                  Text((row['specialties'] as List).join(', ')),
                                  Text('Zona: ${row['zone']}'),
                                  Text(
                                      'Idiomas: ${(row['languages'] as List).join(', ')}'),
                                  const SizedBox(height: 16),
                                  CareRequestAction(
                                      profileId: row['caregiver_id'] as String,
                                      name: row['name'] as String,
                                      profession: 'doctor',
                                      acceptsRequests:
                                          row['accepts_requests'] == true),
                                ]))),
                ])));
  }
}
