import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../services/api_service.dart';
import '../services/device_security_service.dart';
import '../theme_design_system.dart';
import '../widgets/aurora_background.dart';
import 'dashboard_screen.dart';
import 'security_gate_screen.dart';

/// Google-only authentication. A successful sign-in binds this device to one
/// account and stores the secure session tokens.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static const String _googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '17775189597-3088jvkolffa4dp944q5jbcuj3e0kdk4.apps.googleusercontent.com',
  );
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: _googleServerClientId,
  );
  final ApiService _api = ApiService();

  bool _loading = false;
  bool _privacyAccepted = false;
  String? _error;

  Future<void> _signInWithGoogle() async {
    if (!_privacyAccepted) {
      setState(() => _error = 'Please accept the Privacy Policy to continue.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _googleSignIn.signOut();
      final account =
          await _googleSignIn.signIn().timeout(const Duration(seconds: 30));
      if (account == null) return;

      final googleAuthentication = await account.authentication;
      final idToken = googleAuthentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const ApiRequestException(
          'Google sign-in could not verify your account. Please try again.',
          code: 'INVALID_GOOGLE_TOKEN',
        );
      }

      await _api.signInWithGoogle(
        idToken: idToken,
        name: account.displayName ?? '',
      );
      await _afterAuth();
    } on TimeoutException {
      if (mounted) {
        setState(() => _error = 'Google sign-in timed out. Please try again.');
      }
    } on ApiRequestException catch (error) {
      await _handleAuthError(error);
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Google sign-in failed: $error');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _afterAuth() async {
    if (!mounted) return;
    final userId = await _api.currentUserId();
    if (userId != null) {
      unawaited(_api.warmup(userId));
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, __, ___) => const DashboardScreen(),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  Future<void> _handleAuthError(ApiRequestException error) async {
    if (!mounted) return;

    if (error.isDeviceMismatch) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DeviceLockedScreen(
            message: error.message,
            onSignOut: () async {
              await _api.logout();
              if (mounted) Navigator.of(context).pop();
            },
          ),
        ),
      );
      return;
    }

    if (error.isSecurityBlocked) {
      final status =
          await DeviceSecurityService.instance.checkStatus(force: true);
      if (!mounted) return;
      if (status.isCompromised) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => SecurityGateScreen(
              initialStatus: status,
              onUnlocked: () => Navigator.of(context).maybePop(),
            ),
          ),
        );
        return;
      }
    }

    if (mounted) {
      setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumScaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _brandHeader(),
                  const SizedBox(height: 38),
                  Text(
                    'Welcome to Reward Brick',
                    style: heading1.copyWith(
                      color: textPrimary,
                      fontSize: 27,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Choose the Google account you want to use.',
                    style: bodyMedium.copyWith(color: textSecondary),
                  ),
                  const SizedBox(height: 26),
                  _accountCard(),
                  const SizedBox(height: 20),
                  _privacyRow(),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    _errorBanner(_error!),
                  ],
                  const SizedBox(height: 22),
                  _googleButton(),
                  const SizedBox(height: 20),
                  Text(
                    'One Google account per device',
                    textAlign: TextAlign.center,
                    style: bodySmall.copyWith(
                      color: textTertiary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _brandHeader() {
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            gradient: violetMagentaGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: glowPurple(blur: 22, alpha: .2),
          ),
          child: Image.asset(
            'assets/illustrations/rewardbrick_logo.png',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.grid_view_rounded,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reward Brick',
              style: heading3.copyWith(color: textPrimary, fontSize: 18),
            ),
            Text(
              'PREMIUM REWARDS',
              style: labelCaps.copyWith(
                color: textTertiary,
                fontSize: 9,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _accountCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: royalGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: .32)),
        boxShadow: glowPurple(blur: 22, alpha: .18),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .18),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: .3)),
            ),
            child: const Icon(
              Icons.verified_user_rounded,
              color: Colors.white,
              size: 25,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your rewards, securely',
                  style: heading3.copyWith(color: Colors.white, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your account stays linked to this device.',
                  style: bodySmall.copyWith(
                      color: Colors.white.withValues(alpha: .9)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _privacyRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 26,
          height: 26,
          child: Checkbox(
            value: _privacyAccepted,
            activeColor: brandViolet,
            checkColor: Colors.white,
            side: const BorderSide(color: Color(0x807C3AED), width: 1.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            onChanged: _loading
                ? null
                : (value) => setState(
                      () => _privacyAccepted = value ?? false,
                    ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            'I agree to the Privacy Policy and Terms of Service',
            style: bodySmall.copyWith(color: textSecondary, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _googleButton() {
    return Container(
      height: 58,
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        gradient: brandGradient,
        borderRadius: BorderRadius.circular(radiusMedium),
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radiusMedium - 1),
        child: InkWell(
          onTap: _loading ? null : _signInWithGoogle,
          borderRadius: BorderRadius.circular(radiusMedium - 1),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 27,
                height: 27,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F5FA),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFE5DFED)),
                ),
                child: Text(
                  'G',
                  style: heading3.copyWith(
                    fontSize: 16,
                    color: const Color(0xFF4285F4),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _loading
                    ? 'Opening account picker...'
                    : 'Choose Google account',
                style: GoogleFonts.outfit(
                  color: const Color(0xFF1E103C),
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: danger.withValues(alpha: .3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 17, color: danger),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: bodySmall.copyWith(
                color: const Color(0xFF9D2940),
                fontSize: 11.5,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
