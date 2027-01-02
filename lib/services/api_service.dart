import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/affiliate_post.dart';
import '../models/dashboard_banner.dart';
import '../models/leaderboard_entry.dart';
import '../models/redeem_card.dart';
import '../models/social_link.dart';
import 'api_cache.dart';
import 'device_security_service.dart';
import 'token_store.dart';

/// Human-readable API failure that also carries the machine-readable `code`
/// returned by the Reward Brick backend (`DEVICE_MISMATCH`, `SESSION_REVOKED`,
/// `DEVICE_SECURITY_BLOCKED`, ...).
class ApiRequestException implements Exception {
  final String message;
  final String? code;
  final int? statusCode;

  const ApiRequestException(this.message, {this.code, this.statusCode});

  bool get isDeviceMismatch => code == 'DEVICE_MISMATCH';
  bool get isSessionRevoked =>
      code == 'SESSION_REVOKED' || code == 'TOKEN_EXPIRED';
  bool get isSecurityBlocked => code == 'DEVICE_SECURITY_BLOCKED';

  @override
  String toString() => message;
}

class ApiService {
  // నీ Render బ్యాకెండ్ URL
  static const String baseUrl = 'https://rewardbrick-api.onrender.com/api/v1';
  // AdMantum API (నీ App ID 52007 తో)
  static const String adMantumApi =
      'https://admantum.com/api/v3/offers/?appid=52007&device=android';

  static const String appVersion = '1.0.0';

