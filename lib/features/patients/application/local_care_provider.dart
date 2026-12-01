import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/local_account_client.dart';
import '../../../core/network/live_updates.dart';
import '../../auth/application/auth_controller.dart';

final localCareProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final userId = ref.watch(currentUserProvider.select((user) => user?.userId));
  if (userId == null || userId.startsWith('u-')) return [];
  return liveRead(ref, () async {
    final data = await ref.watch(localAccountClientProvider).call('/patients');
    return (data['items'] as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  });
});
