import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Result of the native device-security probe.
class DeviceSecurityStatus {
  const DeviceSecurityStatus({
    required this.developerOptions,
    required this.usbDebugging,
    required this.mockLocation,
    required this.emulator,
    required this.rooted,
    required this.debuggerAttached,
    this.androidVersion,
    this.checkedAt,
  });

  final bool developerOptions;
  final bool usbDebugging;
  final bool mockLocation;
  final bool emulator;
  final bool rooted;
  final bool debuggerAttached;
  final String? androidVersion;
  final DateTime? checkedAt;

  /// Hard blockers: the app must not continue while either of these is on.
  bool get isCompromised => developerOptions || usbDebugging;

  bool get hasDeveloperOptions => developerOptions;
  bool get hasUsbDebugging => usbDebugging;

  /// Non-blocking risk signals reported to the backend for fraud scoring.
  bool get hasSecondaryRisk => mockLocation || emulator || rooted;

  List<String> get activeThreats {
    final threats = <String>[];
    if (developerOptions) threats.add('Developer options enabled');
    if (usbDebugging) threats.add('USB debugging enabled');
    if (mockLocation) threats.add('Mock location provider active');
    if (emulator) threats.add('Running on an emulator');
    if (rooted) threats.add('Device appears to be rooted');
    return threats;
  }

  Map<String, dynamic> toJson() => {
        'developer_options': developerOptions,
        'usb_debugging': usbDebugging,
        'mock_location': mockLocation,
        'emulator': emulator,
        'rooted': rooted,
        'debugger_attached': debuggerAttached,
      };

  factory DeviceSecurityStatus.fromMap(Map<dynamic, dynamic> map) {
    return DeviceSecurityStatus(
      developerOptions: map['developerOptions'] == true,
      usbDebugging: map['usbDebugging'] == true,
      mockLocation: map['mockLocation'] == true,
      emulator: map['emulator'] == true,
      rooted: map['rooted'] == true,
      debuggerAttached: map['debuggerAttached'] == true,
      androidVersion: map['androidVersion']?.toString(),
      checkedAt: map['checkedAt'] is num
          ? DateTime.fromMillisecondsSinceEpoch(
              (map['checkedAt'] as num).toInt())
          : null,
    );
  }

  static const DeviceSecurityStatus safe = DeviceSecurityStatus(
    developerOptions: false,
    usbDebugging: false,
    mockLocation: false,
    emulator: false,
    rooted: false,
    debuggerAttached: false,
  );
}

/// Stable, privacy-safe identity used for one-account ↔ one-device binding.
class DeviceIdentity {
  const DeviceIdentity({
    required this.deviceId,
    required this.model,
    required this.manufacturer,
    required this.osVersion,
    required this.platform,
    required this.isPhysicalDevice,
  });

  final String deviceId;
  final String model;
  final String manufacturer;
  final String osVersion;
  final String platform;
  final bool isPhysicalDevice;

  String get displayName => model.isEmpty ? 'Android device' : model;

  Map<String, dynamic> toJson() => {
        'device_id': deviceId,
        'device_name': displayName,
        'device_model': model,
        'platform': platform,
      };
}

/// Bridges to the native `rewardbrick/security` MethodChannel.
///
/// The Android side reads [Settings.Global.DEVELOPMENT_SETTINGS_ENABLED] and
/// [Settings.Global.ADB_ENABLED], which is the reliable, permission-free way to
/// detect Developer options / USB debugging. Everything degrades gracefully on
/// iOS, web, desktop and in tests so the app still boots on those platforms.
class DeviceSecurityService {
  DeviceSecurityService._();

  static final DeviceSecurityService instance = DeviceSecurityService._();

  static const MethodChannel _channel = MethodChannel('rewardbrick/security');
  static const String _fallbackIdKey = 'fallback_device_id';

  DeviceSecurityStatus? _cachedStatus;
  DeviceIdentity? _cachedIdentity;
  DateTime? _lastCheck;

  /// How long a cached probe is trusted before asking the OS again.
  static const Duration cacheTtl = Duration(seconds: 3);

