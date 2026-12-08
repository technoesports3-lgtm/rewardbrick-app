import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'services/device_security_service.dart';
import 'screens/auth_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/security_gate_screen.dart';
import 'theme_design_system.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RewardBrickApp());
}

class RewardBrickApp extends StatefulWidget {
  const RewardBrickApp({super.key});

  @override
  State<RewardBrickApp> createState() => _RewardBrickAppState();
}

class _RewardBrickAppState extends State<RewardBrickApp>
    with WidgetsBindingObserver {
  late Future<_StartupState> _initialization;
  bool _startupComplete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialization = _initializeApp();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _startupComplete) {
      _restartSecurityCheck();
    }
  }

  Future<_StartupState> _initializeApp() async {
    _startupComplete = false;
    final security = await DeviceSecurityService.instance.checkStatus(
      force: true,
      failClosed: true,
    );
    if (security.isCompromised) {
      _startupComplete = true;
      return _StartupState(security: security, signedIn: false);
    }

    final signedIn = await ApiService().bootstrapSession();
    _startupComplete = true;
    return _StartupState(
      security: security,
      signedIn: signedIn,
    );
  }

  void _restartSecurityCheck() {
    if (!mounted) return;
    setState(() => _initialization = _initializeApp());
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RewardBrick',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: FutureBuilder<_StartupState>(
        future: _initialization,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _StartupErrorScreen(
              onRetry: () {
                setState(() => _initialization = _initializeApp());
              },
            );
          }
          if (!snapshot.hasData) return const _StartupScreen();
          final startup = snapshot.data!;
          if (startup.security.isCompromised) {
            return SecurityGateScreen(
              initialStatus: startup.security,
              onUnlocked: _restartSecurityCheck,
            );
          }
          return startup.signedIn
              ? const DashboardScreen()
              : const AuthScreen();
        },
      ),
    );
  }
}

class _StartupState {
  const _StartupState({required this.security, required this.signedIn});

  final DeviceSecurityStatus security;
  final bool signedIn;
}

class _StartupScreen extends StatefulWidget {
  const _StartupScreen();

  @override
  State<_StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<_StartupScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: inkBase,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 148,
                  height: 148,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: cardGradient,
                    borderRadius: BorderRadius.circular(38),
                    boxShadow: glowPurple(blur: 34, alpha: .18),
                  ),
                  child: Image.asset(
                    'assets/illustrations/rewardbrick_logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'RewardBrick',
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Preparing your rewards...',
                  style: TextStyle(color: textSecondary, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  final VoidCallback onRetry;

  const _StartupErrorScreen({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: inkBase,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded,
                    size: 52, color: Color(0xFFFFC32C)),
                const SizedBox(height: 16),
                const Text(
                  'RewardBrick could not finish starting.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: onRetry,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
