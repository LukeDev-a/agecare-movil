import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/local_account_client.dart';
import '../../../core/network/live_updates.dart';
import '../../auth/application/auth_controller.dart';
import '../application/marketplace_providers.dart';

class CaregiverReviews {
  const CaregiverReviews(this.items, this.ownStatus);
  final List<Map<String, dynamic>> items;
  final String? ownStatus;
}

final _reviews = FutureProvider.autoDispose
    .family<CaregiverReviews, String>((ref, profileId) async {
  final userId = ref.watch(currentUserProvider.select((user) => user?.userId));
  return liveRead(ref, () async {
    final result = await ref.watch(localAccountClientProvider).call(
        '/caregivers/$profileId/reviews',
        public: userId == null || userId.startsWith('u-'));
    return CaregiverReviews(
        (result['items'] as List).cast<Map<String, dynamic>>(),
        result['own_review_status'] as String?);
  });
});

class ConnectedCaregiverReviews extends ConsumerWidget {
  const ConnectedCaregiverReviews({super.key, required this.profileId});

  final String profileId;

  void _refresh(WidgetRef ref) {
    ref.invalidate(_reviews(profileId));
    ref.invalidate(caregiverDetailProvider(profileId));
    ref.invalidate(caregiversProvider);
  }

  Future<void> _submit(BuildContext context, WidgetRef ref,
      {String? reviewId}) async {
    final client = ref.read(localAccountClientProvider);
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _ReviewForm(report: reviewId != null),
    );
    if (body == null || !context.mounted) return;
    try {
      await client.call(
        reviewId == null
            ? '/caregivers/$profileId/reviews'
            : '/reviews/$reviewId/report',
        body: body,
      );
      if (!context.mounted) return;
      _refresh(ref);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(reviewId == null
            ? 'Reseña publicada.'
            : 'Reporte enviado a moderación.'),
      ));
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserProvider)?.userId;
    final canSubmit = userId != null && !userId.startsWith('u-');
    final reviews = ref.watch(_reviews(profileId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Reseñas de la app'),
        reviews.when(
          loading: () => const LinearProgressIndicator(),
          error: (error, stackTrace) =>
              const Text('No se pudieron cargar las reseñas.'),
          data: (result) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (result.items.isEmpty)
                const Text('Todavía no hay reseñas visibles.'),
              if (result.ownStatus != null)
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(result.ownStatus == 'hidden'
                        ? 'Tu reseña fue ocultada por moderación. Se conserva en el historial y no cuenta en la calificación. Solo puedes dejar una reseña por perfil.'
                        : 'Ya dejaste una reseña para este perfil.')),
              for (final row in result.items)
                ListTile(
                  title: Text('${row['author_name']} · ${row['rating']}/5'),
                  subtitle: Text(row['comment'] as String),
                  trailing: canSubmit
                      ? IconButton(
                          tooltip: 'Reportar reseña',
                          icon: const Icon(Icons.flag_outlined),
                          onPressed: () => _submit(context, ref,
                              reviewId: row['id'] as String),
                        )
                      : null,
                ),
            ],
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: () => _refresh(ref),
              child: const Text('Actualizar reseñas'),
            ),
            if (canSubmit &&
                reviews.hasValue &&
                reviews.valueOrNull?.ownStatus == null)
              OutlinedButton(
                onPressed: () => _submit(context, ref),
                child: const Text('Dejar reseña'),
              ),
          ],
        ),
      ],
    );
  }
}

class _ReviewForm extends StatefulWidget {
  const _ReviewForm({required this.report});

  final bool report;

  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  final _comment = TextEditingController();
  int _rating = 5;
  String? _reason;
  static const _reasons = {
    'offensive': 'Contenido ofensivo',
    'spam': 'Spam',
    'privacy': 'Privacidad',
    'off_topic': 'Fuera de tema',
    'other': 'Otro motivo',
  };

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    return AlertDialog(
      title: Text(report ? 'Reportar reseña' : 'Dejar reseña'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (report)
              DropdownButtonFormField<String>(
                initialValue: _reason,
                decoration: const InputDecoration(labelText: 'Motivo'),
                items: [
                  for (final entry in _reasons.entries)
                    DropdownMenuItem(
                        value: entry.key, child: Text(entry.value)),
                ],
                onChanged: (value) => setState(() => _reason = value),
              )
            else ...[
              DropdownButtonFormField<int>(
                initialValue: _rating,
                decoration: const InputDecoration(labelText: 'Calificación'),
                items: [
                  for (var rating = 1; rating <= 5; rating++)
                    DropdownMenuItem(
                        value: rating, child: Text('$rating de 5')),
                ],
                onChanged: (value) => setState(() => _rating = value ?? 5),
              ),
              TextField(
                controller: _comment,
                decoration: const InputDecoration(labelText: 'Comentario'),
                maxLength: 1000,
                maxLines: 3,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar')),
        FilledButton(
          onPressed: (report ? _reason == null : _comment.text.trim().isEmpty)
              ? null
              : () => Navigator.pop(
                  context,
                  report
                      ? {'reason': _reason}
                      : {'rating': _rating, 'comment': _comment.text.trim()}),
          child: Text(report ? 'Enviar reporte' : 'Publicar'),
        ),
      ],
    );
  }
}
