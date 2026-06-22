import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/lock_service.dart';
import '../../services/lock_state.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _svc = LockService();

  String _pin = '';
  String? _error;

  // true  → show the custom numpad
  // false → show the biometric prompt UI
  bool _showPin = false;
  bool _bioEnabled = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final enabled = await _svc.isBiometricEnabled();
    final available = await _svc.isBiometricAvailable();
    if (!mounted) return;
    setState(() {
      _bioEnabled = enabled && available;
      _showPin = !_bioEnabled;
    });
    if (_bioEnabled) _triggerBiometric();
  }

  Future<void> _triggerBiometric() async {
    final ok = await _svc.authenticateWithBiometric();
    if (!mounted) return;
    if (ok) {
      context.read<AppLockState>().unlock();
    } else {
      // Biometric failed / cancelled — fall through to PIN pad
      setState(() => _showPin = true);
    }
  }

  // ── Numpad logic ────────────────────────────────────────────────────────────

  void _onDigit(String d) {
    if (_pin.length >= 6) return;
    setState(() {
      _pin += d;
      _error = null;
    });
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  Future<void> _onConfirm() async {
    if (_pin.length < 4) {
      setState(() => _error = 'PIN must be at least 4 digits');
      return;
    }
    final ok = await _svc.verifyPin(_pin);
    if (!mounted) return;
    if (ok) {
      context.read<AppLockState>().unlock();
    } else {
      setState(() {
        _error = 'Incorrect PIN. Try again.';
        _pin = '';
      });
    }
  }

  // ── Widgets ─────────────────────────────────────────────────────────────────

  Widget _dot(int index) {
    final filled = index < _pin.length;
    return Container(
      width: 14,
      height: 14,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? const Color(0xFF4F6AF5) : Colors.transparent,
        border: Border.all(
          color: filled ? const Color(0xFF4F6AF5) : Colors.grey.shade400,
          width: 2,
        ),
      ),
    );
  }

  Widget _key(String label) {
    final isConfirm = label == '✓';
    final isBackspace = label == '⌫';
    final isEmpty = label == '';
    final confirmEnabled = isConfirm && _pin.length >= 4;

    if (isEmpty) return const Expanded(child: SizedBox());

    Color bgColor = Colors.transparent;
    if (isConfirm) bgColor = confirmEnabled ? const Color(0xFF4F6AF5) : Colors.grey.shade300;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Material(
          color: bgColor,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              if (isConfirm) {
                if (confirmEnabled) _onConfirm();
              } else if (isBackspace) {
                _onBackspace();
              } else {
                _onDigit(label);
              }
            },
            child: SizedBox(
              height: 70,
              child: Center(
                child: isBackspace
                    ? Icon(
                        Icons.backspace_outlined,
                        size: 22,
                        color: Theme.of(context).colorScheme.onSurface,
                      )
                    : isConfirm
                        ? Icon(
                            Icons.check_rounded,
                            size: 26,
                            color: confirmEnabled ? Colors.white : Colors.grey,
                          )
                        : Text(
                            label,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _numpad() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          Row(children: ['1', '2', '3'].map(_key).toList()),
          Row(children: ['4', '5', '6'].map(_key).toList()),
          Row(children: ['7', '8', '9'].map(_key).toList()),
          Row(children: ['✓', '0', '⌫'].map(_key).toList()),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ── Header ────────────────────────────────────────────────────
                const Icon(
                  Icons.lock_outline,
                  size: 64,
                  color: Color(0xFF4F6AF5),
                ),
                const SizedBox(height: 16),
                Text(
                  'DigiLocker',
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'Unlock to continue',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: Colors.grey),
                ),
                const SizedBox(height: 48),

                if (_showPin) ...[
                  // ── PIN dots ─────────────────────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(6, _dot),
                  ),
                  AnimatedOpacity(
                    opacity: _error != null ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        _error ?? '',
                        style:
                            const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  _numpad(),
                  if (_bioEnabled) ...[
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _showPin = false;
                          _pin = '';
                          _error = null;
                        });
                        _triggerBiometric();
                      },
                      icon: const Icon(Icons.fingerprint, size: 20),
                      label: const Text('Use Biometric'),
                    ),
                  ],
                ] else ...[
                  // ── Biometric prompt UI ───────────────────────────────────────
                  Icon(
                    Icons.fingerprint,
                    size: 88,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Touch the fingerprint sensor\nor use face unlock',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: Colors.grey),
                  ),
                  const SizedBox(height: 32),
                  OutlinedButton.icon(
                    onPressed: _triggerBiometric,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try Again'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => setState(() => _showPin = true),
                    child: const Text('Use PIN instead'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
