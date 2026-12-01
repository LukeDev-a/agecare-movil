import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/marketplace_repository.dart';
import '../domain/models.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/catalog_client.dart';
import '../../../core/network/live_updates.dart';

/// Filtros del listado de cuidadoras.
class CaregiverFilters {
  const CaregiverFilters({this.zone, this.specialty});
  final String? zone;
  final String? specialty;
}

/// Listado de cuidadoras (con filtros opcionales de zona/especialidad).
final caregiversProvider = FutureProvider.autoDispose
    .family<List<CaregiverProfileSummary>, CaregiverFilters>(
  (ref, filters) async {
    if (AppConfig.connectAdminCatalogs) {
      return liveRead(ref, () async {
        final rows = await ref
            .watch(catalogClientProvider)
            .caregivers(zone: filters.zone, specialty: filters.specialty);
        return rows
            .map(
                (row) => CaregiverProfileSummary.fromJson(publicCaregiver(row)))
            .toList();
      });
    }
    return ref.watch(marketplaceRepositoryProvider).listCaregivers(
          zone: filters.zone,
          specialty: filters.specialty,
        );
  },
);

/// Listado de productos/ayudas técnicas (categoría opcional).
final productsProvider =
    FutureProvider.autoDispose.family<List<MarketProduct>, String?>(
  (ref, category) async {
    if (AppConfig.connectAdminCatalogs) {
      return liveRead(ref, () async {
        final items =
            await ref.watch(catalogClientProvider).products(category: category);
        return items
            .map((row) => MarketProduct.fromJson({
                  ...row,
                  'description': 'Proveedor: ${row['vendor']}',
                }))
            .toList();
      });
    }
    return ref
        .watch(marketplaceRepositoryProvider)
        .listProducts(category: category);
  },
);

/// Ofertas de trabajo para cuidadoras.
final jobsProvider = FutureProvider.autoDispose<List<JobOffer>>(
  (ref) => ref.watch(marketplaceRepositoryProvider).listJobs(),
);

/// Detalle de un perfil de cuidadora.
final caregiverDetailProvider =
    FutureProvider.autoDispose.family<CaregiverProfileDetail, String>(
  (ref, profileId) async {
    if (AppConfig.connectAdminCatalogs) {
      return liveRead(ref, () async {
        final row = await ref.watch(catalogClientProvider).caregiver(profileId);
        return CaregiverProfileDetail.fromJson(publicCaregiver(row));
      });
    }
    return ref.watch(marketplaceRepositoryProvider).getCaregiver(profileId);
  },
);

/// Solo datos públicos existentes; no inventar biografía, tarifa ni experiencia.
Map<String, dynamic> publicCaregiver(Map<String, dynamic> row) => {
      'profile_id': row['caregiver_id'],
      'name': row['name'],
      'accepts_requests': row['accepts_requests'] == true,
      'headline': 'Perfil aprobado',
      'zones': [row['zone']],
      'specialties': row['specialties'],
      'languages': row['languages'],
      'rating': row['rating_avg'],
      'reviews_count': row['reviews_count'],
      'certifications': [
        if (row['certifications_verified'] == true)
          '${row['certifications_count']} certificaciones verificadas',
      ],
    };
