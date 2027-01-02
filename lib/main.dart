import 'dart:io';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'services/api_service.dart';
import 'services/device_security_service.dart';
import 'screens/auth_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/security_gate_screen.dart';
import 'theme_design_system.dart';
import 'widgets/aurora_background.dart';
import 'widgets/loading_states.dart';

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
      _checkSecurityInBackground();
    }
  }

  Future<void> _checkSecurityInBackground() async {
    final security = await DeviceSecurityService.instance.checkStatus(
      force: true,
      failClosed: true,
    );
    if (security.isCompromised && mounted) {
      _restartSecurityCheck();
    }
  }

  Future<bool> _hasInternet() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 4));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<_StartupState> _initializeApp() async {
    _startupComplete = false;
    final online = await _hasInternet();
    if (!online) {
      _startupComplete = true;
      return const _StartupState(
        security: DeviceSecurityStatus(
          developerOptions: false,
          usbDebugging: false,
        ),
        signedIn: false,
        offline: true,
      );
    }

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
          if (startup.offline) {
            return _OfflineScreen(onRetry: _restartSecurityCheck);
          }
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
  const _StartupState({
    required this.security,
    required this.signedIn,
    this.offline = false,
  });

  final DeviceSecurityStatus security;
  final bool signedIn;
  final bool offline;
}

class _OfflineScreen extends StatelessWidget {
  const _OfflineScreen({required this.onRetry});

  static const String _offlineLottieUrl =
      'https://lottie.host/54450aef-0847-45a5-98c5-eb6d9bea268f/PGw7sN4E4u.lottie';

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 240,
                  height: 240,
                  child: Lottie.network(
                    _offlineLottieUrl,
                    width: 240,
                    height: 240,
                    fit: BoxFit.contain,
                    repeat: true,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.wifi_off_rounded,
                      size: 88,
                      color: Color(0xFF4F46E5),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'No Internet Connection',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E103C),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please turn on mobile data or Wi-Fi and try again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF514D61),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StartupScreen extends StatefulWidget {
  const _StartupScreen();

  @override
  State<_StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<_StartupScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _floatController;
  late final Animation<double> _logoScale;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _textSlide;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _logoScale = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutBack,
    );
    _fadeIn = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.25, 1.0, curve: Curves.easeOut),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.22),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
    ));
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuroraBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: -60,
                right: -50,
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        brandViolet.withValues(alpha: .14),
                        brandViolet.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -70,
                left: -60,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        brandMagenta.withValues(alpha: .12),
                        brandMagenta.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: _floatController,
                        builder: (context, child) {
                          final floatY = -5.0 * _floatController.value;
                          final glowAlpha =
                              .16 + (.12 * _floatController.value);
                          return Transform.translate(
                            offset: Offset(0, floatY),
                            child: ScaleTransition(
                              scale: _logoScale,
                              child: Container(
                                width: 148,
                                height: 148,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  gradient: cardGradient,
                                  borderRadius: BorderRadius.circular(38),
                                  boxShadow:
                                      glowPurple(blur: 36, alpha: glowAlpha),
                                ),
                                child: child,
                              ),
                            ),
                          );
                        },
                        child: Image.asset(
                          'assets/illustrations/rewardbrick_logo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 28),
                      FadeTransition(
                        opacity: _fadeIn,
                        child: SlideTransition(
                          position: _textSlide,
                          child: Column(
                            children: [
                              const Text(
                                'RewardBrick',
                                style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.3,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Earn · Redeem · Grow',
                                style: TextStyle(
                                  color: brandPurple.withValues(alpha: .78),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      FadeTransition(
                        opacity: _fadeIn,
                        child: const Column(
                          children: [
                            AppLottieLoader(size: 86),
                            SizedBox(height: 6),
                            Text(
                              'Preparing your rewards...',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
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
