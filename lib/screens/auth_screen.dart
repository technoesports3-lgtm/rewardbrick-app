import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../services/api_service.dart';
import '../services/device_security_service.dart';
import '../theme_design_system.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glow_card.dart';
import '../widgets/loading_states.dart';
import 'dashboard_screen.dart';
import 'security_gate_screen.dart';

/// Premium auth experience: Google one-tap style sign in plus classic
/// email/password login & registration. Every successful auth binds this
/// physical device to the account and stores the secure session tokens.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  static const String _googleServerClientId =
      String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: _googleServerClientId == '' ? null : _googleServerClientId,
  );
  final ApiService _api = ApiService();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  late final AnimationController _entry;

  bool _isLogin = true;
  bool _loading = false;
  bool _privacyAccepted = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _entry = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _entry.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  // ----------------------------------------------------------------
  // Actions
  // ----------------------------------------------------------------
  Future<void> _submitEmailAuth() async {
    FocusScope.of(context).unfocus();
    if (!_privacyAccepted) {
      setState(() => _error = 'Please accept the Privacy Policy to continue.');
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (_isLogin) {
        await _api.loginWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
      } else {
        await _api.registerWithEmail(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
      await _afterAuth();
    } on ApiRequestException catch (error) {
      await _handleAuthError(error);
    } catch (_) {
      if (mounted) {
        setState(
            () => _error = 'Unable to sign in right now. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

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
      final account =
          await _googleSignIn.signIn().timeout(const Duration(seconds: 30));
      if (account == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }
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
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Google sign-in failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _afterAuth() async {
    if (!mounted) return;
    final userId = await _apiUserId();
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

  Future<String?> _apiUserId() async {
    // ApiService stores the session itself; read the id back from preferences.
    return await _api.currentUserId();
  }

  Future<void> _handleAuthError(ApiRequestException error) async {
    if (!mounted) return;

    if (error.isDeviceMismatch) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DeviceLockedScreen(
            message: error.message,
            email: _emailController.text.trim().isEmpty
                ? null
                : _emailController.text.trim(),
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

  // ----------------------------------------------------------------
  // UI
  // ----------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return PremiumScaffold(
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 34),
              child: FadeTransition(
                opacity: CurvedAnimation(parent: _entry, curve: Curves.easeOut),
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, .04),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(parent: _entry, curve: premiumCurve),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _brandHeader(),
                      const SizedBox(height: 28),
                      Text(
                        _isLogin ? 'Welcome back' : 'Create your account',
                        style: heading1.copyWith(fontSize: 28),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isLogin
                            ? 'Sign in to keep earning premium rewards.'
                            : 'Join Reward Brick and start stacking coins today.',
                        style: bodyMedium.copyWith(
                          color: textTertiary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _authToggle(),
                      const SizedBox(height: 18),
                      GlowCard(
                        padding: const EdgeInsets.all(18),
                        glow: true,
                        child: Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              if (!_isLogin) ...[
                                _field(
                                  controller: _nameController,
                                  hint: 'Full name',
                                  icon: Icons.person_outline_rounded,
                                  validator: (value) {
                                    if (value == null ||
                                        value.trim().length < 3) {
                                      return 'Enter your full name';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                              ],
                              _field(
                                controller: _emailController,
                                hint: 'Email address',
                                icon: Icons.alternate_email_rounded,
                                keyboardType: TextInputType.emailAddress,
                                validator: (value) {
                                  final email = value?.trim() ?? '';
                                  if (!RegExp(
                                    r'^[\w.+-]+@[\w-]+\.[\w.-]+$',
                                  ).hasMatch(email)) {
                                    return 'Enter a valid email';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              _field(
                                controller: _passwordController,
                                hint: 'Password',
                                icon: Icons.lock_outline_rounded,
                                obscure: _obscurePassword,
                                validator: (value) {
                                  if (value == null || value.length < 6) {
                                    return 'Password must be 6+ characters';
                                  }
                                  return null;
                                },
                                suffix: IconButton(
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_rounded
                                        : Icons.visibility_rounded,
                                    size: 18,
                                    color: textTertiary,
                                  ),
                                ),
                              ),
                              if (_error != null) ...[
                                const SizedBox(height: 14),
                                _errorBanner(_error!),
                              ],
                              const SizedBox(height: 18),
                              GradientButton(
                                label: _isLogin
                                    ? 'Sign in securely'
                                    : 'Create account',
                                icon: _isLogin
                                    ? Icons.login_rounded
                                    : Icons.person_add_alt_1_rounded,
                                loading: _loading,
                                onTap: _submitEmailAuth,
                              ),
                              const SizedBox(height: 12),
                              _privacyRow(),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _dividerLabel('or continue with'),
                      const SizedBox(height: 18),
                      _googleButton(),
                      const SizedBox(height: 22),
                      _securityFooter(),
                    ],
                  ),
                ),
              ),
            ),
            if (_loading)
              Positioned.fill(
                child: Container(
                  color: inkBase.withValues(alpha: .55),
                  alignment: Alignment.center,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 26,
                      vertical: 24,
                    ),
                    decoration: premiumCard(radius: radiusLarge, glow: true),
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConnectingLoader(size: 46),
                        SizedBox(height: 14),
                        Text(
                          'Connecting with server…',
                          style: TextStyle(
                            color: textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _brandHeader() {
    return Row(
      children: [
        Container(
          width: 54,
          height: 54,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            gradient: brandGradient,
            borderRadius: BorderRadius.circular(17),
            boxShadow: glowPurple(blur: 24, alpha: .4),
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
            Text('Reward Brick',
                style: heading3.copyWith(fontSize: 18, letterSpacing: -.3)),
            Text(
              'PREMIUM REWARDS',
              style: labelCaps.copyWith(fontSize: 9, letterSpacing: 1.6),
            ),
          ],
        ),
        const Spacer(),
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0x1AFFFFFF),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0x26FFFFFF)),
          ),
          child: const Icon(Icons.shield_rounded, size: 18, color: mint),
        ),
      ],
    );
  }

  Widget _authToggle() {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: surfaceAlt.withValues(alpha: .7),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: const Color(0x26A855F7)),
      ),
      child: Row(
        children: [
          _toggleTab(
              'Sign in',
              _isLogin,
              () => setState(() {
                    _isLogin = true;
                    _error = null;
                  })),
          _toggleTab(
              'Register',
              !_isLogin,
              () => setState(() {
                    _isLogin = false;
                    _error = null;
                  })),
        ],
      ),
    );
  }

  Widget _toggleTab(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: fastAnimation,
          curve: premiumCurve,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: active ? brandGradient : null,
            borderRadius: BorderRadius.circular(100),
            boxShadow: active ? glowPurple(blur: 16, alpha: .3) : null,
          ),
          child: Text(
            label,
            style: bodyMedium.copyWith(
              fontSize: 13,
              color: active ? Colors.white : textTertiary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    Widget? suffix,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      style: bodyMedium.copyWith(color: textPrimary, fontSize: 14),
      cursorColor: brandViolet,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon:
            Icon(icon, size: 18, color: brandViolet.withValues(alpha: .8)),
        suffixIcon: suffix,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }

  Widget _privacyRow() {
    return Row(
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: _privacyAccepted,
            activeColor: brandViolet,
            checkColor: Colors.white,
            side: const BorderSide(color: Color(0x66A855F7), width: 1.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            onChanged: (value) =>
                setState(() => _privacyAccepted = value ?? false),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'I agree to the Privacy Policy and Terms of Service',
            style: bodySmall.copyWith(fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: danger.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: danger.withValues(alpha: .35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 17, color: danger),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: bodySmall.copyWith(
                color: const Color(0xFFFFB3C1),
                fontSize: 11.5,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dividerLabel(String label) {
    return Row(
      children: [
        const Expanded(child: Divider(color: Color(0x1FFFFFFF))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(label, style: bodySmall.copyWith(fontSize: 11)),
        ),
        const Expanded(child: Divider(color: Color(0x1FFFFFFF))),
      ],
    );
  }

  Widget _googleButton() {
    return SizedBox(
      height: 54,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: const Color(0x14FFFFFF),
            borderRadius: BorderRadius.circular(radiusMedium),
            border: Border.all(color: const Color(0x33FFFFFF)),
          ),
          child: InkWell(
            onTap: _loading ? null : _signInWithGoogle,
            borderRadius: BorderRadius.circular(radiusMedium),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    'G',
                    style: heading3.copyWith(
                      fontSize: 15,
                      color: const Color(0xFF4285F4),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Continue with Google',
                  style: bodyMedium.copyWith(
                    color: textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _securityFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.verified_user_rounded, size: 13, color: mint),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'Device-locked account · Encrypted session · Anti-fraud protected',
            textAlign: TextAlign.center,
            style: bodySmall.copyWith(fontSize: 10, color: textTertiary),
          ),
        ),
      ],
    );
  }
}
