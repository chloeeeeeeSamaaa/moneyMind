import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Singleton that monitors internet connectivity and exposes a broadcast stream.
/// Usage: ConnectivityService().isConnected()   → Future<bool>
///        ConnectivityService().onStatusChanged  → Stream<bool>
class ConnectivityService {
  ConnectivityService._();
  static final ConnectivityService _instance = ConnectivityService._();
  factory ConnectivityService() => _instance;

  final _connectivity = Connectivity();
  final _controller = StreamController<bool>.broadcast();

  bool _isOnline = false;
  StreamSubscription? _sub;

  bool get isOnline => _isOnline;

  Stream<bool> get onStatusChanged => _controller.stream;

  Future<void> initialize() async {
    final result = await _connectivity.checkConnectivity();
    _isOnline = _resultIsConnected(result);

    _sub = _connectivity.onConnectivityChanged.listen((result) {
      final connected = _resultIsConnected(result);
      if (connected != _isOnline) {
        _isOnline = connected;
        _controller.add(_isOnline);
        debugPrint(_isOnline ? '🟢 Internet restored' : '🔴 Internet lost');
      }
    });
  }

  Future<bool> checkNow() async {
    final result = await _connectivity.checkConnectivity();
    _isOnline = _resultIsConnected(result);
    return _isOnline;
  }

  bool _resultIsConnected(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  void dispose() {
    _sub?.cancel();
    _controller.close();
  }
}
