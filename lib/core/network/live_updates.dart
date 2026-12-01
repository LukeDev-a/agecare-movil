import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Consulta de nuevo tras completar la anterior, sin peticiones superpuestas.
class LiveUpdates with WidgetsBindingObserver {
  LiveUpdates(this.onRefresh, {this.interval = const Duration(seconds: 15)}) {
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _active =
        state != AppLifecycleState.hidden && state != AppLifecycleState.paused;
  }
  final Future<void> Function() onRefresh;
  final Duration interval;
  Timer? _timer;
  bool _active = true, _disposed = false, _busy = false, _started = false;

  void start() {
    _started = true;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (!_disposed && _active && _started) _timer = Timer(interval, _refresh);
  }

  Future<void> _refresh() async {
    if (_disposed || !_active || _busy || !_started) return;
    _timer?.cancel();
    _busy = true;
    try {
      await onRefresh();
    } catch (_) {
      /* La pantalla conserva y muestra sus propios errores. */
    } finally {
      _busy = false;
      _schedule();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state != AppLifecycleState.hidden &&
        state != AppLifecycleState.paused &&
        state != AppLifecycleState.detached;
    if (!_active) {
      _timer?.cancel();
    } else if (state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}

Future<T> liveRead<T>(Ref ref, Future<T> Function() read) async {
  final updates = LiveUpdates(() async {
    ref.invalidateSelf();
  });
  ref.onDispose(updates.dispose);
  try {
    return await read();
  } finally {
    updates.start();
  }
}
