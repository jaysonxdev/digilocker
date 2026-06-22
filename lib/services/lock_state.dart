import 'package:flutter/foundation.dart';

import 'lock_service.dart';

class AppLockState extends ChangeNotifier {
  final _svc = LockService();

  bool _locked = true;
  bool _pinSet = false;
  bool _initialized = false;

  bool get locked => _locked;
  bool get pinSet => _pinSet;
  bool get initialized => _initialized;

  /// Called once in main() before runApp — loads isPinSet from secure storage.
  Future<void> init() async {
    _pinSet = await _svc.isPinSet();
    _initialized = true;
    notifyListeners();
  }

  void lock() {
    if (_locked) return;
    _locked = true;
    notifyListeners();
  }

  void unlock() {
    _locked = false;
    notifyListeners();
  }

  /// Called by PinSetupScreen after the user saves a PIN for the first time.
  void markPinSet() {
    _pinSet = true;
    notifyListeners();
  }
}
