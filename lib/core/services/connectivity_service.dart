import 'dart:async';
import 'package:bourgo_arena_mobile/data/api/api_client.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:flutter/foundation.dart';

enum ConnectivityStatus { online, offline, checking }

class ConnectivityService {
  final ApiClient _apiClient;

  ConnectivityService(this._apiClient);

  final ValueNotifier<ConnectivityStatus> status =
      ValueNotifier(ConnectivityStatus.checking);

  Timer? _periodicTimer;
  bool _initialized = false;

  /// Must be called once before [runApp].
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    await _check();

    _schedulePeriodicChecks();
  }

  void _schedulePeriodicChecks() {
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _check();
    });
  }

  Future<void> _check() async {
    status.value = ConnectivityStatus.checking;
    final online = await _ping();
    status.value = online ? ConnectivityStatus.online : ConnectivityStatus.offline;
  }

  Future<bool> _ping() async {
    try {
      await _apiClient.get(
        '/ping',
        fullResponse: true,
        cachePolicy: CachePolicy.noCache,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Force an immediate connectivity check and return the result.
  Future<bool> checkNow() async {
    status.value = ConnectivityStatus.checking;
    final online = await _ping();
    status.value = online ? ConnectivityStatus.online : ConnectivityStatus.offline;
    return online;
  }

  bool get isOnline => status.value == ConnectivityStatus.online;

  void dispose() {
    _periodicTimer?.cancel();
    status.dispose();
  }
}
