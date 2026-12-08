import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tiny stale-while-revalidate cache (memory first, SharedPreferences second)
/// so every screen can render instantly on cold start or flaky networks.
class ApiCache {
  ApiCache._();

  static final ApiCache instance = ApiCache._();

  static const String _prefix = 'rb.cache.';

  final Map<String, _CacheEntry> _memory = {};

  Future<dynamic> read(String key) async {
    final entry = _memory[key];
    if (entry != null) {
      return entry.isExpired ? null : entry.value;
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefix$key');
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final at = decoded['at'];
      final ttl = decoded['ttl'];
      final value = decoded['data'];
      if (at is! int || ttl is! int) return null;
      final entry = _CacheEntry(
        value: value,
        storedAt: DateTime.fromMillisecondsSinceEpoch(at),
        ttl: Duration(milliseconds: ttl),
      );
      _memory[key] = entry;
      return entry.isExpired ? null : value;
    } catch (error) {
      debugPrint('Cache read failed for $key: $error');
      return null;
    }
  }

  /// Returns stale data even when expired — used for instant first paint.
  Future<dynamic> readStale(String key) async {
    final entry = _memory[key];
    if (entry != null) return entry.value;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefix$key');
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return decoded['data'];
    } catch (_) {
      return null;
    }
  }

  Future<void> write(
    String key,
    dynamic value, {
    Duration ttl = const Duration(seconds: 45),
  }) async {
    final now = DateTime.now();
    _memory[key] = _CacheEntry(value: value, storedAt: now, ttl: ttl);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '$_prefix$key',
        jsonEncode({
          'at': now.millisecondsSinceEpoch,
          'ttl': ttl.inMilliseconds,
          'data': value,
        }),
      );
    } catch (error) {
      debugPrint('Cache write failed for $key: $error');
    }
  }

  Future<void> clear() async {
    _memory.clear();
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith(_prefix)).toList();
    for (final key in keys) {
      await prefs.remove(key);
    }
  }
}

class _CacheEntry {
  _CacheEntry({required this.value, required this.storedAt, required this.ttl});

  final dynamic value;
  final DateTime storedAt;
  final Duration ttl;

  bool get isExpired => DateTime.now().difference(storedAt) > ttl;
}
