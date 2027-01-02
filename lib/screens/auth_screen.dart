import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../services/device_security_service.dart';
import '../theme_design_system.dart';
import '../widgets/aurora_background.dart';
import 'dashboard_screen.dart';
import 'security_gate_screen.dart';

/// Email + password authentication. Defaults to Register for new users,
/// with a toggle to Sign In. Successful auth binds this device and persists
/// the session so returning users go straight to the dashboard.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static const String _authLottieUrl =
      'https://lottie.host/e05a8d98-eef2-4597-97c2-f9b4821b5df7/pRWghFFSwH.lottie';

  final ApiService _api = ApiService();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isRegister = true;
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _privacyAccepted = true;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      setState(() => _error = 'Please enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters.');
      return;
    }
    if (_isRegister && password != confirmPassword) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }
    if (_isRegister && !_privacyAccepted) {
      setState(() => _error = 'Please accept the Privacy Policy to continue.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final user = _isRegister
          ? await _api.registerWithEmail(
              email: email,
              password: password,
            )
          : await _api.loginWithEmail(
              email: email,
              password: password,
            );
      await _afterAuth(user);
    } on ApiRequestException catch (error) {
      await _handleAuthError(error);
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Authentication failed: $error');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _afterAuth(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = (user['user_id'] ?? await _api.currentUserId() ?? '')
        .toString()
        .trim();
    if (userId.isNotEmpty) {
      await prefs.setString('user_id', userId);
      final name = (user['full_name'] ?? '').toString().trim();
      if (name.isNotEmpty) await prefs.setString('profile_name', name);
      final email = (user['email'] ?? _emailController.text.trim()).toString();
      if (email.isNotEmpty) await prefs.setString('profile_email', email);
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
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _brandHeader(),
                  const SizedBox(height: 12),
                  Center(
                    child: SizedBox(
                      height: 145,
                      child: Lottie.network(
                        _authLottieUrl,
                        height: 145,
                        fit: BoxFit.contain,
                        repeat: true,
                        errorBuilder: (_, __, ___) => Image.asset(
                          'assets/illustrations/rewardbrick_logo.png',
                          height: 110,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isRegister ? 'Create your account' : 'Welcome back',
                    style: heading1.copyWith(
                      color: textPrimary,
                      fontSize: 26,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isRegister
                        ? 'Register with your email to start earning Brick Coins.'
                        : 'Sign in with your registered email and password.',
                    style: bodyMedium.copyWith(color: textSecondary),
                  ),
                  const SizedBox(height: 20),
                  _modeSwitcher(),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _emailController,
                    enabled: !_loading,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    style: GoogleFonts.outfit(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Email address',
                      hintText: 'you@example.com',
                      prefixIcon:
                          Icon(Icons.email_outlined, color: textSecondary),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _passwordController,
                    enabled: !_loading,
                    obscureText: _obscurePassword,
                    textInputAction: _isRegister
                        ? TextInputAction.next
                        : TextInputAction.done,
                    onSubmitted: _isRegister ? null : (_) => _submit(),
                    style: GoogleFonts.outfit(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      hintText: 'Minimum 6 characters',
                      prefixIcon: const Icon(Icons.lock_outline_rounded,
                          color: textSecondary),
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: textSecondary,
                        ),
                      ),
                    ),
                  ),
                  if (_isRegister) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: _confirmPasswordController,
                      enabled: !_loading,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      style: GoogleFonts.outfit(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Confirm password',
                        hintText: 'Re-enter your password',
                        prefixIcon: const Icon(Icons.lock_reset_rounded,
                            color: textSecondary),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm),
                          icon: Icon(
                            _obscureConfirm
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _privacyRow(),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    _errorBanner(_error!),
                  ],
                  const SizedBox(height: 20),
                  _submitButton(),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => setState(() {
                              _isRegister = !_isRegister;
                              _error = null;
                            }),
                    child: Text(
                      _isRegister
                          ? 'Already have an account? Sign In'
                          : 'New to Reward Brick? Create Account',
                      style: GoogleFonts.outfit(
                        color: gold,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'One account per device',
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

  Widget _modeSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF17184B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x55A78BFA)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _modeTab(
              label: 'Register',
              selected: _isRegister,
              onTap: () => setState(() {
                _isRegister = true;
                _error = null;
              }),
            ),
          ),
          Expanded(
            child: _modeTab(
              label: 'Login',
              selected: !_isRegister,
              onTap: () => setState(() {
                _isRegister = false;
                _error = null;
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: _loading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          gradient: selected ? brandGradient : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            color: selected ? Colors.white : textTertiary,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _brandHeader() {
    return Row(
      children: [
        Image.asset(
          'assets/illustrations/rewardbrick_logo.png',
          width: 48,
          height: 48,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.grid_view_rounded,
            color: Colors.white,
            size: 36,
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
            side: const BorderSide(color: Color(0x80A78BFA), width: 1.4),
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
            style: bodySmall.copyWith(color: textSecondary, fontSize: 11.5),
          ),
        ),
      ],
    );
  }

  Widget _submitButton() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE54C), Color(0xFFFFA800)],
        ),
        borderRadius: BorderRadius.circular(radiusMedium),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFC107).withValues(alpha: .42),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _loading ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: const Color(0xFF1E103C),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: GoogleFonts.outfit(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        child: _loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Color(0xFF1E103C),
                ),
              )
            : Text(_isRegister ? 'Create Account' : 'Sign In'),
      ),
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: danger.withValues(alpha: .18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: danger.withValues(alpha: .5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 17, color: coral),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: bodySmall.copyWith(
                color: Colors.white,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
