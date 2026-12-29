import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Everything needed to keep a device bound and a session alive.
class StoredSession {
  const StoredSession({
    required this.userId,
    required this.accessToken,
    required this.refreshToken,
    required this.deviceId,
    this.sessionId,
    this.email,
    this.fullName,
    this.accessExpiresAt,
  });

  final String userId;
  final String accessToken;
  final String refreshToken;
  final String deviceId;
  final String? sessionId;
  final String? email;
  final String? fullName;
  final DateTime? accessExpiresAt;

  bool get isExpired {
    final expiry = accessExpiresAt;
    if (expiry == null) return false;
    return DateTime.now().isAfter(expiry.subtract(const Duration(seconds: 20)));
  }

  StoredSession copyWith({
    String? accessToken,
    String? refreshToken,
    DateTime? accessExpiresAt,
    String? sessionId,
  }) {
    return StoredSession(
      userId: userId,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      deviceId: deviceId,
      sessionId: sessionId ?? this.sessionId,
      email: email,
      fullName: fullName,
      accessExpiresAt: accessExpiresAt ?? this.accessExpiresAt,
    );
  }
}

/// Secure, encrypted-at-rest storage for the auth session.
///
/// Access/refresh tokens live in the Android Keystore-backed secure storage;
/// only the non-sensitive `user_id` is mirrored into SharedPreferences because
/// the existing screens (and OneSignal) read it from there.
class TokenStore {
  TokenStore._();

  static final TokenStore instance = TokenStore._();

  static const String _kAccess = 'rb.access_token';
  static const String _kRefresh = 'rb.refresh_token';
  static const String _kUserId = 'rb.user_id';
  static const String _kSessionId = 'rb.session_id';
  static const String _kDeviceId = 'rb.device_id';
  static const String _kEmail = 'rb.email';
  static const String _kName = 'rb.full_name';
  static const String _kExpiry = 'rb.access_expires_at';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  StoredSession? _cached;
  bool _loaded = false;

  /// Last auth failure code (DEVICE_MISMATCH / SESSION_REVOKED / ...), useful
  /// for showing a dedicated lock screen instead of a generic snackbar.
  final ValueNotifier<String?> lastAuthError = ValueNotifier<String?>(null);

  Future<StoredSession?> session() async {
    if (_loaded && _cached != null) return _cached;

    // `user_id` in SharedPreferences is cleared by the existing logout flow,
    // so treat its absence as "no session" even if stale tokens remain.
    final prefs = await SharedPreferences.getInstance();
    final prefsUserId = prefs.getString('user_id');
    if (prefsUserId == null || prefsUserId.isEmpty) {
      _loaded = true;
      _cached = null;
      return null;
    }

    try {
      final values = await _storage.readAll();
      final access = values[_kAccess];
      final refresh = values[_kRefresh];
      final userId = values[_kUserId] ?? prefsUserId;
      if (access == null ||
          access.isEmpty ||
          refresh == null ||
          refresh.isEmpty) {
        _loaded = true;
        _cached = null;
        return null;
      }
      final expiryRaw = values[_kExpiry];
      _cached = StoredSession(
        userId: userId,
        accessToken: access,
        refreshToken: refresh,
        deviceId: values[_kDeviceId] ?? '',
        sessionId: values[_kSessionId],
        email: values[_kEmail],
        fullName: values[_kName],
        accessExpiresAt:
            expiryRaw == null ? null : DateTime.tryParse(expiryRaw),
      );
      _loaded = true;
      return _cached;
    } catch (error) {
      debugPrint('Could not read secure session: $error');
      return null;
    }
  }

  Future<void> save(StoredSession session) async {
    _cached = session;
    _loaded = true;
    await _storage.write(key: _kAccess, value: session.accessToken);
    await _storage.write(key: _kRefresh, value: session.refreshToken);
    await _storage.write(key: _kUserId, value: session.userId);
    await _storage.write(key: _kDeviceId, value: session.deviceId);
    if (session.sessionId != null) {
      await _storage.write(key: _kSessionId, value: session.sessionId);
    }
    if (session.email != null) {
      await _storage.write(key: _kEmail, value: session.email);
    }
    if (session.fullName != null) {
      await _storage.write(key: _kName, value: session.fullName);
    }
    if (session.accessExpiresAt != null) {
      await _storage.write(
        key: _kExpiry,
        value: session.accessExpiresAt!.toUtc().toIso8601String(),
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_id', session.userId);
    if (session.fullName != null && session.fullName!.isNotEmpty) {
      await prefs.setString('profile_name', session.fullName!);
    }
  }

  /// Stores rotated tokens without touching the identity fields.
  Future<void> updateTokens({
    required String accessToken,
    required String refreshToken,
    DateTime? accessExpiresAt,
    String? sessionId,
  }) async {
    final current = await session();
    if (current == null) return;
    await save(
      current.copyWith(
        accessToken: accessToken,
        refreshToken: refreshToken,
        accessExpiresAt: accessExpiresAt,
        sessionId: sessionId,
      ),
    );
  }

  Future<void> clear() async {
    _cached = null;
    _loaded = true;
    try {
      await _storage.deleteAll();
    } catch (error) {
      debugPrint('Could not clear secure storage: $error');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
  }

  Future<String?> get userId async => (await session())?.userId;
}

/// Parse a token bundle coming from the backend auth endpoints.
StoredSession? sessionFromAuthResponse(
  Map<String, dynamic> data, {
  required String deviceId,
}) {
  final user = data['user'];
  final tokens = data['tokens'];
  final sessionInfo = data['session'];
  if (user is! Map || tokens is! Map) return null;

  final access = tokens['access_token']?.toString();
  final refresh = tokens['refresh_token']?.toString();
  final userId = user['user_id']?.toString();
  if (access == null || access.isEmpty || refresh == null || refresh.isEmpty) {
    return null;
  }
  if (userId == null || userId.isEmpty) return null;

  final expiresIn = tokens['access_expires_in'];
  final seconds = expiresIn is num ? expiresIn.toInt() : 900;

  return StoredSession(
    userId: userId,
    accessToken: access,
    refreshToken: refresh,
    deviceId: sessionInfo is Map && sessionInfo['device_id'] != null
        ? sessionInfo['device_id'].toString()
        : deviceId,
    sessionId:
        sessionInfo is Map ? sessionInfo['session_id']?.toString() : null,
    email: user['email']?.toString(),
    fullName: user['full_name']?.toString(),
    accessExpiresAt: DateTime.now().add(Duration(seconds: seconds)),
  );
}
