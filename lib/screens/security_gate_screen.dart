import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/device_security_service.dart';
import '../theme_design_system.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glow_card.dart';

/// Full-screen hard security gate.
///
/// The app cannot be used while Android Developer options or USB debugging are
/// switched on. This screen polls the native flags every two seconds and
/// unlocks itself the moment the user turns them off — they do not have to
/// restart the app.
class SecurityGateScreen extends StatefulWidget {
  const SecurityGateScreen({
    super.key,
    required this.onUnlocked,
    this.initialStatus,
  });

  final VoidCallback onUnlocked;
  final DeviceSecurityStatus? initialStatus;

  @override
  State<SecurityGateScreen> createState() => _SecurityGateScreenState();
}

class _SecurityGateScreenState extends State<SecurityGateScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late DeviceSecurityStatus _status;
  late final AnimationController _pulse;
  Timer? _timer;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _status = widget.initialStatus ?? DeviceSecurityStatus.safe;
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _startPolling();
    if (widget.initialStatus == null) {
      _check();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _check();
    }
  }

  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _check());
  }

  Future<void> _check({bool force = true}) async {
    if (_checking) return;
    _checking = true;
    try {
      final status =
          await DeviceSecurityService.instance.checkStatus(force: force);
      if (!mounted) return;
      setState(() => _status = status);
      if (!status.isCompromised) {
        _timer?.cancel();
        widget.onUnlocked();
      }
    } finally {
      _checking = false;
    }
  }

  Future<void> _openDeveloperOptions() async {
    final opened = await DeviceSecurityService.instance.openDeveloperOptions();
    if (!opened && mounted) {
      _toast('Open Settings → System → Developer options manually.');
    }
  }

  Future<void> _openAppSettings() async {
    final opened =
        await DeviceSecurityService.instance.openApplicationSettings();
    if (!opened && mounted) {
      _toast('Open Settings → Apps → RewardBrick manually.');
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _status.activeThreats
        .where((t) => t.contains('Developer') || t.contains('USB'))
        .toList(growable: false);

    return PopScope(
      canPop: false,
      child: PremiumScaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.layers_rounded,
                        color: brandViolet, size: 20),
                    const SizedBox(width: 8),
                    Text('REWARD BRICK',
                        style: labelCaps.copyWith(fontSize: 10)),
                    const Spacer(),
                    const GlowPill(
                      label: 'SECURITY LOCK',
                      icon: Icons.lock_rounded,
                      gradient: dangerGradient,
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                Center(
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (context, child) => Transform.scale(
                      scale: .97 + .03 * _pulse.value,
                      child: child,
                    ),
                    child: AmbientGlow(
                      size: 176,
                      color: danger,
                      child: Container(
                        width: 124,
                        height: 124,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF3A1230), Color(0xFF1B0A2B)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(
                            color: danger.withValues(alpha: .55),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: danger.withValues(alpha: .34),
                              blurRadius: 44,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.gpp_maybe_rounded,
                            size: 58, color: danger),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Text(
                  'Unsafe device detected',
                  textAlign: TextAlign.center,
                  style: heading1.copyWith(fontSize: 25),
                ),
                const SizedBox(height: 10),
                Text(
                  'Reward Brick runs with bank-grade protection. Developer options or USB debugging give tools enough power to read and modify app data, so the app is locked until you switch them off.',
                  textAlign: TextAlign.center,
                  style: bodyMedium.copyWith(
                    color: textTertiary,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 26),
                GlowCard(
                  padding: const EdgeInsets.all(18),
                  gradient: dangerGradient,
                  borderColor: danger.withValues(alpha: .35),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded,
                              size: 18, color: danger),
                          const SizedBox(width: 8),
                          Text(
                            'Detected on this device',
                            style: heading3.copyWith(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...enabled.map(
                        (threat) => Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: _FlagRow(label: threat),
                        ),
                      ),
                      if (_status.mockLocation)
                        const _FlagRow(
                          label: 'Mock location provider active',
                          blocking: false,
                        ),
                      if (_status.emulator)
                        const _FlagRow(
                          label: 'Emulator environment detected',
                          blocking: false,
                        ),
                      if (_status.rooted)
                        const _FlagRow(
                          label: 'Device appears to be rooted',
                          blocking: false,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                GlowCard(
                  padding: const EdgeInsets.all(18),
                  gradient: cyanBlueGradient,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'How to fix it',
                        style: heading3.copyWith(
                          color: Colors.white,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const _Step(
                        number: '1',
                        title: 'Open Developer options',
                        detail:
                            'Settings → System → Developer options (or search "Developer options" in Settings).',
                      ),
                      const SizedBox(height: 12),
                      const _Step(
                        number: '2',
                        title: 'Turn off USB debugging',
                        detail:
                            'Inside Developer options, disable "USB debugging" and "Wireless debugging".',
                      ),
                      const SizedBox(height: 12),
                      const _Step(
                        number: '3',
                        title: 'Turn off Developer options',
                        detail:
                            'Switch the master "Use developer options" toggle off. The app unlocks itself instantly.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                GradientButton(
                  label: _checking
                      ? 'Re-checking device…'
                      : 'I turned it off — Re-check',
                  icon: Icons.refresh_rounded,
                  loading: _checking,
                  gradient: dangerGradient,
                  onTap: () => _check(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GhostButton(
                        label: 'Developer options',
                        icon: Icons.developer_mode_rounded,
                        onTap: _openDeveloperOptions,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GhostButton(
                        label: 'App settings',
                        icon: Icons.settings_rounded,
                        onTap: _openAppSettings,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton.icon(
                    onPressed: () => SystemNavigator.pop(),
                    icon: const Icon(Icons.logout_rounded,
                        size: 15, color: textTertiary),
                    label: Text(
                      'Exit app',
                      style: bodySmall.copyWith(
                        color: textTertiary,
                        fontWeight: FontWeight.w600,
                      ),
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

class _FlagRow extends StatelessWidget {
  const _FlagRow({required this.label, this.blocking = true});

  final String label;
  final bool blocking;

  @override
  Widget build(BuildContext context) {
    final color = blocking ? danger : gold;
    return Row(
      children: [
        Icon(
          blocking ? Icons.cancel_rounded : Icons.info_rounded,
          size: 15,
          color: color,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            label,
            style: bodyMedium.copyWith(
              fontSize: 12.5,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          blocking ? 'BLOCKING' : 'RISK',
          style: bodySmall.copyWith(
            fontSize: 9,
            letterSpacing: .6,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.detail,
  });

  final String number;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            gradient: brandGradient,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: bodySmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: bodyMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                detail,
                style: bodySmall.copyWith(
                  fontSize: 11.5,
                  color: Colors.white.withValues(alpha: .88),
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shown when the account is already bound to a different device.
class DeviceLockedScreen extends StatelessWidget {
  const DeviceLockedScreen({
    super.key,
    required this.message,
    this.email,
    required this.onSignOut,
  });

  final String message;
  final String? email;
  final Future<void> Function() onSignOut;

  Future<void> _contactSupport() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@rewardbrick.app',
      queryParameters: {
        'subject': 'Device reset request — Reward Brick',
        'body': 'My Reward Brick account${email == null ? '' : ' ($email)'} '
            'is linked to an old device. Please reset my device binding.',
      },
    );
    try {
      await launchUrl(uri);
    } catch (_) {
      // No mail client installed — nothing else to do.
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: PremiumScaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  AmbientGlow(
                    size: 170,
                    color: gold,
                    child: Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2A1440), Color(0xFF1A0D2E)],
                        ),
                        border: Border.all(
                          color: gold.withValues(alpha: .55),
                          width: 1.4,
                        ),
                        boxShadow: glowGold(blur: 34),
                      ),
                      child: const Icon(Icons.phonelink_lock_rounded,
                          size: 50, color: gold),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Account linked to another device',
                    textAlign: TextAlign.center,
                    style: heading1.copyWith(fontSize: 23),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: bodyMedium.copyWith(
                      color: textTertiary,
                      fontSize: 13,
                      height: 1.65,
                    ),
                  ),
                  const SizedBox(height: 18),
                  GlowCard(
                    padding: const EdgeInsets.all(16),
                    gradient: violetMagentaGradient,
                    child: Row(
                      children: [
                        const IconBadge(
                          icon: Icons.security_rounded,
                          color: brandViolet,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'One account. One device.',
                                style: bodyMedium.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'This blocks account sharing, duplicate rewards and token theft. A support agent can reset the binding after verification.',
                                style: bodySmall.copyWith(
                                  color: Colors.white.withValues(alpha: .88),
                                  fontSize: 11.5,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  GradientButton(
                    label: 'Contact support',
                    icon: Icons.support_agent_rounded,
                    onTap: _contactSupport,
                  ),
                  const SizedBox(height: 12),
                  GhostButton(
                    label: 'Sign in with another account',
                    icon: Icons.switch_account_rounded,
                    onTap: () => onSignOut(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
