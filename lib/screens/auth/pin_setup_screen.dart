import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../services/lock_service.dart';
import '../../services/lock_state.dart';

class PinSetupScreen extends StatefulWidget {
  /// [isChange] = true when accessed from Settings to update an existing PIN.
  /// The old-PIN verification dialog is shown by the caller (SettingsScreen)
  /// before navigating here, so this screen only handles new PIN entry.
  final bool isChange;

  const PinSetupScreen({super.key, this.isChange = false});

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  // step 0 → enter new PIN
  // step 1 → confirm new PIN
  // step 2 → success + biometric offer  (first-time only)
  int _step = 0;
  String _firstPin = '';
  String? _error;
  bool _saving = false;
  bool _bioAvailable = false;

  final _pinCtrl = TextEditingController();
  final _pinFocus = FocusNode();
  final _svc = LockService();

  @override
  void initState() {
    super.initState();
    _svc.isBiometricAvailable().then((v) {
      if (mounted) setState(() => _bioAvailable = v);
    });
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    _pinFocus.dispose();
    super.dispose();
  }

  void _next() {
    final pin = _pinCtrl.text.trim();
    if (pin.length < 4) {
      setState(() => _error = 'PIN must be at least 4 digits');
      return;
    }

    if (_step == 0) {
      setState(() {
        _firstPin = pin;
        _step = 1;
        _error = null;
        _pinCtrl.clear();
      });
      _pinFocus.requestFocus();
    } else {
      if (pin != _firstPin) {
        setState(() {
          _error = 'PINs do not match — try again';
          _step = 0;
          _firstPin = '';
          _pinCtrl.clear();
        });
        _pinFocus.requestFocus();
        return;
      }
      _save(pin);
    }
  }

  Future<void> _save(String pin) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    await _svc.setupPin(pin);
    if (!mounted) return;

    if (widget.isChange) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN updated')),
      );
      Navigator.pop(context);
    } else {
      context.read<AppLockState>().markPinSet();
      setState(() {
        _saving = false;
        _step = 2;
      });
    }
  }

  Future<void> _enableBioAndContinue() async {
    await _svc.enableBiometric();
    _continue();
  }

  void _continue() {
    context.read<AppLockState>().unlock();
    // AppLockState notifies → main.dart StreamBuilder rebuilds → HomeScreen
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.isChange
          ? AppBar(title: const Text('Change PIN'))
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 40, 28, 28),
          child: _step < 2 ? _buildPinEntry() : _buildSuccess(),
        ),
      ),
    );
  }

  Widget _buildPinEntry() {
    final isConfirm = _step == 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.isChange) ...[
          const Icon(Icons.lock_outline, size: 64, color: Color(0xFF4F6AF5)),
          const SizedBox(height: 16),
          Text(
            'Secure Your DigiLocker',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Create a PIN — you\'ll need it every time you open the app.',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 32),
        ],
        Text(
          isConfirm ? 'Confirm your PIN' : 'Enter a 4–6 digit PIN',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        if (_error != null) ...[
          Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
          const SizedBox(height: 8),
        ],
        TextFormField(
          controller: _pinCtrl,
          focusNode: _pinFocus,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: isConfirm ? 'Confirm PIN' : 'New PIN',
            prefixIcon: const Icon(Icons.pin_outlined),
            counterText: '',
          ),
          onFieldSubmitted: (_) => _next(),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _saving ? null : _next,
          child: _saving
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : Text(isConfirm ? 'Set PIN' : 'Continue'),
        ),
      ],
    );
  }

  Widget _buildSuccess() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.check_circle_outline, size: 72, color: Colors.green),
        const SizedBox(height: 20),
        Text(
          'PIN set!',
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (_bioAvailable) ...[
          Text(
            'Would you like to enable fingerprint or face unlock as well?',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: _enableBioAndContinue,
            icon: const Icon(Icons.fingerprint),
            label: const Text('Enable Biometric Unlock'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _continue,
            child: const Text('Skip for now'),
          ),
        ] else ...[
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: _continue,
            child: const Text('Continue to App'),
          ),
        ],
      ],
    );
  }
}
