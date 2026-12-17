import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// True when the phone has a network interface (Wi-Fi, mobile data, ethernet).
/// This does not prove the server is reachable; requests still handle failures.
final connectivityProvider = StreamProvider<bool>((ref) async* {
  final c = Connectivity();
  bool online(List<ConnectivityResult> r) => r.any((x) => x != ConnectivityResult.none);
  yield online(await c.checkConnectivity());
  yield* c.onConnectivityChanged.map(online);
});

/// Defaults to online until the first reading, so the UI doesn't flash an offline banner.
final isOnlineProvider = Provider<bool>((ref) => ref.watch(connectivityProvider).value ?? true);
