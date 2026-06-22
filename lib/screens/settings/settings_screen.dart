import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../services/lock_service.dart';
import '../../services/lock_state.dart';
import '../../widgets/theme_toggle_switch.dart';
import '../auth/pin_setup_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _auth = AuthService();
  final _lockSvc = LockService();

  bool _bioAvailable = false;
  bool _bioEnabled = false;
  bool _bioLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBioState();
  }

  Future<void> _loadBioState() async {
    final available = await _lockSvc.isBiometricAvailable();
    final enabled = await _lockSvc.isBiometricEnabled();
    if (!mounted) return;
    setState(() {
      _bioAvailable = available;
      _bioEnabled = enabled && available;
      _bioLoading = false;
    });
  }

  Future<void> _toggleBiometric(bool value) async {
    if (value) {
      // Verify biometric works before enabling it
      final ok = await _lockSvc.authenticateWithBiometric();
      if (!mounted || !ok) return;
      await _lockSvc.enableBiometric();
    } else {
      await _lockSvc.disableBiometric();
    }
    if (mounted) setState(() => _bioEnabled = value);
  }

  Future<void> _showChangePinFlow() async {
    // Step 1: verify the current PIN via a dialog
    final pinCtrl = TextEditingController();
    String? dialogError;

    final verified = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Verify Current PIN'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Current PIN',
                  counterText: '',
                  errorText: dialogError,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final ok = await _lockSvc.verifyPin(pinCtrl.text.trim());
                if (ok) {
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } else {
                  setDialogState(() => dialogError = 'Incorrect PIN');
                }
              },
              child: const Text('Verify'),
            ),
          ],
        ),
      ),
    );
    pinCtrl.dispose();

    if (!mounted || verified != true) return;

    // Step 2: navigate to PIN setup in change-mode
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PinSetupScreen(isChange: true)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const SizedBox(height: 8),

          // ── Appearance ──────────────────────────────────────────────────────
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: const Text('Dark Mode'),
            subtitle: const Text('Toggle light / dark theme'),
            trailing: const ThemeToggleSwitch(),
          ),
          const Divider(),

          // ── Security ────────────────────────────────────────────────────────
          ListTile(
            leading: const Icon(Icons.pin_outlined),
            title: const Text('Change PIN'),
            subtitle: const Text('Update your app lock PIN'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showChangePinFlow,
          ),
          if (!_bioLoading && _bioAvailable)
            ListTile(
              leading: const Icon(Icons.fingerprint),
              title: const Text('Biometric Unlock'),
              subtitle: const Text('Use fingerprint or face to unlock'),
              trailing: Switch(
                value: _bioEnabled,
                onChanged: _toggleBiometric,
              ),
            ),
          const Divider(),

          // ── Account ─────────────────────────────────────────────────────────
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Sign Out', style: TextStyle(color: Colors.red)),
            onTap: () {
              // Lock before signing out so the next sign-in sees the lock screen.
              context.read<AppLockState>().lock();
              _auth.signOut();
            },
          ),
        ],
      ),
    );
  }
}
