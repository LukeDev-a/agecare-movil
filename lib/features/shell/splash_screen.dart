import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/application/auth_controller.dart';

import '../../core/theme/app_theme.dart';

/// Pantalla de arranque mientras se restaura la sesión (AuthLoading).
/// El router redirige a /login o /home cuando el estado se resuelve.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final failed = ref.watch(authControllerProvider) is AuthRestoreFailed;
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.favorite_rounded, color: Colors.white, size: 64),
            const SizedBox(height: 16),
            const Text(
              'AgeCare',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 32),
            if (failed) ...[
              const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                      'No pudimos comprobar tu sesión. Revisa la conexión e inténtalo de nuevo.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white))),
              const SizedBox(height: 16),
              OutlinedButton(
                  onPressed: () => ref
                      .read(authControllerProvider.notifier)
                      .retryRestoreSession(),
                  style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white)),
                  child: const Text('Reintentar')),
            ] else
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