  final Dio _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 35),
    receiveTimeout: const Duration(seconds: 35),
    validateStatus: (status) => status != null && status < 500,
  ));

  final TokenStore _tokens = TokenStore.instance;
  Map<String, String> _providerLinks = const {};
  Future<bool>? _refreshFuture;

  ApiService() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            final isRewardBrickApi = options.uri.toString().startsWith(baseUrl);
            if (isRewardBrickApi) {
              final identity = await DeviceSecurityService.instance.identity();
              options.headers['X-Device-Id'] = identity.deviceId;
              options.headers['X-Device-Name'] =
                  Uri.encodeComponent(identity.displayName);
              options.headers['X-Platform'] = identity.platform;
              options.headers['X-App-Version'] = appVersion;

              if (options.extra['skipAuth'] != true) {
                final token = await _validAccessToken();
                if (token == null || token.isEmpty) {
                  throw const ApiRequestException(
                    'Your session expired. Please sign in again.',
                    code: 'SESSION_EXPIRED',
                    statusCode: 401,
                  );
                }
                options.headers['Authorization'] = 'Bearer $token';
              }
            }
            handler.next(options);
          } catch (error) {
            handler.reject(
              DioException(
                requestOptions: options,
                error: error,
                message:
                    error is ApiRequestException ? error.message : '$error',
                type: DioExceptionType.unknown,
              ),
            );
          }
        },
      ),
    );
  }

  String? providerLink(String providerName) =>
      _providerLinks[providerName.toLowerCase()];

  Future<String?> currentUserId() async => _tokens.userId;

  // ==========================================================================
  // SESSION / TOKEN MANAGEMENT
  // ==========================================================================

  /// True when a stored session exists and its access token is usable.
  Future<bool> bootstrapSession() async {
    final session = await _tokens.session();
    if (session == null || session.refreshToken.isEmpty) return false;
    if (!session.isExpired) return true;
    try {
      final refreshed =
          await _refreshSession().timeout(const Duration(seconds: 25));
      if (refreshed) return true;
    } catch (_) {
      // Transient timeout/offline: keep stored session unless server revoked it.
    }
    final latestSession = await _tokens.session();
    final authErr = _tokens.lastAuthError.value;
    if (latestSession != null &&
        authErr != 'SESSION_REVOKED' &&
        authErr != 'DEVICE_MISMATCH' &&
        authErr != 'INVALID_TOKEN') {
      return true;
    }
    return false;
  }

  Future<String?> _validAccessToken() async {
    final session = await _tokens.session();
    if (session == null) return null;
    if (session.isExpired) {
      final refreshed = await _refreshSession();
      if (!refreshed) {
        final latest = await _tokens.session();
        if (latest != null && latest.accessToken.isNotEmpty) {
          return latest.accessToken;
        }
        throw const ApiRequestException(
          'Your secure session has expired. Please sign in again.',
          code: 'SESSION_EXPIRED',
          statusCode: 401,
        );
      }
      return (await _tokens.session())?.accessToken;
    }
    return session.accessToken;
  }

  Future<bool> _refreshSession() {
    final inFlight = _refreshFuture;
    if (inFlight != null) return inFlight;

    final future = _performRefresh();
    _refreshFuture = future;
    future.whenComplete(() => _refreshFuture = null);
    return future;
  }

  Future<bool> _performRefresh() async {
    final session = await _tokens.session();
    if (session == null) return false;

    try {
      final response = await _dio.post(
        '/auth/refresh',
        data: {
          'refresh_token': session.refreshToken,
          'device_id': session.deviceId,
        },
        options: Options(
          validateStatus: (_) => true,
          extra: {'skipAuth': true},
        ),
      );
      final data = response.data;
      if (response.statusCode == 200 && data is Map && data['tokens'] is Map) {
        final tokens = Map<String, dynamic>.from(data['tokens'] as Map);
        final access = tokens['access_token']?.toString();
        final refresh = tokens['refresh_token']?.toString();
        if (access != null && refresh != null) {
          final expiresIn = tokens['access_expires_in'];
          await _tokens.updateTokens(
            accessToken: access,
            refreshToken: refresh,
            accessExpiresAt: DateTime.now().add(
              Duration(seconds: expiresIn is num ? expiresIn.toInt() : 900),
            ),
            sessionId: data['session'] is Map
                ? (data['session'] as Map)['session_id']?.toString()
                : null,
          );
          return true;
        }
      }

      final code = data is Map ? data['code']?.toString() : null;
      _tokens.lastAuthError.value = code ?? 'SESSION_EXPIRED';
      if (code == 'SESSION_REVOKED' ||
          code == 'DEVICE_MISMATCH' ||
          code == 'INVALID_TOKEN') {
        await _hardSignOut();
      }
      return false;
    } catch (error) {
      debugPrint('Token refresh failed: $error');
      return false;
    }
  }

  Future<void> _hardSignOut() async {
    try {
      await _tokens.clear();
      await ApiCache.instance.clear();
    } catch (error) {
      debugPrint('Hard sign-out failed: $error');
    }
  }

  // ==========================================================================
  // AUTHENTICATION
  // ==========================================================================

  Future<Map<String, dynamic>> _devicePayload({bool force = false}) async {
    final identity =
        await DeviceSecurityService.instance.identity(force: force);
    final status = await DeviceSecurityService.instance.checkStatus(
      force: force,
      failClosed: true,
    );
    return {
      ...identity.toJson(),
      'device_security': status.toJson(),
    };
  }

  Future<Map<String, dynamic>> _authenticate(
    String path,
    Map<String, dynamic> body,
  ) async {
    late final DeviceSecurityStatus security;
    try {
      security = await DeviceSecurityService.instance.checkStatus(
        force: true,
        failClosed: true,
      );
    } catch (_) {
      throw const ApiRequestException(
        'Reward Brick could not verify this device. Please try again.',
        code: 'DEVICE_SECURITY_UNAVAILABLE',
      );
    }
    if (security.isCompromised) {
      throw const ApiRequestException(
        'Developer options or USB debugging detected. Disable them in Settings before signing in.',
        code: 'DEVICE_SECURITY_BLOCKED',
        statusCode: 403,
      );
    }

    final device = await _devicePayload(force: true);
    try {
      final response = await _dio.post(
        path,
        data: {...body, ...device},
        options: Options(
          validateStatus: (_) => true,
          extra: {'skipAuth': true},
        ),
      );
      final data = response.data;
      final status = response.statusCode ?? 0;

      if ((status == 200 || status == 201) && data is Map) {
        final map = Map<String, dynamic>.from(data);
        final session = sessionFromAuthResponse(
          map,
          deviceId: device['device_id']?.toString() ?? '',
        );
        if (session == null) {
          throw const ApiRequestException(
            'The server returned an invalid session. Please try again.',
            code: 'INVALID_RESPONSE',
          );
        }
        await _tokens.save(session);
        _tokens.lastAuthError.value = null;
        final user = map['user'];
        return user is Map
            ? Map<String, dynamic>.from(user)
            : <String, dynamic>{'user_id': session.userId};
      }

      throw _errorFromPayload(data, status);
    } on DioException catch (error) {
      throw _errorFromDio(
          error, 'Could not connect to Reward Brick. Check your connection.');
    }
  }

  Future<Map<String, dynamic>> signInWithGoogle({
    required String idToken,
    String? name,
  }) {
    return _authenticate('/users/google-register', {
      'id_token': idToken,
      'name': (name ?? '').trim(),
    });
  }

  Future<Map<String, dynamic>> registerWithEmail({
    required String email,
    required String password,
    String? name,
  }) {
    return _authenticate('/users/register', {
      'email': email.trim(),
      'password': password,
      'name': (name ?? '').trim(),
    });
  }

  Future<Map<String, dynamic>> loginWithEmail({
    required String email,
    required String password,
  }) {
    return _authenticate('/users/login', {
      'email': email.trim(),
      'password': password,
    });
  }

  Future<void> logout() async {
    try {
      final session = await _tokens.session();
      if (session != null) {
        await _dio.post(
          '/auth/logout',
          data: {'refresh_token': session.refreshToken},
          options: Options(validateStatus: (_) => true),
        );
      }
    } catch (error) {
      debugPrint('Logout call failed: $error');
    } finally {
      await _hardSignOut();
    }
  }

  Future<Map<String, dynamic>> getSecurityStatus() async {
    try {
      final response = await _dio.get('/security/status');
      final data = response.data;
      if (response.statusCode == 200 && data is Map) {
        return Map<String, dynamic>.from(data);
      }
      throw _errorFromPayload(data, response.statusCode ?? 0);
    } on DioException catch (error) {
      throw _errorFromDio(error, 'Could not load the device security status.');
    }
  }

  /// Reports developer-option / emulator flags for fraud scoring. Best effort:
  /// never blocks the UI and never throws.
  Future<void> reportSecurityFlags({String? reason}) async {
    try {
      final payload = await DeviceSecurityService.instance.attestationPayload();
      await _dio.post('/security/report', data: {
        ...payload,
        if (reason != null) 'reason': reason,
      });
    } catch (error) {
      debugPrint('Security report skipped: $error');
    }
  }

  // ==========================================================================
  // PROFILE / DASHBOARD
  // ==========================================================================

  Future<Response?> getUserProfile(String userId) async {
    try {
      final response = await _dio.get('/users/profile/$userId');
      if (response.statusCode != 200) {
        throw _errorFromPayload(response.data, response.statusCode ?? 0);
      }
      final data = response.data;
      if (data is! Map || data['user'] is! Map || data['stats'] is! Map) {
        throw const FormatException('Invalid profile response.');
      }
      return response;
    } on DioException catch (error) {
      throw _errorFromDio(
          error, 'Could not connect to your profile. Please try again.');
    }
  }

  Future<List<Map<String, dynamic>>> getCompletedTasks(String userId) async {
    try {
      final response = await _dio.get('/users/completed-tasks/$userId');
      final data = response.data;
      if (response.statusCode != 200 ||
          data is! Map ||
          data['tasks'] is! List) {
        throw _errorFromPayload(data, response.statusCode ?? 0,
            fallback: 'Could not load completed tasks.');
      }
      return (data['tasks'] as List).map((task) {
        if (task is! Map) {
          throw const FormatException('Invalid completed task.');
        }
        return Map<String, dynamic>.from(task);
      }).toList(growable: false);
    } on DioException catch (error) {
      throw _errorFromDio(error,
          'Could not connect to your completed tasks. Please try again.');
    }
  }

  Future<Map<String, dynamic>> getUserStats(String userId) async {
    try {
      final response = await _dio.get('/users/stats/$userId');
      final data = response.data;
      if (data is Map && data['stats'] is Map) {
        return Map<String, dynamic>.from(data['stats'] as Map);
      }
      if (data is Map && data['data'] is Map && data['data']['stats'] is Map) {
        return Map<String, dynamic>.from(data['data']['stats'] as Map);
      }
      return {};
    } catch (_) {
      return {};
    }
  }

  Future<List<DashboardBanner>> getDashboardBanners({
    bool forceRefresh = false,
  }) async {
    const cacheKey = 'dashboard.banners';
    if (!forceRefresh) {
      final cached = await _readDashboardBanners(cacheKey, stale: false);
      if (cached != null) return cached;
    }
    try {
      final response = await _dio.get(
        '/dashboard/banners',
        options: Options(
          connectTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 20),
        ),
      );
      final data = response.data;
      if (response.statusCode != 200 ||
          data is! Map ||
          data['banners'] is! List) {
        throw const FormatException('Invalid dashboard cards response.');
      }
      final banners = data['banners'] as List;
      // Validate before caching so a malformed payload never poisons the cache.
      _decodeBanners(banners);
      await ApiCache.instance
          .write(cacheKey, banners, ttl: const Duration(minutes: 15));
      return _decodeBanners(banners);
    } on DioException catch (error) {
      debugPrint('Dashboard cards could not be loaded: $error');
      final stale = await _readDashboardBanners(cacheKey, stale: true);
      if (stale != null) return stale;
      rethrow;
    } on FormatException catch (error) {
      debugPrint('Dashboard cards response was invalid: $error');
      final stale = await _readDashboardBanners(cacheKey, stale: true);
      if (stale != null) return stale;
      rethrow;
    }
  }

  Future<List<DashboardBanner>?> _readDashboardBanners(
    String key, {
    required bool stale,
  }) async {
    final cached = stale
        ? await ApiCache.instance.readStale(key)
        : await ApiCache.instance.read(key);
    if (cached is! List) return null;
    try {
      return _decodeBanners(cached);
    } on FormatException catch (error) {
      debugPrint('Cached dashboard cards were invalid: $error');
      return null;
    }
  }

  List<DashboardBanner> _decodeBanners(List raw) {
    return raw.map((banner) {
      if (banner is! Map) {
        throw const FormatException('Invalid dashboard card.');
      }
      return DashboardBanner.fromJson(Map<String, dynamic>.from(banner));
    }).toList(growable: false);
  }

  Future<List<AffiliatePost>> getAffiliatePosts({
    bool forceRefresh = false,
  }) async {
    const cacheKey = 'dashboard.affiliates';
    final cached = forceRefresh ? null : await ApiCache.instance.read(cacheKey);
    if (cached is List) return _decodeAffiliatePosts(cached);
    try {
      final response = await _dio.get(
        '/dashboard/affiliate-posts',
        options: Options(
          connectTimeout: const Duration(seconds: 6),
          sendTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 6),
        ),
      );
      final data = response.data;
      if (response.statusCode != 200 ||
          data is! Map ||
          data['posts'] is! List) {
        throw const ApiRequestException('Could not load affiliate posts.');
      }
      final posts = data['posts'] as List;
      _decodeAffiliatePosts(posts);
      await ApiCache.instance
          .write(cacheKey, posts, ttl: const Duration(seconds: 45));
      return _decodeAffiliatePosts(posts);
    } on DioException catch (error) {
      final stale = await ApiCache.instance.readStale(cacheKey);
      if (stale is List) return _decodeAffiliatePosts(stale);
      throw _errorFromDio(error, 'Could not load affiliate posts.');
    }
  }

  List<AffiliatePost> _decodeAffiliatePosts(List raw) {
    return raw.map((post) {
      if (post is! Map) {
        throw const FormatException('Invalid affiliate post.');
      }
      return AffiliatePost.fromJson(Map<String, dynamic>.from(post));
    }).toList(growable: false);
  }

  Future<List<SocialLink>> getSocialLinks({bool forceRefresh = false}) async {
    const cacheKey = 'dashboard.socialLinks';
    final cached = forceRefresh ? null : await ApiCache.instance.read(cacheKey);
    if (cached is List) return _decodeSocialLinks(cached);
    try {
      final response = await _dio.get(
        '/dashboard/social-links',
        options: Options(
          connectTimeout: const Duration(seconds: 6),
          sendTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 6),
        ),
      );
      final data = response.data;
      if (response.statusCode != 200 ||
          data is! Map ||
          data['social_links'] is! List) {
        throw const ApiRequestException('Could not load social links.');
      }
      final links = data['social_links'] as List;
      _decodeSocialLinks(links);
      await ApiCache.instance
          .write(cacheKey, links, ttl: const Duration(seconds: 60));
      return _decodeSocialLinks(links);
    } on DioException catch (error) {
      final stale = await ApiCache.instance.readStale(cacheKey);
      if (stale is List) return _decodeSocialLinks(stale);
      throw _errorFromDio(error, 'Could not load social links.');
    }
  }

  List<SocialLink> _decodeSocialLinks(List raw) {
    return raw.map((link) {
      if (link is! Map) {
        throw const FormatException('Invalid social link.');
      }
      return SocialLink.fromJson(Map<String, dynamic>.from(link));
    }).toList(growable: false);
  }

  Future<List<RedeemCard>> getRedeemCards({bool forceRefresh = false}) async {
    const cacheKey = 'dashboard.redeemCards';
    final cached = forceRefresh ? null : await ApiCache.instance.read(cacheKey);
    if (cached is List) return _decodeRedeemCards(cached);
    try {
      final response = await _dio.get(
        '/dashboard/redeem-cards',
        options: Options(
          connectTimeout: const Duration(seconds: 6),
          sendTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 6),
        ),
      );
      final data = response.data;
      if (response.statusCode != 200 ||
          data is! Map ||
          data['cards'] is! List) {
        throw const ApiRequestException('Could not load redemption cards.');
      }
      final cards = data['cards'] as List;
      _decodeRedeemCards(cards);
      await ApiCache.instance
          .write(cacheKey, cards, ttl: const Duration(seconds: 45));
      return _decodeRedeemCards(cards);
    } on DioException catch (error) {
      final stale = await ApiCache.instance.readStale(cacheKey);
      if (stale is List) return _decodeRedeemCards(stale);
      throw _errorFromDio(error, 'Could not load redemption cards.');
    }
  }

  List<RedeemCard> _decodeRedeemCards(List raw) {
    return raw.map((card) {
      if (card is! Map) {
        throw const FormatException('Invalid redemption card.');
      }
      return RedeemCard.fromJson(Map<String, dynamic>.from(card));
    }).toList(growable: false);
  }

  Future<Map<String, String>> getAppContent({bool forceRefresh = false}) async {
    const cacheKey = 'dashboard.appContent';
    final cached = forceRefresh ? null : await ApiCache.instance.read(cacheKey);
    if (cached is Map) {
      return cached.map(
        (key, value) => MapEntry(key.toString(), value is String ? value : ''),
      );
    }
    try {
      final response = await _dio.get(
        '/dashboard/app-content',
        options: Options(
          connectTimeout: const Duration(seconds: 6),
          sendTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 6),
        ),
      );
      final data = response.data;
      if (response.statusCode != 200 ||
          data is! Map ||
          data['content'] is! Map) {
        throw const ApiRequestException('Could not load app information.');
      }
      final content = Map<String, dynamic>.from(data['content'] as Map);
      final normalized = content.map(
        (key, value) => MapEntry(key, value is String ? value : ''),
      );
      await ApiCache.instance
          .write(cacheKey, normalized, ttl: const Duration(seconds: 60));
      return normalized;
    } on DioException catch (error) {
      final stale = await ApiCache.instance.readStale(cacheKey);
      if (stale is Map) {
        return stale.map(
          (key, value) =>
              MapEntry(key.toString(), value is String ? value : ''),
        );
      }
      throw _errorFromDio(error, 'Could not load app information.');
    }
  }

  /// Single round trip that returns everything the home screen needs.
  /// Falls back cleanly when an older backend does not expose it yet.
  Future<Map<String, dynamic>?> getBootstrap(String userId) async {
    const cacheKey = 'dashboard.bootstrap';
    try {
      final response = await _dio.get(
        '/dashboard/bootstrap',
        queryParameters: {'userId': userId},
        options: Options(
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      );
      final data = response.data;
      if (response.statusCode == 200 && data is Map && data['profile'] is Map) {
        final map = Map<String, dynamic>.from(data);
        await ApiCache.instance
            .write(cacheKey, map, ttl: const Duration(seconds: 20));
        return map;
      }
      return null;
    } catch (error) {
      debugPrint('Bootstrap endpoint unavailable: $error');
      final stale = await ApiCache.instance.readStale(cacheKey);
      return stale is Map ? Map<String, dynamic>.from(stale) : null;
    }
  }

  Future<LeaderboardPage> getLeaderboard(
    String userId, {
    int limit = 50,
    int offset = 0,
  }) async {
    late final Response<dynamic> response;
    try {
      response = await _dio.get(
        '/users/leaderboard',
        queryParameters: {
          'userId': userId,
          'limit': limit,
          'offset': offset,
        },
      );
    } on DioException catch (error) {
      throw _errorFromDio(
        error,
        'Could not connect to the leaderboard. Please try again.',
      );
    }

    final data = response.data;
    if (response.statusCode != 200 ||
        data is! Map ||
        data['entries'] is! List) {
      throw _errorFromPayload(
        data,
        response.statusCode ?? 0,
        fallback: 'The leaderboard response was invalid. Please try again.',
      );
    }

    final totalUsers = _integerValue(data['total_users']);
    final hasMore = data['has_more'];
    final currentUserRank = data['current_user_rank'] == null
        ? null
        : _integerValue(data['current_user_rank']);
    final currentUserCoins = data['current_user_coins'] == null
        ? null
        : _integerValue(data['current_user_coins']);
    if (totalUsers == null ||
        totalUsers < 0 ||
        hasMore is! bool ||
        (data['current_user_rank'] != null &&
            (currentUserRank == null || currentUserRank < 1)) ||
        (data['current_user_coins'] != null &&
            (currentUserCoins == null || currentUserCoins < 0)) ||
        ((currentUserRank == null) != (currentUserCoins == null))) {
      throw const FormatException('Invalid leaderboard response.');
    }

    final entries = (data['entries'] as List).map((entry) {
      if (entry is! Map) {
        throw const FormatException('Invalid leaderboard entry.');
      }
      final rank = _integerValue(entry['rank']);
      final coinsEarned = _integerValue(entry['coins_earned']);
      final name = entry['name'];
      final isCurrentUser = entry['is_current_user'];
      if (rank == null ||
          rank < 1 ||
          coinsEarned == null ||
          coinsEarned < 0 ||
          name is! String ||
          isCurrentUser is! bool) {
        throw const FormatException('Invalid leaderboard entry.');
      }
      return LeaderboardEntry(
        rank: rank,
        name: name,
        coinsEarned: coinsEarned,
        isCurrentUser: isCurrentUser,
      );
    }).toList(growable: false);

    return LeaderboardPage(
      entries: entries,
      currentUserRank: currentUserRank,
      currentUserCoins: currentUserCoins,
      totalUsers: totalUsers,
      hasMore: hasMore,
    );
  }

  int? _integerValue(dynamic value) {
    if (value is int) return value;
    if (value is num && value.isFinite) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  // Load only admin-approved and admin-priced offers from the backend.
  Future<List<dynamic>> getLiveOffers(String userId) async {
    final res = await _dio.get(
      '/tasks/list',
      queryParameters: {'userId': userId},
      options: Options(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );
    final responseData = res.data;
    final dataMap = responseData is Map && responseData['data'] is Map
        ? Map<String, dynamic>.from(responseData['data'] as Map)
        : responseData;
    if (dataMap is Map && dataMap['provider_links'] is Map) {
      _providerLinks = Map<String, dynamic>.from(
        dataMap['provider_links'] as Map,
      ).map(
        (name, value) => MapEntry(name.toLowerCase(), value.toString()),
      );
    }
    if (dataMap is Map && dataMap['offers'] is List) {
      return (dataMap['offers'] as List).where((offer) {
        if (offer is! Map) return false;
        if (offer['source'] == 'admin_managed') return true;
        final link = (offer['offer_link'] ??
                offer['link_url'] ??
                offer['target_link'] ??
                '')
            .toString();
        return link.isNotEmpty;
      }).toList();
    }
    return [];
  }

  Future<List<dynamic>> getHomeContent(String userId) async {
    return getLiveOffers(userId);
  }

  Future<Map<String, dynamic>> getDailyTasks(String userId) async {
    final cacheKey = 'tasks.daily.$userId';
    final cached = await ApiCache.instance.read(cacheKey);
    if (cached is Map) {
      return Map<String, dynamic>.from(cached);
    }
    try {
      final response = await _dio.get(
        '/tasks/daily',
        queryParameters: {'userId': userId},
      );
      final data = response.data;
      if (response.statusCode != 200 ||
          data is! Map ||
          data['tasks'] is! List ||
          data['diamonds'] is! num ||
          data['coins_per_diamond'] is! num) {
        throw _errorFromPayload(data, response.statusCode ?? 0,
            fallback: 'Could not load daily tasks.');
      }
      final map = Map<String, dynamic>.from(data);
      await ApiCache.instance
          .write(cacheKey, map, ttl: const Duration(seconds: 10));
      return map;
    } on DioException catch (error) {
      throw _errorFromDio(
          error, 'Could not connect to daily tasks. Please try again.');
    }
  }

  Future<String> uploadTaskProof(
    String userId,
    Uint8List image,
    String contentType,
  ) async {
    try {
      final response = await _dio.post(
        '/tasks/proof-upload',
        queryParameters: {'userId': userId},
        data: image,
        options: Options(
          contentType: contentType,
          headers: {Headers.contentLengthHeader: image.length},
        ),
      );
      final data = response.data;
      if (response.statusCode != 201 ||
          data is! Map ||
          data['secure_url'] is! String) {
        throw _errorFromPayload(data, response.statusCode ?? 0,
            fallback: 'Could not upload your screenshot.');
      }
      return data['secure_url'] as String;
    } on DioException catch (error) {
      throw _errorFromDio(
          error, 'Could not upload your screenshot. Please try again.');
    }
  }

  Future<void> submitDailyTaskProof(
    String userId,
    int taskId,
    String proofUrl,
  ) async {
    try {
      final response = await _dio.post(
        '/tasks/daily/$taskId/submit',
        data: {'userId': userId, 'proof_url': proofUrl},
      );
      if (response.statusCode != 201) {
        throw _errorFromPayload(response.data, response.statusCode ?? 0,
            fallback: 'Could not submit this task.');
      }
      await ApiCache.instance.clear();
    } on DioException catch (error) {
      throw _errorFromDio(
          error, 'Could not submit this task. Please try again.');
    }
  }

  Future<Map<String, dynamic>> redeemDiamonds(
    String userId,
    int diamonds,
  ) async {
    try {
      final response = await _dio.post(
        '/tasks/diamonds/redeem',
        data: {'userId': userId, 'diamonds': diamonds},
      );
      final data = response.data;
      if (response.statusCode != 200 ||
          data is! Map ||
          data['diamonds'] is! num ||
          data['coins_credited'] is! num ||
          data['wallet_balance'] is! num) {
        throw _errorFromPayload(data, response.statusCode ?? 0,
            fallback: 'Could not redeem diamonds.');
      }
      await ApiCache.instance.clear();
      return Map<String, dynamic>.from(data);
    } on DioException catch (error) {
      throw _errorFromDio(
          error, 'Could not redeem diamonds. Please try again.');
    }
  }

  Future<Response> redeemCard(
    String userId,
    int cardId, {
    String upiId = '',
    String qrCodeUrl = '',
  }) async {
    try {
      final response = await _dio.post('/users/withdraw', data: {
        'user_id': userId,
        'redeem_card_id': cardId,
        'upi_id': upiId,
        'qr_code_url': qrCodeUrl,
      });
      if (response.statusCode != 200) {
        throw _errorFromPayload(response.data, response.statusCode ?? 0,
            fallback: 'Redemption request could not be submitted.');
      }
      await ApiCache.instance.clear();
      return response;
    } on DioException catch (error) {
      throw _errorFromDio(
        error,
        'Could not submit your redemption request. Please try again.',
      );
    }
  }

  Future<Response> requestUpiWithdrawal(
    String userId, {
    required int amountCoins,
    String upiId = '',
    String qrCodeUrl = '',
  }) async {
    try {
      final response = await _dio.post('/users/withdraw', data: {
        'user_id': userId,
        'amount_coins': amountCoins,
        'upi_id': upiId,
        'qr_code_url': qrCodeUrl,
      });
      if (response.statusCode != 200) {
        throw _errorFromPayload(response.data, response.statusCode ?? 0,
            fallback: 'UPI withdrawal request could not be submitted.');
      }
      await ApiCache.instance.clear();
      return response;
    } on DioException catch (error) {
      throw _errorFromDio(
        error,
        'Could not submit your UPI withdrawal request. Please try again.',
      );
    }
  }

  Future<List<dynamic>> getWithdrawalHistory(String userId) async {
    final response = await _dio.get('/withdrawals/history/$userId');
    final data = response.data;
    if (response.statusCode == 200 &&
        data is Map &&
        data['withdrawals'] is List) {
      return List<dynamic>.from(data['withdrawals'] as List);
    }
    throw const ApiRequestException('Could not load redemption history.');
  }

  Future<List<dynamic>> getTransactionHistory(String userId) async {
    final response = await _dio.get('/wallet/transaction-history/$userId');
    final data = response.data;
    if (response.statusCode == 200 &&
        data is Map &&
        data['transactions'] is List) {
      return List<dynamic>.from(data['transactions'] as List);
    }
    throw const ApiRequestException('Could not load transaction history.');
  }

  Future<Map<String, dynamic>> getWalletActivity(
    String userId, {
    int limit = 30,
    int offset = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/users/activity/$userId',
        queryParameters: {'limit': limit, 'offset': offset},
      );
      final data = response.data;
      if (response.statusCode == 200 &&
          data is Map &&
          data['activity'] is List &&
          data['has_more'] is bool) {
        return {
          'activity': List<dynamic>.from(data['activity'] as List),
          'has_more': data['has_more'] as bool,
        };
      }
      throw _errorFromPayload(data, response.statusCode ?? 0,
          fallback: 'Could not load wallet activity.');
    } on DioException catch (error) {
      throw _errorFromDio(
          error, 'Could not load wallet activity. Please try again.');
    }
  }

  Future<Map<String, dynamic>> startDailyBonusSession(String userId) async {
    try {
      final response = await _dio.post(
        '/users/daily-bonus/session',
        data: {'userId': userId},
      );
      final data = response.data;
      if (response.statusCode == 200 &&
          data is Map &&
          data['session_id'] is String) {
        return Map<String, dynamic>.from(data);
      }
      throw _errorFromPayload(data, response.statusCode ?? 0,
          fallback: 'Could not start the daily bonus.');
    } on DioException catch (error) {
      throw _errorFromDio(
          error, 'Could not start the daily bonus. Please try again.');
    }
  }

  Future<Map<String, dynamic>> getDailyBonusSession(
    String userId,
    String sessionId,
  ) async {
    try {
      final response = await _dio.get(
        '/users/daily-bonus/session/$sessionId',
        queryParameters: {'userId': userId},
      );
      final data = response.data;
      if (response.statusCode == 200 &&
          data is Map &&
          data['verified_ads'] is num &&
          data['claimed'] is bool) {
        return Map<String, dynamic>.from(data);
      }
      throw _errorFromPayload(data, response.statusCode ?? 0,
          fallback: 'Could not check the daily bonus status.');
    } on DioException catch (error) {
      throw _errorFromDio(
        error,
        'Could not check the daily bonus status. Please try again.',
      );
    }
  }

  // ==========================================================================
  // PRELOAD / WARM-UP (instant first paint)
  // ==========================================================================

  /// Fires the read-only dashboard calls in parallel right after the splash
  /// screen so the home tab renders from cache instead of waiting on network.
  Future<void> warmup(String userId) async {
    await Future.wait<void>([
      () async {
        try {
          await getDashboardBanners();
        } catch (_) {}
      }(),
      () async {
        try {
          await getAffiliatePosts();
        } catch (_) {}
      }(),
      () async {
        try {
          await getRedeemCards();
        } catch (_) {}
      }(),
      () async {
        try {
          await getAppContent();
        } catch (_) {}
      }(),
      () async {
        try {
          await getBootstrap(userId);
        } catch (_) {}
      }(),
    ]);
  }

  // ==========================================================================
  // ERROR MAPPING
  // ==========================================================================

  ApiRequestException _errorFromPayload(
    dynamic data,
    int statusCode, {
    String fallback = 'Something went wrong. Please try again.',
  }) {
    String? message;
    String? code;
    if (data is Map) {
      if (data['message'] is String) message = data['message'] as String;
      if (data['error'] is String && message == null) {
        message = data['error'] as String;
      }
      code = data['code']?.toString();
    } else if (data is String && data.trim().isNotEmpty && data.length < 300) {
      message = data;
    }
    return ApiRequestException(
      message ?? fallback,
      code: code,
      statusCode: statusCode == 0 ? null : statusCode,
    );
  }

  ApiRequestException _errorFromDio(DioException error, String fallback) {
    final status = error.response?.statusCode;
    final payload = error.response?.data;
    if (payload is Map &&
        (payload['message'] is String || payload['code'] != null)) {
      return _errorFromPayload(payload, status ?? 0, fallback: fallback);
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const ApiRequestException(
        'The server is taking too long to respond. Please try again.',
        code: 'TIMEOUT',
      );
    }
    if (error.type == DioExceptionType.connectionError) {
      return const ApiRequestException(
        'You appear to be offline. Check your connection and try again.',
        code: 'OFFLINE',
      );
    }
    if (status == 401) {
      return const ApiRequestException(
        'Your secure session has ended. Please sign in again.',
        code: 'UNAUTHORIZED',
        statusCode: 401,
      );
    }
    return ApiRequestException(fallback, statusCode: status);
  }
}
