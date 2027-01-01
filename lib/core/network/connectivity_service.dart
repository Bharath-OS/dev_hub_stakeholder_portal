import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

abstract class ConnectivityService {
  Stream<bool> get onlineStream;
  bool get isOnline;
  Future<void> dispose();
}

class ConnectivityPlusService implements ConnectivityService {
  ConnectivityPlusService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity() {
    _subscription = _connectivity.onConnectivityChanged.listen(_onChange);
    _refresh();
  }

  final Connectivity _connectivity;
  late final StreamSubscription<List<ConnectivityResult>> _subscription;
  final _controller = StreamController<bool>.broadcast();
  bool _isOnline = true;

  @override
  Stream<bool> get onlineStream => _controller.stream;

  @override
  bool get isOnline => _isOnline;

  Future<void> _refresh() async {
    final result = await _connectivity.checkConnectivity();
    _onChange(result);
  }

  void _onChange(List<ConnectivityResult> results) {
    final online = results.any((r) => r != ConnectivityResult.none);
    if (online != _isOnline) {
      _isOnline = online;
      _controller.add(_isOnline);
    }
  }

  @override
  Future<void> dispose() async {
    await _subscription.cancel();
    await _controller.close();
  }
}

class FakeConnectivityService implements ConnectivityService {
  FakeConnectivityService({bool initialOnline = true}) : _isOnline = initialOnline {
    _controller = StreamController<bool>.broadcast()..add(_isOnline);
  }

  late final StreamController<bool> _controller;
  bool _isOnline;

  void setOnline(bool value) {
    _isOnline = value;
    _controller.add(value);
  }

  @override
  Stream<bool> get onlineStream => _controller.stream;

  @override
  bool get isOnline => _isOnline;

  @override
  Future<void> dispose() async => _controller.close();
}