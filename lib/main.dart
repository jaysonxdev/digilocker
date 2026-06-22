import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'screens/auth/lock_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/pin_setup_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/loading_screen.dart';
import 'screens/onboarding/intro_video_screen.dart';
import 'services/lock_state.dart';
import 'theme/app_theme.dart';
import 'theme/theme_provider.dart';

Future<void> main() async {
  final t0 = DateTime.now();
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('[STARTUP] binding: +${DateTime.now().difference(t0).inMilliseconds}ms');

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('[STARTUP] Firebase init: +${DateTime.now().difference(t0).inMilliseconds}ms');

  final lockState = AppLockState();
  await lockState.init();
  debugPrint('[STARTUP] secure storage: +${DateTime.now().difference(t0).inMilliseconds}ms');

  debugPrint('[STARTUP] runApp: +${DateTime.now().difference(t0).inMilliseconds}ms');
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider.value(value: lockState),
      ],
      child: const DigiLockerApp(),
    ),
  );
}

class DigiLockerApp extends StatefulWidget {
  const DigiLockerApp({super.key});

  @override
  State<DigiLockerApp> createState() => _DigiLockerAppState();
}

class _DigiLockerAppState extends State<DigiLockerApp>
    with WidgetsBindingObserver {
  // True once the intro video has finished (or been skipped) in this process
  // lifetime. Resets to false on every cold start because main() re-runs.
  bool _introPlayed = false;

  // Track actual backgrounding (paused) so brief overlays like the biometric
  // prompt — which only cause `inactive`, not `paused` — don't trigger a lock.
  bool _wentToBackground = false;

  late final StreamSubscription<User?> _authSub;
  late final Stream<User?> _authStream;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _authStream = FirebaseAuth.instance.authStateChanges();

    // Re-lock when the user signs out so the next sign-in requires unlock.
    _authSub = _authStream.listen((user) {
      if (!mounted) return;
      debugPrint('[TIMING] _authSub event: user=${user?.uid ?? 'null'} '
          '${DateTime.now().millisecondsSinceEpoch}ms epoch');
      if (user == null) {
        context.read<AppLockState>().lock();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authSub.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _wentToBackground = true;
    }
    if (state == AppLifecycleState.resumed && _wentToBackground) {
      _wentToBackground = false;
      final ls = context.read<AppLockState>();
      // Only lock if Firebase session is active and a PIN has been configured.
      if (FirebaseAuth.instance.currentUser != null && ls.pinSet) {
        ls.lock();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final lockState = context.watch<AppLockState>();

    return MaterialApp(
      title: 'DigiLocker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeProvider.themeMode,
      home: _buildHome(lockState),
    );
  }

  Widget _buildHome(AppLockState lockState) {
    // ── Cold start: always play intro first ────────────────────────────────────
    if (!_introPlayed) {
      return IntroVideoScreen(
        onFinished: () {
          debugPrint('[TIMING] onFinished fired, calling setState: '
              '${DateTime.now().millisecondsSinceEpoch}ms epoch');
          setState(() => _introPlayed = true);
          // Measure when Flutter actually renders the first post-intro frame.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            debugPrint('[TIMING] first post-intro frame rendered: '
                '${DateTime.now().millisecondsSinceEpoch}ms epoch');
          });
        },
      );
    }

    // ── Waiting for secure storage to load ─────────────────────────────────────
    // In practice _initialized is always true here because main() awaits
    // lockState.init() before runApp(). Kept as a safety net.
    if (!lockState.initialized) return const LoadingScreen();

    // ── Auth routing ───────────────────────────────────────────────────────────
    // ROOT CAUSE FIX: _authStream is a broadcast stream. _authSub already
    // consumed its first emission during video playback. A new StreamBuilder
    // subscription won't receive past events, so it sits at
    // ConnectionState.waiting until the next auth change — which could be
    // indefinitely long.
    //
    // Fix: provide initialData from the synchronous FirebaseAuth.instance.currentUser,
    // which is accurate after Firebase.initializeApp() completes. The StreamBuilder
    // still keeps the live stream for future sign-in/out events; it just doesn't
    // need to wait for the first emission to know the current state.
    return StreamBuilder<User?>(
      stream: _authStream,
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, snapshot) {
        debugPrint('[TIMING] StreamBuilder rebuild — '
            'connectionState=${snapshot.connectionState.name} '
            'hasData=${snapshot.hasData} '
            'uid=${snapshot.data?.uid ?? 'null'} '
            '${DateTime.now().millisecondsSinceEpoch}ms epoch');

        // Only show loading if we have no initial data AND the stream hasn't
        // emitted yet. With initialData this branch is almost never reached.
        if (!snapshot.hasData &&
            snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen();
        }

        // ── Not signed in ───────────────────────────────────────────────────
        if (!snapshot.hasData) return const LoginScreen();

        // ── Signed in — PIN not set yet ──────────────────────────────────────
        if (!lockState.pinSet) return const PinSetupScreen();

        // ── Signed in — PIN set — waiting for unlock ─────────────────────────
        if (lockState.locked) return const LockScreen();

        // ── Fully authenticated + unlocked ───────────────────────────────────
        return const HomeScreen();
      },
    );
  }
}
