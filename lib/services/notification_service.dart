import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';

class NotificationService {
  static const _configuredAppId = String.fromEnvironment('ONESIGNAL_APP_ID');
  static Future<String?>? _appIdLookup;
  static Future<void>? _initialization;

  static Future<String?> _resolveAppId() {
    return _appIdLookup ??= () async {
      try {
        final response = await Dio().get(
          '${ApiService.baseUrl}/dashboard/notification-config',
          options: Options(
            connectTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 8),
          ),
        );
        final data = response.data;
        final appId = data is Map ? data['app_id'] : null;
        if (appId is String && appId.isNotEmpty) {
          if (_configuredAppId.isNotEmpty && _configuredAppId != appId) {
            debugPrint(
              'Ignoring the build-time OneSignal App ID; using the backend App ID so push subscriptions and admin sends share one app.',
            );
          }
          return appId;
        }
        if (_configuredAppId.isNotEmpty) return _configuredAppId;
        _appIdLookup = null;
        return null;
      } catch (error) {
        debugPrint('OneSignal app configuration could not be loaded: $error');
        if (_configuredAppId.isNotEmpty) return _configuredAppId;
        _appIdLookup = null;
        return null;
      }
    }();
  }

  static Future<bool> _ensureInitialized() async {
    try {
      if (_initialization != null) {
        await _initialization;
        return true;
      }
      final appId = await _resolveAppId();
      if (appId == null) return false;
      _initialization = OneSignal.initialize(appId);
      await _initialization;
      return true;
    } catch (error) {
      _initialization = null;
      debugPrint('OneSignal initialization failed: $error');
      return false;
    }
  }

  static Future<void> initializeForUser(String userId) async {
    if (userId.isEmpty || !await _ensureInitialized()) return;
    try {
      await OneSignal.login(userId);
    } catch (error) {
      debugPrint('OneSignal user registration failed: $error');
    }
  }

  static Future<bool> requestPermission() async {
    if (!await _ensureInitialized()) return false;
    late final bool granted;
    try {
      granted = await OneSignal.Notifications.requestPermission(false);
    } catch (error) {
      debugPrint('OneSignal permission request failed: $error');
      return false;
    }
    if (!granted) return false;
    try {
      await OneSignal.User.pushSubscription.optIn();
      return true;
    } catch (error) {
      debugPrint('OneSignal push subscription opt-in failed: $error');
      return false;
    }
  }

  static Future<void> registerAndRequestPermission(String userId) async {
    if (userId.isEmpty) return;
    await initializeForUser(userId);
    if (_initialization == null) return;

    final preferences = await SharedPreferences.getInstance();
    const promptedKey = 'onesignal_permission_prompted';
    if (preferences.getBool(promptedKey) ?? false) {
      try {
        if (OneSignal.User.pushSubscription.optedIn != true) {
          await OneSignal.User.pushSubscription.optIn();
        }
      } catch (error) {
        debugPrint('OneSignal push subscription opt-in failed: $error');
      }
      return;
    }

    final granted = await requestPermission();
    if (granted) await preferences.setBool(promptedKey, true);
  }

  static Future<void> logout() async {
    if (_initialization == null) return;
    try {
      await _initialization;
      await OneSignal.logout();
    } catch (error) {
      debugPrint('OneSignal logout failed: $error');
    }
  }
}
