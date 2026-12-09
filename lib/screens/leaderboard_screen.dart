import 'package:flutter/material.dart';

import '../models/leaderboard_entry.dart';
import '../services/api_service.dart';
import '../theme_design_system.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glow_card.dart';
import '../widgets/loading_states.dart';

class LeaderboardScreen extends StatefulWidget {
  final String userId;

  const LeaderboardScreen({super.key, required this.userId});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  static const _pageSize = 50;

  static const LinearGradient _silverGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEDE7FB), Color(0xFFAFA2CC)],
  );

  static const LinearGradient _bronzeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF0B183), Color(0xFFB96B3D)],
  );

  final ApiService _api = ApiService();
  List<LeaderboardEntry> _entries = const [];
  int? _currentUserRank;
  int? _currentUserCoins;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadFirstPage();
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await _api.getLeaderboard(
        widget.userId,
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _entries = page.entries;
        _currentUserRank = page.currentUserRank;
        _currentUserCoins = page.currentUserCoins;
        _hasMore = page.hasMore;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiRequestException
            ? error.message
            : 'Could not load the leaderboard. Please try again.';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() {
      _loadingMore = true;
      _error = null;
    });
    try {
      final page = await _api.getLeaderboard(
        widget.userId,
        limit: _pageSize,
        offset: _entries.length,
      );
      if (!mounted) return;
      setState(() {
        _entries = [..._entries, ...page.entries];
        _currentUserRank = page.currentUserRank;
        _currentUserCoins = page.currentUserCoins;
        _hasMore = page.hasMore;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiRequestException
            ? error.message
            : 'Could not load more leaderboard entries.';
        _loadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumScaffold(
      appBar: const PremiumAppBar(
        title: 'Leaderboard',
        subtitle: 'Ranked by lifetime coins earned',
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: brandViolet,
          backgroundColor: surfaceAlt,
          onRefresh: _loadFirstPage,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 36),
            children: [
              FadeSlideIn(child: _hallOfFameCard()),
              const SizedBox(height: 16),
              if (_currentUserRank != null) ...[
                FadeSlideIn(
                  delay: const Duration(milliseconds: 60),
                  child: _currentUserCard(
                      _currentUserRank!, _currentUserCoins ?? 0),
                ),
                const SizedBox(height: 16),
              ],
              if (_loading && _entries.isEmpty) ...[
                const SizedBox(height: 6),
                for (var i = 0; i < 7; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SkeletonListCard(lines: i == 0 ? 2 : 1),
                  ),
              ] else if (_error != null && _entries.isEmpty)
                _errorCard()
              else if (_entries.isEmpty)
                _emptyCard()
              else ...[
                _topPerformerCard(_entries.first),
                const SizedBox(height: 18),
                const SectionHeading(
                  title: 'All rankings',
                  subtitle: 'Live positions from the partner network',
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < _entries.length; i++)
                  FadeSlideIn(
                    delay: Duration(milliseconds: (i % 8) * 40),
                    child: _leaderboardRow(_entries[i]),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: bodySmall.copyWith(color: coral),
                    ),
                  ),
                if (_loadingMore)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Center(child: ConnectingLoader(size: 40)),
                  )
                else if (_hasMore)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: GhostButton(
                      label: 'Load more',
                      icon: Icons.expand_more_rounded,
                      onTap: _loadMore,
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'You are all caught up.',
                      textAlign: TextAlign.center,
                      style: bodySmall.copyWith(color: textTertiary),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _hallOfFameCard() => GlowCard(
        glow: true,
        gradient: cyanBlueGradient,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _illustrationBadge(),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hall of fame',
                    style: heading3.copyWith(
                      color: Colors.white,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Every coin you earn moves you up the board.',
                    style: bodySmall.copyWith(
                      color: Colors.white.withValues(alpha: .9),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const GlowPill(
              label: 'LIVE',
              icon: Icons.bolt_rounded,
              gradient: violetMagentaGradient,
              foreground: Colors.white,
            ),
          ],
        ),
      );

  Widget _illustrationBadge() {
    return Container(
      width: 68,
      height: 68,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: brandGradient,
        boxShadow: glowPurple(blur: 20, alpha: .35),
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/illustrations/leaderboard_illustration.png',
          width: 62,
          height: 62,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Container(
            color: surfaceHigh,
            child:
                const Icon(Icons.emoji_events_rounded, color: gold, size: 30),
          ),
        ),
      ),
    );
  }

  Widget _currentUserCard(int rank, int coins) => GlowCard(
        glow: true,
        radius: radiusLarge,
        gradient: berryGradient,
        borderColor: brandViolet.withValues(alpha: .55),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: berryGradient,
                boxShadow: glowPurple(blur: 18, alpha: .4),
              ),
              child: const Icon(Icons.person_pin_circle_rounded,
                  color: Colors.white, size: 26),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your rank',
                    style: bodySmall.copyWith(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: .9),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '#$rank',
                    style: heading1.copyWith(
                      color: Colors.white,
                      fontSize: 26,
                    ),
                  ),
                ],
              ),
            ),
            CoinChip(amount: '$coins'),
          ],
        ),
      );

  Widget _topPerformerCard(LeaderboardEntry topPerformer) => GlowCard(
        radius: radiusXL,
        gradient: royalGradient,
        borderColor: gold.withValues(alpha: .38),
        glow: true,
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            _podiumBadge('🥇'),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Top performer',
                    style: bodySmall.copyWith(
                      fontSize: 11.5,
                      color: Colors.white.withValues(alpha: .9),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    topPerformer.isCurrentUser ? 'You' : topPerformer.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: heading2.copyWith(
                      color: Colors.white,
                      fontSize: 21,
                    ),
                  ),
                  const SizedBox(height: 6),
                  CoinChip(
                    amount: '${topPerformer.coinsEarned}',
                    compact: true,
                  ),
                ],
              ),
            ),
            const Icon(Icons.workspace_premium_rounded, color: gold, size: 30),
          ],
        ),
      );

  Widget _leaderboardRow(LeaderboardEntry entry) {
    final isCurrentUser = entry.isCurrentUser;
    return GlowCard(
      margin: const EdgeInsets.only(bottom: 10),
      radius: radiusLarge,
      gradient: rewardCardGradient(entry.rank - 1),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      glow: isCurrentUser,
      borderColor: isCurrentUser
          ? brandViolet.withValues(alpha: .6)
          : const Color(0x2EA855F7),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: entry.rank == 1
                  ? goldGradient
                  : entry.rank == 2
                      ? _silverGradient
                      : entry.rank == 3
                          ? _bronzeGradient
                          : null,
              color:
                  entry.rank <= 3 ? null : Colors.white.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(12),
              border: entry.rank <= 3
                  ? null
                  : Border.all(color: Colors.white.withValues(alpha: .35)),
              boxShadow:
                  entry.rank == 1 ? glowGold(blur: 12, alpha: .3) : const [],
            ),
            child: Center(
              child: Text(
                '${entry.rank}',
                style: bodySmall.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color:
                      entry.rank <= 3 ? const Color(0xFF3A2400) : Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    isCurrentUser ? 'You' : entry.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                if (isCurrentUser) ...[
                  const SizedBox(width: 7),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: .35)),
                    ),
                    child: Text(
                      'YOU',
                      style: bodySmall.copyWith(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: .6,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          CoinChip(amount: '${entry.coinsEarned}', compact: true),
        ],
      ),
    );
  }

  Widget _errorCard() => EmptyStateCard(
        icon: Icons.cloud_off_rounded,
        title: 'Leaderboard unavailable',
        message: _error ?? 'Could not load the leaderboard.',
        actionLabel: 'Try again',
        onAction: _loadFirstPage,
      );

  Widget _emptyCard() => const EmptyStateCard(
        icon: Icons.emoji_events_outlined,
        title: 'No rankings yet',
        message: 'Leaderboard entries will appear as soon as players start '
            'earning coins.',
      );

  Widget _podiumBadge(String emoji) => Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          gradient: goldGradient,
          borderRadius: BorderRadius.circular(19),
          boxShadow: glowGold(blur: 20, alpha: .38),
          border: Border.all(color: const Color(0xFFFFE9A3), width: 1.2),
        ),
        child: Center(
          child: Text(emoji, style: const TextStyle(fontSize: 28)),
        ),
      );
}
