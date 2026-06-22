import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class LockService {
  static const _pinKey = 'digilocker_pin_hash';
  static const _bioKey = 'digilocker_bio_enabled';

  static const _storage = FlutterSecureStorage();
  final _localAuth = LocalAuthentication();

  // ── PIN ────────────────────────────────────────────────────────────────────

  Future<void> setupPin(String pin) async {
    await _storage.write(key: _pinKey, value: _hash(pin));
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _storage.read(key: _pinKey);
    return stored != null && stored == _hash(pin);
  }

  Future<bool> isPinSet() async {
    return await _storage.read(key: _pinKey) != null;
  }

  Future<void> clearAll() async {
    await _storage.delete(key: _pinKey);
    await _storage.delete(key: _bioKey);
  }

  String _hash(String pin) =>
      sha256.convert(utf8.encode(pin)).toString();

  // ── Biometric ──────────────────────────────────────────────────────────────

  Future<bool> isBiometricAvailable() async {
    try {
      return await _localAuth.isDeviceSupported() &&
          await _localAuth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateWithBiometric() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Unlock DigiLocker',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> enableBiometric() async =>
      _storage.write(key: _bioKey, value: 'true');

  Future<void> disableBiometric() async =>
      _storage.write(key: _bioKey, value: 'false');

  Future<bool> isBiometricEnabled() async =>
      await _storage.read(key: _bioKey) == 'true';
}