  bool get isSupportedPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android;
  }

  Future<DeviceSecurityStatus> checkStatus({
    bool force = false,
    bool failClosed = false,
  }) async {
    if (!isSupportedPlatform) return DeviceSecurityStatus.safe;

    final last = _lastCheck;
    if (!force &&
        _cachedStatus != null &&
        last != null &&
        DateTime.now().difference(last) < cacheTtl) {
      return _cachedStatus!;
    }

    try {
      final raw = await _channel
          .invokeMethod<Map<dynamic, dynamic>>('getDeviceSecurityStatus')
          .timeout(const Duration(seconds: 4));
      if (raw == null ||
          (failClosed &&
              (!raw.containsKey('developerOptions') ||
                  !raw.containsKey('usbDebugging') ||
                  raw['developerOptions'] is! bool ||
                  raw['usbDebugging'] is! bool))) {
        throw StateError('The native device security status was incomplete.');
      }
      final status = DeviceSecurityStatus.fromMap(raw);
      _cachedStatus = status;
      _lastCheck = DateTime.now();
      return status;
    } on MissingPluginException {
      if (failClosed) {
        throw StateError('The native device security check is unavailable.');
      }
      return DeviceSecurityStatus.safe;
    } on PlatformException catch (error) {
      debugPrint('Device security probe failed: ${error.message}');
      if (failClosed) {
        throw StateError('The native device security check failed.');
      }
      return _cachedStatus ?? DeviceSecurityStatus.safe;
    } catch (error) {
      debugPrint('Device security probe failed: $error');
      if (failClosed) {
        throw StateError('The native device security check failed.');
      }
      return _cachedStatus ?? DeviceSecurityStatus.safe;
    }
  }

  Future<DeviceIdentity> identity({bool force = false}) async {
    if (_cachedIdentity != null && !force) return _cachedIdentity!;

    if (isSupportedPlatform) {
      try {
        final raw = await _channel
            .invokeMethod<Map<dynamic, dynamic>>('getDeviceIdentity')
            .timeout(const Duration(seconds: 4));
        if (raw != null && (raw['deviceId']?.toString().isNotEmpty ?? false)) {
          _cachedIdentity = DeviceIdentity(
            deviceId: raw['deviceId'].toString(),
            model: raw['model']?.toString() ?? '',
            manufacturer: raw['manufacturer']?.toString() ?? '',
            osVersion: raw['osVersion']?.toString() ?? '',
            platform: raw['platform']?.toString() ?? 'android',
            isPhysicalDevice: raw['isPhysicalDevice'] != false,
          );
          return _cachedIdentity!;
        }
      } catch (error) {
        debugPrint('Device identity probe failed: $error');
      }
    }

    _cachedIdentity = await _fallbackIdentity();
    return _cachedIdentity!;
  }

  /// Stable per-install identifier for platforms without a native channel.
  Future<DeviceIdentity> _fallbackIdentity() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_fallbackIdKey);
    if (id == null || id.isEmpty) {
      final random = Random.secure();
      id = List<String>.generate(
        32,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      await prefs.setString(_fallbackIdKey, id);
    }
    final platformName = kIsWeb ? 'web' : defaultTargetPlatform.name;
    return DeviceIdentity(
      deviceId: id,
      model: platformName,
      manufacturer: platformName,
      osVersion: '',
      platform: platformName,
      isPhysicalDevice: true,
    );
  }

  Future<bool> openDeveloperOptions() => _invokeBool('openDeveloperOptions');

  Future<bool> openApplicationSettings() =>
      _invokeBool('openApplicationSettings');

  Future<bool> openLocationSettings() => _invokeBool('openLocationSettings');

  /// Blocks screenshots / screen recording when [enabled] is true.
  Future<void> setSecureScreen(bool enabled) async {
    if (!isSupportedPlatform) return;
    try {
      await _channel.invokeMethod('setSecureScreen', {'enabled': enabled});
    } catch (error) {
      debugPrint('Could not toggle secure screen: $error');
    }
  }

  Future<bool> _invokeBool(String method) async {
    if (!isSupportedPlatform) return false;
    try {
      return await _channel.invokeMethod<bool>(method) ?? false;
    } catch (error) {
      debugPrint('$method failed: $error');
      return false;
    }
  }

  /// Convenience payload for the security report endpoint.
  Future<Map<String, dynamic>> attestationPayload() async {
    final status = await checkStatus(force: true);
    return {
      'flags': status.toJson(),
      'checked_at': DateTime.now().toUtc().toIso8601String(),
      'platform': isSupportedPlatform ? 'android' : defaultTargetPlatform.name,
      'app': 'rewardbrick',
    };
  }
}
