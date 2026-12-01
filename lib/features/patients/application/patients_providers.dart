import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/patients_repository.dart';
import '../domain/models.dart';
import '../../auth/application/auth_controller.dart';
import '../../../core/config/app_config.dart';

/// Lista de pacientes del usuario (tarjetas con semáforo).
final myPatientsProvider = FutureProvider<List<PatientCard>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (AppConfig.useMocks && AppConfig.connectLocalAccounts && user != null && !user.userId.startsWith('u-')) {
    return Future.value(<PatientCard>[]);
  }
  return ref.watch(patientsRepositoryProvider).listMyPatients();
});

/// Paciente seleccionado (persistente en la sesión de la app).
/// null hasta que carga la lista; después, el primero por defecto.
class SelectedPatientController extends Notifier<PatientCard?> {
  @override
  PatientCard? build() {
    // Auto-selección del primer paciente cuando la lista carga.
    ref.listen(myPatientsProvider, (_, next) {
      next.whenData((patients) {
        if (state == null && patients.isNotEmpty) state = patients.first;
        // Si el seleccionado ya no existe (p. ej. lo quitaron), re-selecciona.
        if (state != null && !patients.any((p) => p.patientId == state!.patientId)) {
          state = patients.isNotEmpty ? patients.first : null;
        }
      });
    });
    return null;
  }

  void select(PatientCard patient) => state = patient;
}

final selectedPatientProvider =
    NotifierProvider<SelectedPatientController, PatientCard?>(
        SelectedPatientController.new);

/// Detalle del paciente seleccionado.
final selectedPatientDetailProvider = FutureProvider<Patient?>((ref) async {
  final selected = ref.watch(selectedPatientProvider);
  if (selected == null) return null;
  return ref.watch(patientsRepositoryProvider).getPatient(selected.patientId);
});
