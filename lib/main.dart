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

class _StartupScreenState extends State<_StartupScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _logoScale = Tween<double>(begin: .96, end: 1.04).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _logoOpacity = Tween<double>(begin: .82, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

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
                AnimatedBuilder(
                  animation: _logoScale,
                  builder: (context, child) => Opacity(
                    opacity: _logoOpacity.value,
                    child: Transform.scale(
                      scale: _logoScale.value,
                      child: child,
                    ),
                  ),
                  child: Container(
                    width: 148,
                    height: 148,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(38),
                      boxShadow: glowPurple(blur: 42, alpha: .38),
                    ),
                    child: Image.asset(
                      'assets/illustrations/rewardbrick_logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'RewardBrick',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Preparing your rewards...',
                  style: TextStyle(color: Color(0xFFB7D5FF), fontSize: 14),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 190,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: const LinearProgressIndicator(
                      minHeight: 6,
                      color: brandViolet,
                      backgroundColor: surfaceHigh,
                    ),
                  ),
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
                    color: Colors.white,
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
