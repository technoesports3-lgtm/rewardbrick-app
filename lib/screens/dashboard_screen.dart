import 'dart:async';
import 'dart:math' as math;
import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/affiliate_post.dart';
import '../models/dashboard_banner.dart';
import '../models/redeem_card.dart';
import '../models/social_link.dart';
import '../services/ad_service.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme_design_system.dart';
import '../widgets/aurora_background.dart';
import '../widgets/loading_states.dart';
import 'auth_screen.dart';
import 'completed_tasks_screen.dart';
import 'content_webview_screen.dart';
import 'daily_tasks_screen.dart';
import 'leaderboard_screen.dart';
import 'offer_detail_screen.dart';
import 'wallet_activity_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const _deepBlue = textDark;
  static const _blue = primaryDarkBlue;
  static const _shadowBlue = Color(0xFFE7DFF1);

  final ApiService _api = ApiService();
  final AdService _adService = AdService();
  final TextEditingController _offerSearchController = TextEditingController();
  final TextEditingController _upiIdController = TextEditingController();
  final TextEditingController _upiCoinsController =
      TextEditingController(text: '2500');
  XFile? _upiQrImage;
  String? _upiError;
  final ValueNotifier<String> _offerSearch = ValueNotifier('');
  int _currentIndex = 0;
  final List<int> _tabHistory = [];
  String _userId = '';
  String _userName = 'there';
  String _userEmail = '';
  num _totalEarned = 0;
  num _offersCompleted = 0;
  num _totalRedeemed = 0;
  num _balance = 0;
  bool _loadingProfile = true;
  bool _loadingCompletedTasks = true;
  bool _hasCachedProfile = false;
  bool _withdrawalLoading = false;
  bool _loadingWalletHistory = false;
  bool _loadingOffers = true;
  bool _loadingAffiliatePosts = false;
  bool _loadingSocialLinks = false;
  bool _loadingRedeemCards = false;
  List<dynamic> _offers = [];
  List<dynamic> _withdrawalHistory = [];
  List<dynamic> _transactionHistory = [];
  List<Map<String, dynamic>> _completedTasks = const [];
  List<DashboardBanner> _dashboardBanners = const [];
  List<AffiliatePost> _affiliatePosts = const [];
  List<SocialLink> _socialLinks = const [];
  List<RedeemCard> _redeemCards = const [];
  bool _dashboardBannersLoaded = false;
  String? _profileError;
  String? _completedTasksError;
  String? _offersError;
  String? _dashboardBannersError;
  String? _affiliatePostsError;
  String? _socialLinksError;
  String? _redeemCardsError;
  String? _walletHistoryError;
  Map<String, String> _appContent = const {};
  bool _appContentLoaded = false;
  bool _loadingAppContent = false;
  String? _appContentError;
  bool _walletHistoryRequested = false;
  String _offerCategory = 'All';
  late final PageController _bannerController;
  Timer? _bannerTimer;
  int _bannerIndex = 0;

  @override
  void initState() {
    super.initState();
    _bannerController = PageController();
    _initializeDashboard();
    _adService.loadAd();
    _bannerTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_bannerController.hasClients) return;
      final bannerCount = _dashboardBanners.length;
      if (bannerCount < 2) return;
      _bannerIndex = (_bannerIndex + 1) % bannerCount;
      _bannerController.animateToPage(_bannerIndex,
          duration: const Duration(milliseconds: 500), curve: Curves.easeOut);
    });
  }

  @override
  void dispose() {
    _offerSearchController.dispose();
    _upiIdController.dispose();
    _upiCoinsController.dispose();
    _offerSearch.dispose();
    _bannerTimer?.cancel();
    _bannerController.dispose();
    super.dispose();
  }

  Future<void> _initializeDashboard() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id') ?? '';
    if (!mounted) return;
    final cachedName = prefs.getString('profile_name');
    final hasCachedProfile = cachedName != null && cachedName.isNotEmpty;
    setState(() {
      _userId = userId;
      _hasCachedProfile = hasCachedProfile;
      if (hasCachedProfile) {
        _userName = cachedName;
        _balance = num.tryParse(prefs.getString('profile_balance') ?? '') ?? 0;
        _totalEarned =
            num.tryParse(prefs.getString('profile_total_earned') ?? '') ?? 0;
        _offersCompleted =
            num.tryParse(prefs.getString('profile_offers_completed') ?? '') ??
                0;
        _totalRedeemed =
            num.tryParse(prefs.getString('profile_total_redeemed') ?? '') ?? 0;
        _loadingProfile = false;
      }
    });
    if (userId.isEmpty) {
      setState(() {
        _loadingProfile = false;
        _loadingCompletedTasks = false;
        _loadingOffers = false;
      });
      return;
    }
    unawaited(NotificationService.registerAndRequestPermission(userId));
    await Future.wait([
      _loadProfile(userId),
      _loadCompletedTasks(userId),
      _loadOffers(userId),
      _loadDashboardBanners(),
      _loadSocialLinks(),
    ]);
  }

  Future<String> _resolveUserId([String? knownUserId]) async {
    if (knownUserId != null) return knownUserId;
    if (_userId.isNotEmpty) return _userId;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_id') ?? '';
  }

  Future<void> _loadProfile([String? knownUserId]) async {
    final userId = await _resolveUserId(knownUserId);
    if (userId.isEmpty) {
      if (mounted) setState(() => _loadingProfile = false);
      return;
    }
    try {
      final response = await _api.getUserProfile(userId);
      if (!mounted) return;
      final data = response?.data;
      final user = data is Map && data['user'] is Map
          ? Map<String, dynamic>.from(data['user'] as Map)
          : <String, dynamic>{};
      final stats = data is Map && data['stats'] is Map
          ? Map<String, dynamic>.from(data['stats'] as Map)
          : <String, dynamic>{};
      setState(() {
        _userName = (user['name'] ??
                user['full_name'] ??
                user['display_name'] ??
                'there')
            .toString();
        _userEmail = (user['email'] ?? '').toString();
        _balance = user['wallet_balance'] is num
            ? user['wallet_balance'] as num
            : num.tryParse('${user['wallet_balance'] ?? 0}') ?? 0;
        _totalEarned = _numberValue(user['total_earned'] ??
            user['coins_earned'] ??
            user['lifetime_earnings'] ??
            stats['total_earned'] ??
            stats['coins_earned']);
        _offersCompleted = _numberValue(user['offers_completed'] ??
            user['completed_offers'] ??
            user['offers_tried'] ??
            stats['offers_completed']);
        _totalRedeemed =
            _numberValue(user['coins_redeemed'] ?? stats['coins_redeemed']);
        _loadingProfile = false;
        _profileError = null;
        _hasCachedProfile = true;
      });
      try {
        final prefs = await SharedPreferences.getInstance();
        await Future.wait([
          prefs.setString('profile_name', _userName),
          prefs.setString('profile_balance', '$_balance'),
          prefs.setString('profile_total_earned', '$_totalEarned'),
          prefs.setString('profile_offers_completed', '$_offersCompleted'),
          prefs.setString('profile_total_redeemed', '$_totalRedeemed'),
        ]);
      } catch (error) {
        debugPrint('Profile details could not be cached: $error');
      }
    } on ApiRequestException catch (error) {
      if (!mounted) return;
      setState(() {
        _profileError = error.message;
        _loadingProfile = false;
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('Profile load failed: $error');
      setState(() {
        _profileError = 'Could not load your profile. Please try again.';
        _loadingProfile = false;
      });
    }
  }

  Future<void> _loadCompletedTasks([String? knownUserId]) async {
    final userId = await _resolveUserId(knownUserId);
    if (userId.isEmpty) {
      if (mounted) setState(() => _loadingCompletedTasks = false);
      return;
    }
    if (mounted) {
      setState(() {
        _loadingCompletedTasks = true;
        _completedTasksError = null;
      });
    }
    try {
      final tasks = await _api.getCompletedTasks(userId);
      if (!mounted) return;
      setState(() {
        _completedTasks = tasks;
        _loadingCompletedTasks = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _completedTasksError = error is ApiRequestException
            ? error.message
            : 'Could not load completed tasks.';
        _loadingCompletedTasks = false;
      });
    }
  }

  void _openCompletedTasks() {
    if (_loadingCompletedTasks) return;
    if (_completedTasksError != null) {
      unawaited(_loadCompletedTasks());
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CompletedTasksScreen(tasks: _completedTasks),
      ),
    );
  }

  num _numberValue(dynamic value) {
    if (value is num) return value;
    return num.tryParse('$value') ?? 0;
  }

  Future<void> _loadOffers([String? knownUserId]) async {
    if (mounted) {
      setState(() {
        _loadingOffers = true;
        _offersError = null;
      });
    }
    final userId = await _resolveUserId(knownUserId);
    if (userId.isEmpty) {
      if (mounted) setState(() => _loadingOffers = false);
      return;
    }
    try {
      final offers = await _api.getHomeContent(userId);
      if (!mounted) return;
      setState(() {
        _offers = offers;
        _loadingOffers = false;
        _offersError = null;
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('Affiliate posts could not be loaded: $error');
      setState(() {
        _offers = [];
        _loadingOffers = false;
        _offersError = error is ApiRequestException
            ? error.message
            : 'Could not load offers. Please try again.';
      });
    }
  }

  Future<void> _loadDashboardBanners({bool forceRefresh = false}) async {
    try {
      final banners =
          await _api.getDashboardBanners(forceRefresh: forceRefresh);
      if (!mounted) return;
      if (_bannerController.hasClients) _bannerController.jumpToPage(0);
      setState(() {
        _dashboardBanners = banners;
        _dashboardBannersLoaded = true;
        _dashboardBannersError = null;
        _bannerIndex = 0;
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('Dashboard posters could not be loaded: $error');
      setState(() {
        _dashboardBannersLoaded = true;
        _dashboardBannersError = _dashboardBanners.isEmpty
            ? 'Posters are taking longer to load.'
            : null;
      });
    }
  }

  Future<void> _loadAffiliatePosts() async {
    if (_loadingAffiliatePosts) return;
    setState(() {
      _loadingAffiliatePosts = true;
      _affiliatePostsError = null;
    });
    try {
      final posts = await _api.getAffiliatePosts();
      if (!mounted) return;
      setState(() {
        _affiliatePosts = posts;
        _loadingAffiliatePosts = false;
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('Redemption cards could not be loaded: $error');
      setState(() {
        _affiliatePosts = const [];
        _affiliatePostsError =
            'Affiliate posts could not be loaded. Try again.';
        _loadingAffiliatePosts = false;
      });
    }
  }

  Future<void> _loadSocialLinks() async {
    if (_loadingSocialLinks) return;
    setState(() {
      _loadingSocialLinks = true;
      _socialLinksError = null;
    });
    try {
      final links = await _api.getSocialLinks(forceRefresh: false);
      if (!mounted) return;
      setState(() {
        _socialLinks = links;
        _loadingSocialLinks = false;
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('Social links could not be loaded: $error');
      setState(() {
        _socialLinksError = error is ApiRequestException
            ? error.message
            : 'Could not load social links.';
        _loadingSocialLinks = false;
      });
    }
  }

  Future<void> _openSocialLink(SocialLink link) async {
    final uri = Uri.tryParse(link.linkUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      _showMessage('This social media link is invalid.');
      return;
    }
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      _showMessage('Unable to open ${link.title}.');
    }
  }

  Future<void> _loadRedeemCards() async {
    if (_loadingRedeemCards) return;
    setState(() {
      _loadingRedeemCards = true;
      _redeemCardsError = null;
    });
    try {
      final cards = await _api.getRedeemCards();
      if (!mounted) return;
      setState(() {
        _redeemCards = cards;
        _loadingRedeemCards = false;
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('App information could not be loaded: $error');
      setState(() {
        _redeemCards = const [];
        _redeemCardsError = 'Redemption cards could not be loaded. Try again.';
        _loadingRedeemCards = false;
      });
    }
  }

  Future<void> _loadAppContent() async {
    if (_loadingAppContent) return;
    setState(() {
      _loadingAppContent = true;
      _appContentError = null;
    });
    try {
      final content = await _api.getAppContent();
      if (!mounted) return;
      setState(() {
        _appContent = content;
        _appContentLoaded = true;
        _loadingAppContent = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _appContentError = 'App information could not be loaded.';
        _loadingAppContent = false;
      });
    }
  }

  Future<void> _openAppPage(String key, String title) async {
    if (!_appContentLoaded) await _loadAppContent();
    if (!mounted) return;
    final pageText = _appContent[key]?.trim() ?? '';
    if (_appContentError != null) {
      _showMessage(_appContentError!);
      return;
    }
    if (pageText.isEmpty) {
      _showMessage('$title has not been published yet.');
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: SelectableText(pageText)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _contactSupport({
    required String subject,
    required String body,
  }) async {
    if (!_appContentLoaded) await _loadAppContent();
    if (!mounted) return;
    final email = _appContent['support_email']?.trim() ?? '';
    if (_appContentError != null) {
      _showMessage(_appContentError!);
      return;
    }
    if (email.isEmpty) {
      _showMessage('Support contact has not been configured yet.');
      return;
    }
    final uri = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: {'subject': subject, 'body': body},
    );
    final opened = await launchUrl(uri);
    if (!opened && mounted) {
      _showMessage('Unable to open an email app on this device.');
    }
  }

  Future<void> _rateApp() async {
    if (!_appContentLoaded) await _loadAppContent();
    if (!mounted) return;
    final storeUrl = _appContent['store_url']?.trim() ?? '';
    final uri = Uri.tryParse(storeUrl);
    if (_appContentError != null) {
      _showMessage(_appContentError!);
      return;
    }
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      _showMessage('The app store link has not been configured yet.');
      return;
    }
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      _showMessage('Unable to open the app store link.');
    }
  }

  Future<void> _loadWalletHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id') ?? '';
    if (userId.isEmpty) return;
    if (mounted) setState(() => _loadingWalletHistory = true);
    try {
      final results = await Future.wait([
        _api.getWithdrawalHistory(userId),
        _api.getTransactionHistory(userId),
      ]);
      if (!mounted) return;
      setState(() {
        _withdrawalHistory = results[0];
        _transactionHistory = results[1];
        _loadingWalletHistory = false;
        _walletHistoryRequested = true;
        _walletHistoryError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingWalletHistory = false;
        _walletHistoryRequested = false;
        _walletHistoryError = 'Wallet history could not be loaded. Try again.';
      });
    }
  }

  Future<void> _logout() async {
    await NotificationService.logout();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (_) => false,
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: berryGradient,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: .35)),
            boxShadow: glowPurple(blur: 28, alpha: .24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .16),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: .3)),
                ),
                child: const Icon(Icons.logout_rounded, color: Colors.white),
              ),
              const SizedBox(height: 14),
              Text(
                'Log out?',
                style: heading3.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 8),
              Text(
                'Are you sure you want to log out?',
                textAlign: TextAlign.center,
                style: bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: .92),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                            color: Colors.white.withValues(alpha: .65)),
                      ),
                      child: const Text('No'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: .18),
                        foregroundColor: Colors.white,
                        side: BorderSide(
                            color: Colors.white.withValues(alpha: .45)),
                      ),
                      child: const Text('Yes'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true && mounted) await _logout();
  }

  Future<void> _openGatedContent(String title, String url,
      {bool external = false,
      LaunchMode externalLaunchMode = LaunchMode.externalApplication}) async {
    if (_userId.isEmpty) return;
    _adService.showAdGate(context, () {
      if (!mounted) return;
      if (external) {
        unawaited(_launchExternalOffer(url, mode: externalLaunchMode));
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ContentWebviewScreen(url: url, title: title),
        ),
      ).then((_) => _loadProfile());
    });
  }

  Future<void> _launchExternalOffer(
    String url, {
    LaunchMode mode = LaunchMode.externalApplication,
  }) async {
    final uri = _externalOfferUri(url);
    if (uri == null || !['https', 'market'].contains(uri.scheme)) {
      _showMessage('This offer link is invalid.');
      return;
    }
    final opened = await launchUrl(uri, mode: mode);
    if (!opened && mounted) {
      _showMessage('Unable to open this offer on your device.');
    }
  }

  Uri? _externalOfferUri(String url) {
    if (url.startsWith('intent://')) {
      final intentParts = url.split('#Intent;');
      if (intentParts.length == 2) {
        final schemeMatch = RegExp(r'(?:^|;)scheme=([^;]+)').firstMatch(
          intentParts[1],
        );
        final scheme = schemeMatch?.group(1);
        if (scheme != null && scheme.isNotEmpty) {
          return Uri.tryParse('$scheme://${intentParts[0].substring(9)}');
        }
      }
    }
    return Uri.tryParse(url);
  }

  Future<void> _startOfferTask(Map<dynamic, dynamic> data) async {
    var url =
        (data['offer_link'] ?? data['link_url'] ?? data['target_link'] ?? '')
            .toString()
            .trim();
    if (url.isEmpty) {
      _showMessage('This offer is temporarily unavailable.');
      return;
    }
    if (_userId.isNotEmpty) {
      final encodedId = Uri.encodeComponent(_userId);
      url = url
          .replaceAll(RegExp(r'\{userId\}', caseSensitive: false), encodedId)
          .replaceAll(RegExp(r'\{subid\}', caseSensitive: false), encodedId);
    }

    final uri = _externalOfferUri(url);
    final openIn = (data['open_in'] ?? 'auto').toString().toLowerCase();
    final isPlayStoreUrl = uri?.host == 'play.google.com' &&
        uri!.path.startsWith('/store/apps/details');
    final packageName =
        isPlayStoreUrl ? uri.queryParameters['id']?.trim() ?? '' : '';
    final shouldOpenPlayStore =
        isPlayStoreUrl && (openIn == 'play_store' || openIn == 'auto');

    if (shouldOpenPlayStore && packageName.isNotEmpty) {
      final marketUri = Uri(
        scheme: 'market',
        host: 'details',
        queryParameters: {'id': packageName},
      );
      final opened = await launchUrl(
        marketUri,
        mode: LaunchMode.externalApplication,
      );
      if (opened || !mounted) return;
      await _launchExternalOffer(
        'https://play.google.com/store/apps/details?id=${Uri.encodeQueryComponent(packageName)}',
      );
      return;
    }

    await _openGatedContent(
      (data['offer_title'] ?? data['title'] ?? 'Offer').toString(),
      url,
      external: true,
      externalLaunchMode: openIn == 'browser'
          ? LaunchMode.inAppBrowserView
          : LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: _tabHistory.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _tabHistory.isNotEmpty) {
          setState(() => _currentIndex = _tabHistory.removeLast());
        }
      },
      child: AuroraBackground(
        showFloatingCoins: _currentIndex == 0,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: IndexedStack(
            index: _currentIndex,
            children: [
              _buildHomeTab(),
              _buildOffersTab(),
              _buildAffiliateTab(),
              _buildWalletTab(),
              _buildProfileTab(),
            ],
          ),
          bottomNavigationBar: _buildBottomNavigationBar(),
        ),
      ),
    );
  }

  void _selectTab(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _tabHistory.add(_currentIndex);
      _currentIndex = index;
    });
    if (index == 2) {
      unawaited(_loadAffiliatePosts());
    } else if (index == 3) {
      unawaited(_loadRedeemCards());
      unawaited(_ensureWalletHistoryLoaded());
    } else if (index == 1) {
      unawaited(_loadOffers());
    } else if (index == 4) {
      unawaited(_loadCompletedTasks());
    }
  }

  Widget _buildHomeTab() {
    return SafeArea(
      child: RefreshIndicator(
        color: _blue,
        onRefresh: () async {
          await Future.wait([
            _loadProfile(),
            _loadOffers(),
            _loadDashboardBanners(forceRefresh: true),
            _loadSocialLinks(),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: _loadingProfile ? _skeletonText() : _greeting(),
                ),
                _balanceChip(),
              ],
            ),
            const SizedBox(height: 22),
            FadeInDown(child: _bannerCarousel()),
            const AdMobBannerSlot(),
            const SizedBox(height: 16),
            _leaderboardButton(),
            const SizedBox(height: 28),
            _sectionTitle('Earn diamonds every day', 'Daily rewards'),
            const SizedBox(height: 14),
            FadeInUp(child: _categoryGrid()),
            if (_loadingSocialLinks ||
                _socialLinksError != null ||
                _socialLinks.isNotEmpty) ...[
              const SizedBox(height: 30),
              _sectionTitle('Follow us', 'Stay connected'),
              const SizedBox(height: 14),
              _socialLinksSection(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _socialLinksSection() {
    if (_loadingSocialLinks) {
      return const Center(child: AppLottieLoader(size: 48));
    }
    if (_socialLinksError != null) {
      return Text(
        _socialLinksError!,
        style: GoogleFonts.outfit(color: textSecondary, fontSize: 12),
      );
    }
    return Column(
      children: _socialLinks.map((link) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => _openSocialLink(link),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0E5BF2), Color(0xFF06349E)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: const Color(0x8860A5FA),
                  width: 1.3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0E5BF2).withValues(alpha: .36),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: link.imageUrl.isEmpty
                        ? Container(
                            width: 52,
                            height: 52,
                            color: Colors.white.withValues(alpha: .16),
                            child: const Icon(Icons.public_rounded,
                                color: Colors.white, size: 30),
                          )
                        : Image.network(
                            link.imageUrl,
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 52,
                              height: 52,
                              color: Colors.white.withValues(alpha: .16),
                              child: const Icon(Icons.public_rounded,
                                  color: Colors.white, size: 30),
                            ),
                          ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          link.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Tap Follow to stay connected.',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: .86),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F6FFF),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: .28)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Follow',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(Icons.chevron_right_rounded,
                            size: 16, color: Colors.white),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(growable: false),
    );
  }

  Widget _balanceChip() => Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF5E34D6), Color(0xFF8B3FE6)],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: glowPurple(blur: 18, alpha: .28),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(
              'https://i.ibb.co/7dHt2VVr/Chat-GPT-Image-Aug-9-2026-11-24-40-AM.png',
              cacheWidth: 96,
              cacheHeight: 96,
              width: 30,
              height: 30,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(
                  Icons.monetization_on_rounded,
                  color: gold,
                  size: 28),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Brick Coin',
                  style: GoogleFonts.outfit(
                      fontSize: 10,
                      color: Colors.white.withValues(alpha: .88),
                      fontWeight: FontWeight.w500)),
              _loadingProfile
                  ? _loadingBlock(38, 17)
                  : Text('$_balance',
                      style: GoogleFonts.outfit(
                          height: 1.1,
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
            ],
          ),
        ]),
      );

  Widget _bannerCarousel() {
    if (!_dashboardBannersLoaded) {
      return Container(
        height: 148,
        padding: const EdgeInsets.all(22),
        decoration: _whiteDecoration(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _loadingBlock(132, 16),
            const SizedBox(height: 12),
            _loadingBlock(210, 12),
            const SizedBox(height: 16),
            _loadingBlock(72, 10),
          ],
        ),
      );
    }
    if (_dashboardBannersError != null) {
      return SizedBox(
        height: 148,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: _whiteDecoration(22),
          child: Row(
            children: [
              const Icon(Icons.image_search_rounded,
                  color: brandPurple, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _dashboardBannersError!,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: textSecondary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _loadDashboardBanners(forceRefresh: true),
                style: TextButton.styleFrom(foregroundColor: brandPurple),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (_dashboardBanners.isEmpty) return const SizedBox.shrink();
    final cards = _dashboardBanners
        .map((banner) => BannerCard(
              title: banner.title,
              subtitle: banner.subtitle,
              icon: _bannerIcon(banner.iconName),
              accent: Color(
                int.parse(banner.accentColor.substring(1), radix: 16) |
                    0xFF000000,
              ),
              imageUrl: banner.imageUrl,
              onTap: banner.targetUrl.isEmpty
                  ? null
                  : () => _launchExternalOffer(banner.targetUrl),
            ))
        .toList(growable: false);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 152,
          child: PageView(
            controller: _bannerController,
            onPageChanged: (index) => setState(() => _bannerIndex = index),
            children: cards,
          ),
        ),
        if (cards.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              cards.length,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _bannerIndex == i ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _bannerIndex == i
                      ? brandPurple
                      : brandPurple.withValues(alpha: .22),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  IconData _bannerIcon(String iconName) => switch (iconName) {
        'people' => Icons.people_alt_rounded,
        'trophy' => Icons.emoji_events_rounded,
        'share' => Icons.share_rounded,
        'wallet' => Icons.account_balance_wallet_rounded,
        'gift' => Icons.card_giftcard_rounded,
        'star' => Icons.star_rounded,
        _ => Icons.celebration_rounded,
      };

  Widget _leaderboardButton() => InkWell(
        onTap: _userId.isEmpty ? null : _openLeaderboard,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0E5BF2), Color(0xFF06349E)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: const Color(0x8860A5FA),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0E5BF2).withValues(alpha: .36),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Image.asset(
                'assets/illustrations/leaderboard_illustration.png',
                width: 56,
                height: 56,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Leaderboard',
                        style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                    Text('Tap View to see the current rankings.',
                        style: GoogleFonts.outfit(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: .86))),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F6FFF),
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: .28)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('View',
                        style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                    const SizedBox(width: 2),
                    const Icon(Icons.chevron_right_rounded,
                        size: 16, color: Colors.white),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Future<void> _openLeaderboard() async {
    if (_userId.isEmpty) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LeaderboardScreen(userId: _userId),
      ),
    );
  }

  Future<void> _openDailyTasks() async {
    if (_userId.isEmpty) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DailyTasksScreen(
          api: _api,
          userId: _userId,
          onWalletUpdated: _loadProfile,
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: Text(title, style: _headingStyle())),
          Text(subtitle,
              style: GoogleFonts.outfit(
                  fontSize: 11, color: _deepBlue.withOpacity(.58))),
        ],
      );

  Widget _categoryGrid() => InkWell(
        onTap: _openDailyTasks,
        borderRadius: BorderRadius.circular(26),
        child: Container(
          constraints: const BoxConstraints(minHeight: 192),
          padding: const EdgeInsets.fromLTRB(20, 22, 14, 22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xFFE91E8C),
                Color(0xFF7B2AE8),
                Color(0xFF42129B),
              ],
              stops: [0.0, 0.56, 1.0],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0x88F472B6),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF8B25D9).withValues(alpha: .32),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFE54C), Color(0xFFFFB300)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFFC107).withValues(alpha: .4),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Text(
                        'MONTHLY EARN ₹700',
                        style: GoogleFonts.outfit(
                          fontSize: 10.5,
                          letterSpacing: .8,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1E103C),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    RichText(
                      text: TextSpan(
                        style: GoogleFonts.outfit(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.15,
                        ),
                        children: const [
                          TextSpan(text: 'Monthly Earn '),
                          TextSpan(
                            text: '₹700',
                            style: TextStyle(color: Color(0xFFFFE047)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Complete daily tasks to earn 700rs every month.',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: .92),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFFE54C), Color(0xFFFFA800)],
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color:
                                const Color(0xFFFFC107).withValues(alpha: .48),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Earn diamonds',
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF1E103C),
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: Color(0xFF1E103C),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const _FloatingDiamond(),
            ],
          ),
        ),
      );

  Widget _offerSearchField() => TextField(
        controller: _offerSearchController,
        onChanged: (value) => _offerSearch.value = value.trim(),
        style: GoogleFonts.outfit(fontSize: 13, color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search for an offer',
          hintStyle: GoogleFonts.outfit(
              fontSize: 12, color: textTertiary),
          prefixIcon: const Icon(Icons.search_rounded, color: aqua),
          suffixIcon: ValueListenableBuilder<String>(
            valueListenable: _offerSearch,
            builder: (context, search, _) => search.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    onPressed: _offerSearchController.clear,
                    icon: const Icon(Icons.close_rounded, color: textSecondary),
                  ),
          ),
          filled: true,
          fillColor: const Color(0xFF1F225C),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Color(0x55A78BFA)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Color(0x55A78BFA)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: aqua, width: 1.4),
          ),
        ),
      );

  Widget _offerFeed() => ValueListenableBuilder<String>(
        valueListenable: _offerSearch,
        builder: (context, search, _) {
          if (_loadingOffers) {
            return Column(
              children: List.generate(2, _offerLoadingCard),
            );
          }
          if (_offersError != null) {
            return Center(
              child: Column(
                children: [
                  Text(_offersError!, textAlign: TextAlign.center),
                  TextButton.icon(
                    onPressed: _loadOffers,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Try again'),
                  ),
                ],
              ),
            );
          }
          final filteredOffers = _filteredOffers(search);
          if (filteredOffers.isEmpty) {
            return search.isEmpty ? _emptyOfferCard() : _emptySearchCard();
          }
          return Column(
              children: filteredOffers
                  .take(8)
                  .toList()
                  .asMap()
                  .entries
                  .map((entry) => _offerCard(entry.value, index: entry.key))
                  .toList());
        },
      );

  List<dynamic> _filteredOffers(String search) {
    return _offers.where((offer) {
      final data = offer is Map ? offer : <dynamic, dynamic>{};
      final title = (data['offer_title'] ?? data['title'] ?? data['name'] ?? '')
          .toString();
      final link =
          (data['offer_link'] ?? data['link_url'] ?? data['target_link'] ?? '')
              .toString();
      if (title.trim().isEmpty || link.trim().isEmpty) return false;
      final searchable = [
        title,
        data['offer_description'],
        data['offer_type'],
      ].join(' ').toLowerCase();
      final type = (data['offer_type'] ?? '').toString().toLowerCase();
      if (type.contains('survey')) return false;
      final matchesSearch = searchable.contains(search.toLowerCase());
      final matchesCategory = _offerCategory == 'All' ||
          (_offerCategory == 'Games' && type.contains('game')) ||
          (_offerCategory == 'Tasks' && !type.contains('game'));
      return matchesSearch && matchesCategory;
    }).toList();
  }

  Widget _offerCard(dynamic offer, {int index = 0}) {
    final data = offer is Map ? offer : <dynamic, dynamic>{};
    final title =
        (data['offer_title'] ?? data['title'] ?? data['name'] ?? '').toString();
    final description =
        (data['offer_description'] ?? data['description'] ?? '').toString();
    final coins = data['offer_virtual_currency'] ??
        data['coins'] ??
        data['reward'] ??
        data['payout'] ??
        '';
    final iconUrl = (data['offer_image'] ??
            data['icon'] ??
            data['icon_url'] ??
            data['image'] ??
            '')
        .toString();
    final cardGradientFill = rewardCardGradient(index);
    return InkWell(
      onTap: () => _openOfferDetails(data),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: cardGradientFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: .36),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: cardGradientFill.colors.first.withValues(alpha: .32),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: _offerIcon(iconUrl),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                Text(_offerType(data),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        color: Colors.white.withValues(alpha: .92),
                        fontWeight: FontWeight.w500)),
                if (description.isNotEmpty)
                  Text(description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: .82))),
              ])),
          const SizedBox(width: 8),
          if (coins.toString().isNotEmpty)
            Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFFE047), Color(0xFFFF9F1C)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFC107).withValues(alpha: .35),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Text('+$coins',
                    style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: const Color(0xFF1E103C),
                        fontWeight: FontWeight.w800))),
        ]),
      ),
    );
  }

  String _offerType(Map<dynamic, dynamic> data) {
    final type = (data['offer_type'] ?? 'Task').toString().toUpperCase();
    return '$type  •  Tap for details';
  }

  void _openOfferDetails(Map<dynamic, dynamic> data) {
    final url =
        (data['offer_link'] ?? data['link_url'] ?? data['target_link'] ?? '')
            .toString();
    if (url.isEmpty) {
      _showMessage('This offer is temporarily unavailable.');
      return;
    }
    unawaited(
      Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => OfferDetailScreen(
            offer: data,
            onStartTask: () => _startOfferTask(data),
            api: _api,
            userId: _userId,
          ),
        ),
      ).then((_) => _loadOffers()),
    );
  }

  Widget _offerIcon(String url) => ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: url.isEmpty
            ? Container(
                width: 56,
                height: 56,
                color: surfaceHigh,
                child: const Icon(Icons.download_rounded, color: brandPurple))
            : Image.network(url,
                width: 56,
                height: 56,
                cacheWidth: 168,
                cacheHeight: 168,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                    width: 56,
                    height: 56,
                    color: surfaceHigh,
                    child: const Icon(Icons.apps_rounded, color: brandPurple))),
      );

  Widget _emptyOfferCard() => Container(
        padding: const EdgeInsets.all(22),
        decoration: _whiteDecoration(18),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: surfaceHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.refresh_rounded, color: brandPurple),
          ),
          const SizedBox(width: 14),
          Expanded(
              child: Text('No offers are available right now.',
                  style: GoogleFonts.outfit(color: textPrimary))),
        ]),
      );

  Widget _emptySearchCard() => Container(
        padding: const EdgeInsets.all(22),
        decoration: _whiteDecoration(18),
        child: Text('No offers match your search.',
            style: GoogleFonts.outfit(color: textPrimary)),
      );

  Widget _greeting() => _profileError == null || _hasCachedProfile
      ? Row(
          children: [
            Image.asset(
              'assets/illustrations/rewardbrick_logo.png',
              width: 52,
              height: 46,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hello,',
                      style: GoogleFonts.outfit(
                          fontSize: 14, color: _deepBlue.withOpacity(.65))),
                  Text(_userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          color: _deepBlue)),
                ],
              ),
            ),
          ],
        )
      : InkWell(
          onTap: _loadProfile,
          child: Text(
            'Profile unavailable · tap to retry',
            style: GoogleFonts.outfit(fontSize: 12, color: accentCoral),
          ),
        );

  Widget _skeletonText() => Container(
        width: 170,
        height: 48,
        decoration: _whiteDecoration(14),
      );

  Widget _loadingBlock(double width, double height) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: primaryLightBlue.withOpacity(.48),
          borderRadius: BorderRadius.circular(height / 2),
        ),
      );

  Widget _offerLoadingCard(int index) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: _whiteDecoration(18),
        child: Row(
          children: [
            _loadingBlock(64, 64),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _loadingBlock(150, 14),
                  const SizedBox(height: 10),
                  _loadingBlock(170, 10),
                  const SizedBox(height: 12),
                  _loadingBlock(82, 11),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _balancePanel() => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0EA5E9),
              Color(0xFF2563EB),
              Color(0xFF7C3AED),
            ],
            stops: [0.0, 0.52, 1.0],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0x8838BDF8),
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2563EB).withValues(alpha: .28),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFFF099),
                    Color(0xFFFFC837),
                    Color(0xFFE08E0B),
                  ],
                ),
                border: Border.all(
                  color: const Color(0xFFFFF7CC).withValues(alpha: .85),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFC837).withValues(alpha: .52),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.star_rounded,
                color: Color(0xFF78350F),
                size: 32,
              ),
            ),
            const SizedBox(width: 18),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('RewardBrick Coins',
                    style: GoogleFonts.outfit(
                        fontSize: 13.5,
                        color: Colors.white.withValues(alpha: .92),
                        fontWeight: FontWeight.w600)),
                _loadingProfile
                    ? _loadingBlock(112, 28)
                    : Text('$_balance Brick Coins',
                        style: GoogleFonts.outfit(
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
              ],
            ),
          ],
        ),
      );

  Widget _buildOffersTab() => SafeArea(
        child: RefreshIndicator(
          color: _blue,
          onRefresh: _loadOffers,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Explore offers', style: _headingStyle()),
                        const SizedBox(height: 4),
                        Text('Choose a task that fits your time.',
                            style: GoogleFonts.outfit(
                                fontSize: 12,
                                color: _deepBlue.withOpacity(.62))),
                      ],
                    ),
                  ),
                  _neoIcon(Icons.bolt_rounded, _blue, size: 48),
                ],
              ),
              const SizedBox(height: 20),
              if (_dashboardBanners.isNotEmpty) ...[
                _bannerCarousel(),
                const SizedBox(height: 16),
              ],
              const AdMobBannerSlot(),
              InkWell(
                onTap: _openDailyTasks,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  margin: const EdgeInsets.only(top: 14),
                  padding: const EdgeInsets.all(16),
                  decoration:
                      _whiteDecoration(18, gradient: violetMagentaGradient),
                  child: Row(
                    children: [
                      _neoIcon(Icons.diamond_rounded, _blue, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('700 monthly Diamonds',
                                style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700)),
                            Text('Open daily tasks and About',
                                style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: .88),
                                    fontSize: 11)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: Colors.white),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _offerSearchField(),
              const SizedBox(height: 14),
              _offerCategoryFilters(),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                      '${_filteredOffers(_offerSearch.value).length} available',
                      style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _deepBlue)),
                  Text('Live partner feed',
                      style: GoogleFonts.outfit(
                          fontSize: 11, color: _deepBlue.withOpacity(.55))),
                ],
              ),
              const SizedBox(height: 12),
              _offerFeed(),
            ],
          ),
        ),
      );

  Widget _offerCategoryFilters() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: ['All', 'Games', 'Tasks'].map((category) {
            final selected = _offerCategory == category;
            return Padding(
              padding: const EdgeInsets.only(right: 9),
              child: ChoiceChip(
                label: Text(category),
                selected: selected,
                onSelected: (_) => setState(() => _offerCategory = category),
                selectedColor: brandViolet,
                backgroundColor: const Color(0xFF1F225C),
                checkmarkColor: Colors.white,
                labelStyle: GoogleFonts.outfit(
                    fontSize: 12.5,
                    color: Colors.white,
                    fontWeight: FontWeight.w700),
                side: BorderSide(
                  color: selected ? aqua : const Color(0x66A78BFA),
                  width: selected ? 1.4 : 1,
                ),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
              ),
            );
          }).toList(),
        ),
      );

  Widget _buildAffiliateTab() => SafeArea(
        child: RefreshIndicator(
          color: _blue,
          onRefresh: _loadAffiliatePosts,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
            children: [
              Text('Affiliate offers', style: _headingStyle()),
              const SizedBox(height: 5),
              Text(
                'Products and links published by RewardBrick.',
                style: GoogleFonts.outfit(
                    fontSize: 12, color: _deepBlue.withOpacity(.62)),
              ),
              const SizedBox(height: 18),
              if (_loadingAffiliatePosts)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: AppLottieLoader(size: 72),
                  ),
                )
              else if (_affiliatePostsError != null)
                Center(
                  child: Column(
                    children: [
                      Text(_affiliatePostsError!, textAlign: TextAlign.center),
                      TextButton.icon(
                        onPressed: _loadAffiliatePosts,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Try again'),
                      ),
                    ],
                  ),
                )
              else if (_affiliatePosts.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration:
                      _whiteDecoration(18, gradient: indigoBlueGradient),
                  child: Text(
                    'No affiliate posts are available right now.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(color: Colors.white),
                  ),
                )
              else
                ..._affiliatePosts.asMap().entries.map(
                      (entry) => _affiliatePostCard(entry.value, entry.key),
                    ),
            ],
          ),
        ),
      );

  Widget _affiliatePostCard(AffiliatePost post, int index) => InkWell(
        onTap: post.destinationUrl.isEmpty
            ? null
            : () => _launchExternalOffer(post.destinationUrl),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: _whiteDecoration(
            18,
            gradient: rewardCardGradient(index + 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (post.imageUrl.isNotEmpty)
                Image.network(
                  post.imageUrl,
                  width: double.infinity,
                  height: 190,
                  cacheWidth: 960,
                  cacheHeight: 570,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    debugPrint(
                        'Affiliate post image could not be loaded: $error');
                    return Container(
                      height: 96,
                      alignment: Alignment.center,
                      color: Colors.white.withValues(alpha: .14),
                      child: const Icon(
                        Icons.image_not_supported_outlined,
                        color: Colors.white,
                      ),
                    );
                  },
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.title,
                        style: GoogleFonts.outfit(
                            fontWeight: FontWeight.w700, color: Colors.white)),
                    if (post.message.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(post.message,
                          style: GoogleFonts.outfit(
                              fontSize: 12,
                              height: 1.45,
                              color: Colors.white.withValues(alpha: .9))),
                    ],
                    if (post.promoCode.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: .3)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Code: ${post.promoCode}',
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () async {
                                await Clipboard.setData(
                                    ClipboardData(text: post.promoCode));
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Code copied')),
                                  );
                                }
                              },
                              style: TextButton.styleFrom(
                                  foregroundColor: Colors.white),
                              icon: const Icon(Icons.copy_rounded, size: 16),
                              label: const Text('Copy'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text('View offer',
                        style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: Colors.white,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _buildWalletTab() => SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Text('Your wallet', style: _headingStyle()),
            const SizedBox(height: 16),
            _balancePanel(),
            const SizedBox(height: 24),
            Text('Redeem gift cards', style: _headingStyle()),
            const SizedBox(height: 10),
            _redeemCardSection(),
            if (_withdrawalLoading) ...[
              const SizedBox(height: 12),
              const Center(child: AppLottieLoader(size: 64)),
            ],
            const SizedBox(height: 24),
            _upiWithdrawalSection(),
            const SizedBox(height: 28),
            _walletHistorySection(),
          ],
        ),
      );

  Future<void> _ensureWalletHistoryLoaded() async {
    if (_walletHistoryRequested) return;
    await _loadWalletHistory();
  }

  Future<void> _openAllWalletActivity() async {
    if (_userId.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WalletActivityScreen(api: _api, userId: _userId),
      ),
    );
    if (mounted && _walletHistoryRequested) {
      await _loadWalletHistory();
    }
  }

  Widget _walletHistorySection() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Recent activity', style: _headingStyle()),
              Row(
                children: [
                  TextButton(
                    onPressed: _openAllWalletActivity,
                    child: const Text('View all'),
                  ),
                  IconButton(
                    onPressed:
                        _loadingWalletHistory ? null : _loadWalletHistory,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
            ],
          ),
          if (_loadingWalletHistory)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(20),
                    child: AppLottieLoader(size: 64)))
          else if (_walletHistoryError != null)
            Column(
              children: [
                Text(_walletHistoryError!, textAlign: TextAlign.center),
                TextButton.icon(
                  onPressed: _loadWalletHistory,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Try again'),
                ),
              ],
            )
          else if (_withdrawalHistory.isEmpty && _transactionHistory.isEmpty)
            _walletEmptyState()
          else
            _recentActivityShowcase(),
        ],
      );

  Widget _recentActivityShowcase() {
    final previewItems = <Map<String, dynamic>>[
      ..._withdrawalHistory.take(2).map((item) {
        final data = item is Map ? item : <dynamic, dynamic>{};
        final amount = data['amount_coins'] ?? data['amount'] ?? 0;
        final cardTitle =
            (data['card_title'] ?? data['method'] ?? 'Withdrawal').toString();
        final status = (data['status'] ?? 'pending').toString();
        final createdAt = (data['created_at'] ?? '').toString();
        return {
          'title': cardTitle == 'upi' ? 'UPI Withdrawal' : '$cardTitle redemption',
          'amount': '-$amount',
          'positive': false,
          'status': status,
          'created_at': createdAt,
          'icon': cardTitle == 'upi'
              ? Icons.account_balance_rounded
              : Icons.card_giftcard_rounded,
        };
      }),
      ..._transactionHistory.take(3).map((item) {
        final data = item is Map ? item : <dynamic, dynamic>{};
        final amount = data['amount'] ?? data['coins'] ?? 0;
        final reason =
            (data['reason'] ?? data['type'] ?? 'Wallet transaction').toString();
        final type = (data['type'] ?? 'credit').toString().toLowerCase();
        final positive = type == 'credit';
        final createdAt = (data['created_at'] ?? '').toString();
        return {
          'title': reason,
          'amount': '${positive ? '+' : '-'}$amount',
          'positive': positive,
          'status': positive ? 'Completed' : 'Debit',
          'created_at': createdAt,
          'icon': Icons.swap_vert_rounded,
        };
      }),
    ].take(4).toList(growable: false);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _whiteDecoration(22, gradient: glassGradient),
      child: Column(
        children: [
          for (var i = 0; i < previewItems.length; i++) ...[
            if (i > 0)
              Divider(
                height: 18,
                color: Colors.white.withValues(alpha: .12),
              ),
            _showcaseRow(previewItems[i]),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openAllWalletActivity,
              icon: const Icon(Icons.receipt_long_rounded, size: 18),
              label: const Text('View all'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: .35)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: GoogleFonts.outfit(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _showcaseRow(Map<String, dynamic> item) {
    final positive = item['positive'] == true;
    final rawStatus = (item['status'] ?? '').toString();
    final statusLower = rawStatus.toLowerCase();
    final Color statusColor = switch (statusLower) {
      'completed' || 'approved' || 'credit' => mint,
      'pending' => gold,
      'failed' || 'rejected' => coral,
      _ => aqua,
    };
    final dateValue = DateTime.tryParse('${item['created_at'] ?? ''}');
    final dateLabel = dateValue == null
        ? ''
        : '${dateValue.toLocal().day.toString().padLeft(2, '0')}/'
            '${dateValue.toLocal().month.toString().padLeft(2, '0')}/'
            '${dateValue.toLocal().year}';
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: .18),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: statusColor.withValues(alpha: .45)),
          ),
          child: Icon(
            item['icon'] as IconData,
            color: statusColor,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (item['title'] ?? 'Activity').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      rawStatus.toUpperCase(),
                      style: GoogleFonts.outfit(
                        color: statusColor,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (dateLabel.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text(
                      dateLabel,
                      style: GoogleFonts.outfit(
                        color: textTertiary,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${item['amount']} coins',
          style: GoogleFonts.outfit(
            color: positive ? mint : Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _redeemCardSection() {
    if (_loadingRedeemCards) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: AppLottieLoader(size: 64),
        ),
      );
    }
    if (_redeemCardsError != null) {
      return Column(
        children: [
          Text(_redeemCardsError!, textAlign: TextAlign.center),
          TextButton.icon(
            onPressed: _loadRedeemCards,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      );
    }
    if (_redeemCards.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: _whiteDecoration(18, gradient: berryGradient),
        child: Text(
          'No gift cards are available right now.',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: .9)),
        ),
      );
    }
    return Column(
      children: _redeemCards
          .asMap()
          .entries
          .map((entry) => _redeemCardTile(entry.value, entry.key))
          .toList(growable: false),
    );
  }

  Widget _redeemCardTile(RedeemCard card, int index) {
    final canRedeem =
        _balance >= card.minimumCoins && _balance >= card.coinsRequired;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: _whiteDecoration(16, gradient: rewardCardGradient(index)),
      child: Row(
        children: [
          if (card.imageUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                card.imageUrl,
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    _neoIcon(Icons.card_giftcard_rounded, _blue, size: 48),
              ),
            )
          else
            _neoIcon(Icons.card_giftcard_rounded, _blue, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(card.title,
                    style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w700, color: Colors.white)),
                Text('₹${card.denominationInr} · ${card.coinsRequired} coins',
                    style: GoogleFonts.outfit(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: .9))),
                Text('Minimum balance: ${card.minimumCoins} coins',
                    style: GoogleFonts.outfit(
                        fontSize: 10,
                        color: Colors.white.withValues(alpha: .82))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: (!canRedeem || _withdrawalLoading)
                  ? LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: .22),
                        Colors.white.withValues(alpha: .16),
                      ],
                    )
                  : const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF00E676), Color(0xFF00B0FF)],
                    ),
              borderRadius: BorderRadius.circular(14),
              border: (!canRedeem || _withdrawalLoading)
                  ? null
                  : Border.all(
                      color: Colors.white.withValues(alpha: .55),
                      width: 1,
                    ),
              boxShadow: (!canRedeem || _withdrawalLoading)
                  ? null
                  : [
                      BoxShadow(
                        color: const Color(0xFF00E676).withValues(alpha: .42),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
            ),
            child: ElevatedButton(
              onPressed: !canRedeem || _withdrawalLoading
                  ? null
                  : () => _requestRedemption(card),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                disabledBackgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: const Color(0xFF062038),
                disabledForegroundColor: Colors.white.withValues(alpha: .6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: const Text('Redeem'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _upiWithdrawalSection() {
    final coins = int.tryParse(_upiCoinsController.text.trim()) ?? 0;
    final rupees = (coins / 100).toStringAsFixed(2);
    final canWithdraw = _balance >= 2500 && !_withdrawalLoading;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _whiteDecoration(22, gradient: indigoBlueGradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: goldGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: Color(0xFF1E103C),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Withdraw via UPI',
                      style: GoogleFonts.outfit(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Minimum 2,500 Brick Coins = ₹25',
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        color: const Color(0xFFFFE047),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _upiCoinsController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            style: GoogleFonts.outfit(
                color: Colors.white, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              labelText: 'Coins to withdraw (min 2500)',
              helperText: coins >= 2500 ? 'You receive ₹$rupees' : '100 Brick Coins = ₹1',
              helperStyle: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: .82),
                fontSize: 11.5,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _upiIdController,
            keyboardType: TextInputType.emailAddress,
            style: GoogleFonts.outfit(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'UPI ID',
              hintText: 'example@upi',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _withdrawalLoading
                      ? null
                      : () async {
                          final picked = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 85,
                          );
                          if (picked != null && mounted) {
                            setState(() => _upiQrImage = picked);
                          }
                        },
                  icon: const Icon(Icons.qr_code_2_rounded),
                  label: Text(
                    _upiQrImage == null
                        ? 'Upload QR (optional)'
                        : _upiQrImage!.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                        color: Colors.white.withValues(alpha: .55)),
                  ),
                ),
              ),
              if (_upiQrImage != null) ...[
                const SizedBox(width: 6),
                IconButton(
                  onPressed: () => setState(() => _upiQrImage = null),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ],
            ],
          ),
          if (_upiError != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: danger.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: danger.withValues(alpha: .5)),
              ),
              child: Text(
                _upiError!,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: canWithdraw
                    ? const LinearGradient(
                        colors: [Color(0xFFFFE54C), Color(0xFFFFA800)],
                      )
                    : LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: .20),
                          Colors.white.withValues(alpha: .15),
                        ],
                      ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: ElevatedButton.icon(
                onPressed: canWithdraw ? _submitUpiWithdrawal : null,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(
                  _balance < 2500
                      ? 'Need 2,500 coins to withdraw'
                      : 'Request UPI Withdrawal',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  disabledBackgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: const Color(0xFF1E103C),
                  disabledForegroundColor: Colors.white.withValues(alpha: .7),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitUpiWithdrawal() async {
    if (_userId.isEmpty || _withdrawalLoading) return;
    final amountCoins = int.tryParse(_upiCoinsController.text.trim()) ?? 0;
    final upiId = _upiIdController.text.trim();
    if (amountCoins < 2500) {
      setState(() => _upiError = 'Minimum withdrawal is 2,500 Brick Coins (₹25).');
      _showMessage(_upiError!);
      return;
    }
    if (amountCoins > _balance) {
      setState(() => _upiError = 'Insufficient Brick Coins in your wallet.');
      _showMessage(_upiError!);
      return;
    }
    if (upiId.isEmpty && _upiQrImage == null) {
      setState(() => _upiError = 'Enter your UPI ID or upload a QR code.');
      _showMessage(_upiError!);
      return;
    }
    setState(() {
      _withdrawalLoading = true;
      _upiError = null;
    });
    try {
      var qrCodeUrl = '';
      if (_upiQrImage != null) {
        final bytes = await _upiQrImage!.readAsBytes();
        final name = _upiQrImage!.name.toLowerCase();
        final contentType = name.endsWith('.png')
            ? 'image/png'
            : name.endsWith('.webp')
                ? 'image/webp'
                : 'image/jpeg';
        qrCodeUrl = await _api.uploadTaskProof(_userId, bytes, contentType);
      }
      final response = await _api.requestUpiWithdrawal(
        _userId,
        amountCoins: amountCoins,
        upiId: upiId,
        qrCodeUrl: qrCodeUrl,
      );
      if (!mounted) return;
      setState(() {
        _withdrawalLoading = false;
        _upiError = null;
        _upiIdController.clear();
        _upiQrImage = null;
      });
      final message = response.data is Map && response.data['message'] is String
          ? response.data['message'] as String
          : 'UPI withdrawal request submitted.';
      _showMessage(message);
      await Future.wait([_loadProfile(), _loadWalletHistory()]);
    } catch (error) {
      if (!mounted) return;
      final errMsg = error is ApiRequestException
          ? error.message
          : 'UPI withdrawal request could not be submitted.';
      setState(() {
        _withdrawalLoading = false;
        _upiError = errMsg;
      });
      _showMessage(errMsg);
    }
  }

  Future<void> _requestRedemption(RedeemCard card) async {
    if (_userId.isEmpty || _withdrawalLoading) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm gift-card request'),
        content: Text(
          'Request a ₹${card.denominationInr} ${card.title} card for ${card.coinsRequired} coins? The amount will be reserved from your balance while the admin processes it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Submit request'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _withdrawalLoading = true);
    try {
      final response = await _api.redeemCard(_userId, card.id);
      if (!mounted) return;
      setState(() => _withdrawalLoading = false);
      final message = response.data is Map && response.data['message'] is String
          ? response.data['message'] as String
          : 'Redemption request submitted.';
      _showMessage(message);
      await Future.wait([_loadProfile(), _loadWalletHistory()]);
    } catch (error) {
      if (!mounted) return;
      setState(() => _withdrawalLoading = false);
      _showMessage(error is ApiRequestException
          ? error.message
          : 'Redemption request could not be submitted.');
    }
  }

  Widget _walletEmptyState() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: _whiteDecoration(18, gradient: cyanBlueGradient),
        child: Column(
          children: [
            Icon(Icons.receipt_long_outlined, size: 38, color: Colors.white),
            const SizedBox(height: 8),
            Text('No wallet activity yet',
                style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 3),
            Text('Your transactions and withdrawals will appear here.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                    fontSize: 11, color: Colors.white.withValues(alpha: .88))),
          ],
        ),
      );

  Widget _withdrawalHistoryTile(dynamic item) {
    final data = item is Map ? item : <dynamic, dynamic>{};
    final amount = data['amount_coins'] ?? data['amount'] ?? 0;
    final cardTitle =
        (data['card_title'] ?? data['method'] ?? 'Gift card').toString();
    final status = (data['status'] ?? 'pending').toString();
    final voucherReference = data['voucher_reference'];
    final upiId = data['upi_id']?.toString().trim() ?? '';
    final qrCodeUrl = data['qr_code_url']?.toString().trim() ?? '';
    final activityStatus =
        voucherReference is String && voucherReference.isNotEmpty
            ? '$status · Voucher: $voucherReference'
            : [
                status,
                if (upiId.isNotEmpty) 'UPI: $upiId',
                if (qrCodeUrl.isNotEmpty) 'QR submitted',
              ].join(' · ');
    return _historyTile(
      Icons.card_giftcard_rounded,
      '$cardTitle redemption',
      '$amount coins',
      activityStatus,
      false,
      gradient: berryGradient,
    );
  }

  Widget _transactionHistoryTile(dynamic item) {
    final data = item is Map ? item : <dynamic, dynamic>{};
    final amount = data['amount'] ?? data['coins'] ?? 0;
    final reason =
        (data['reason'] ?? data['type'] ?? 'Wallet transaction').toString();
    final type = (data['type'] ?? 'credit').toString().toLowerCase();
    return _historyTile(
      Icons.swap_vert_rounded,
      reason,
      '$amount coins',
      type,
      type == 'credit',
      gradient: type == 'credit' ? emeraldTealGradient : amberOrangeGradient,
    );
  }

  Widget _historyTile(IconData icon, String title, String amount, String status,
          bool positive,
          {required Gradient gradient}) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: _whiteDecoration(16, gradient: gradient),
        child: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600, color: Colors.white)),
                  Text(status,
                      style: GoogleFonts.outfit(
                          fontSize: 10,
                          color: Colors.white.withValues(alpha: .88))),
                ],
              ),
            ),
            Text('${positive ? '+' : '-'}$amount',
                style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w700, color: Colors.white)),
          ],
        ),
      );

  Widget _buildProfileTab() => SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
          children: [
            Text('Your profile', style: _headingStyle()),
            const SizedBox(height: 6),
            Text('Keep track of your RewardBrick journey.',
                style: GoogleFonts.outfit(
                    fontSize: 12, color: _deepBlue.withOpacity(.62))),
            const SizedBox(height: 20),
            _profileIdentityCard(),
            const SizedBox(height: 22),
            Text('Your progress', style: _headingStyle()),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: _profileStat('Balance', '$_balance',
                        Icons.account_balance_wallet_rounded)),
                const SizedBox(width: 12),
                Expanded(
                    child: _profileStat(
                        'Earned', '$_totalEarned', Icons.trending_up_rounded)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: _profileStat(
                        'Offers', '$_offersCompleted', Icons.task_alt_rounded)),
                const SizedBox(width: 12),
                Expanded(
                    child: _profileStat('Redeemed', '$_totalRedeemed',
                        Icons.card_giftcard_rounded)),
              ],
            ),
            const SizedBox(height: 22),
            _profileAction(
              Icons.task_alt_rounded,
              'Completed tasks',
              _loadingCompletedTasks
                  ? 'Loading your completed tasks...'
                  : _completedTasksError != null
                      ? 'Tap to retry loading your tasks.'
                      : '${_completedTasks.length} completed · Tap to view all',
              _openCompletedTasks,
            ),
            const SizedBox(height: 22),
            _profileAction(
                Icons.bug_report_outlined,
                'Bug report',
                'Send a problem report to support.',
                () => _contactSupport(
                      subject: 'RewardBrick bug report',
                      body:
                          'Describe what happened, the screen you were using, and steps to reproduce it.',
                    )),
            const SizedBox(height: 12),
            _profileAction(Icons.history_rounded, 'Reward history',
                'View redemptions and wallet transactions.', () {
              _selectTab(3);
            }),
            const SizedBox(height: 12),
            _profileAction(
                Icons.policy_outlined,
                'Terms & conditions',
                'Read the currently published terms.',
                () => _openAppPage('terms', 'Terms & conditions')),
            const SizedBox(height: 12),
            _profileAction(
                Icons.info_outline_rounded,
                'About us',
                'Learn about RewardBrick.',
                () => _openAppPage('about', 'About us')),
            const SizedBox(height: 12),
            _profileAction(Icons.star_outline_rounded, 'Rate us',
                'Open RewardBrick in your app store.', _rateApp),
            const SizedBox(height: 12),
            _profileAction(
                Icons.notifications_active_outlined,
                'Enable notifications',
                'Choose whether RewardBrick can send you updates.', () async {
              final enabled = await NotificationService.requestPermission();
              if (mounted) {
                _showMessage(enabled
                    ? 'Notifications enabled.'
                    : 'Notifications are unavailable or permission was not granted.');
              }
            }),
            const SizedBox(height: 12),
            _profileAction(
                Icons.delete_outline_rounded,
                'Delete account',
                'Email support to request account deletion.',
                () => _contactSupport(
                      subject: 'RewardBrick account deletion request',
                      body:
                          'I request deletion of my RewardBrick account.\n\nAccount email: $_userEmail\nUser ID: $_userId\n\nPlease confirm the required identity verification and next steps.',
                    )),
            const SizedBox(height: 24),
            _primaryButton('Log out', Icons.logout_rounded, _confirmLogout),
          ],
        ),
      );

  Widget _profileIdentityCard() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF2B2E7A),
              Color(0xFF432382),
              Color(0xFF5B1F8C),
            ],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: const Color(0x88A78BFA),
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7C3AED).withValues(alpha: .30),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                gradient: cyanBlueGradient,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: .35)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF38BDF8).withValues(alpha: .35),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.person_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(_userEmail.isEmpty ? 'Email unavailable' : _userEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                          fontSize: 11, color: textSecondary)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _profileStat(String label, String value, IconData icon) {
    final (List<Color> bgColors, LinearGradient iconGradient, Color border) =
        switch (label) {
      'Balance' => (
          const [Color(0xFF1B3A7A), Color(0xFF1D4ED8)],
          cyanBlueGradient,
          const Color(0xFF38BDF8),
        ),
      'Earned' => (
          const [Color(0xFF114B5F), Color(0xFF0F766E)],
          emeraldTealGradient,
          const Color(0xFF34D399),
        ),
      'Offers' => (
          const [Color(0xFF312E81), Color(0xFF6D28D9)],
          indigoBlueGradient,
          const Color(0xFFA78BFA),
        ),
      _ => (
          const [Color(0xFF701A75), Color(0xFFBE185D)],
          amberOrangeGradient,
          const Color(0xFFF472B6),
        ),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: bgColors,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border.withValues(alpha: .7), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: border.withValues(alpha: .28),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: iconGradient,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: .3)),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(height: 10),
          Text(value,
              style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          Text(label,
              style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: textSecondary)),
        ],
      ),
    );
  }

  Widget _profileAction(
      IconData icon, String title, String subtitle, VoidCallback onTap) {
    final (LinearGradient badgeGradient, List<Color> cardColors, Color glowBorder) =
        switch (title) {
      'Bug report' => (
          amberOrangeGradient,
          const [Color(0xFF3B1E54), Color(0xFF582259)],
          const Color(0xFFFBBF24),
        ),
      'Reward history' => (
          emeraldTealGradient,
          const [Color(0xFF173B61), Color(0xFF165B6E)],
          const Color(0xFF34D399),
        ),
      'Completed tasks' => (
          emeraldTealGradient,
          const [Color(0xFF173B61), Color(0xFF165B6E)],
          const Color(0xFF34D399),
        ),
      'Terms & conditions' => (
          royalGradient,
          const [Color(0xFF1E2B6B), Color(0xFF283C86)],
          const Color(0xFF60A5FA),
        ),
      'About us' => (
          indigoBlueGradient,
          const [Color(0xFF2A246A), Color(0xFF452782)],
          const Color(0xFFA78BFA),
        ),
      'Rate us' => (
          goldGradient,
          const [Color(0xFF362268), Color(0xFF562375)],
          const Color(0xFFFDE047),
        ),
      'Enable notifications' => (
          cyanBlueGradient,
          const [Color(0xFF1B366B), Color(0xFF1D4E89)],
          const Color(0xFF22D3EE),
        ),
      _ => (
          dangerGradient,
          const [Color(0xFF4A1942), Color(0xFF6B1D45)],
          const Color(0xFFFB7185),
        ),
    };
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: cardColors,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: glowBorder.withValues(alpha: .55),
            width: 1.15,
          ),
          boxShadow: [
            BoxShadow(
              color: glowBorder.withValues(alpha: .16),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: badgeGradient,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: Colors.white.withValues(alpha: .28)),
              ),
              child: Icon(icon, color: Colors.white, size: 21),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600, color: Colors.white)),
                  Text(subtitle,
                      style: GoogleFonts.outfit(
                          fontSize: 10.5, color: textSecondary)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: glowBorder.withValues(alpha: .85)),
          ],
        ),
      ),
    );
  }

  BoxDecoration _decoration(
    double radius, {
    Gradient gradient = cardGradient,
  }) =>
      BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: Colors.white.withValues(alpha: .38),
          width: 1.2,
        ),
        boxShadow: cardShadow,
      );

  BoxDecoration _whiteDecoration(
    double radius, {
    Gradient? gradient,
  }) {
    if (gradient != null) return _decoration(radius, gradient: gradient);
    return BoxDecoration(
      gradient: glassGradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0x66A78BFA), width: 1.2),
      boxShadow: cardShadow,
    );
  }

  Widget _neoIcon(IconData icon, Color color, {double size = 48}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: cardGradient,
          borderRadius: BorderRadius.circular(size / 3),
          border: Border.all(color: Colors.white.withValues(alpha: .3)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: .2),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: size * .48),
      );

  TextStyle _headingStyle() => GoogleFonts.outfit(
      fontSize: 22, fontWeight: FontWeight.w700, color: _deepBlue);

  Widget _primaryButton(String label, IconData icon, VoidCallback onTap) =>
      SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: onTap,
          icon: Icon(icon),
          label: Text(label),
          style: ElevatedButton.styleFrom(
            backgroundColor: _blue,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      );

  Widget _buildBottomNavigationBar() => NavigationBar(
        backgroundColor: const Color(0xFF151648),
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0x448B5CF6),
        selectedIndex: _currentIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.bolt_rounded), label: 'Offers'),
          NavigationDestination(
              icon: Icon(Icons.shopping_bag_outlined), label: 'Affiliate'),
          NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_rounded),
              label: 'Wallet'),
          NavigationDestination(
              icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      );

  void _showMessage(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
}

class BannerCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final String imageUrl;
  final VoidCallback? onTap;

  const BannerCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    this.imageUrl = '',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: .94),
              Color.lerp(accent, const Color(0xFF33205F), .48)!,
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
                color: textDark.withValues(alpha: .12),
                offset: const Offset(0, 4),
                blurRadius: 12),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (imageUrl.isNotEmpty)
              Image.network(
                imageUrl,
                fit: BoxFit.cover,
                cacheWidth: 720,
                cacheHeight: 336,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          accent.withValues(alpha: .8),
                          Color.lerp(accent, const Color(0xFF33205F), .55)!,
                        ],
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  debugPrint(
                      'Dashboard poster image could not be loaded: $error');
                  return const SizedBox.expand();
                },
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .2),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: .35)),
                            ),
                            child: Text(
                              'FEATURED REWARD',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 8.5,
                                letterSpacing: .8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(title.isEmpty ? 'Reward Brick' : title,
                              style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800)),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                    color: Colors.white.withValues(alpha: .92),
                                    fontSize: 11.5)),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .2),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withValues(alpha: .35)),
                      ),
                      child: Icon(
                        icon,
                        color: Colors.white.withValues(alpha: .95),
                        size: 26,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FloatingDiamond extends StatefulWidget {
  const _FloatingDiamond();

  @override
  State<_FloatingDiamond> createState() => _FloatingDiamondState();
}

class _FloatingDiamondState extends State<_FloatingDiamond>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final angle = _controller.value * 2 * math.pi;
        final dx = math.sin(angle) * 7.0;
        final dy = math.cos(angle) * 5.0;
        final tilt = math.sin(angle) * 0.05;
        return Transform.translate(
          offset: Offset(dx, dy),
          child: Transform.rotate(
            angle: tilt,
            child: child,
          ),
        );
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 158,
            height: 158,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Colors.white.withValues(alpha: .30),
                  const Color(0xFFFF6B6B).withValues(alpha: .18),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Transform.scale(
            scale: 1.18,
            child: Lottie.network(
              'https://lottie.host/c694b5d6-07a4-4f73-9c38-ac6a6160b995/u8IIs9WsQr.lottie',
              width: 162,
              height: 162,
              fit: BoxFit.contain,
              repeat: true,
              errorBuilder: (_, __, ___) => Image.asset(
                'assets/illustrations/diamond_illustration.png',
                width: 145,
                height: 145,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
