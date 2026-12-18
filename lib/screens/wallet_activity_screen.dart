import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme_design_system.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glow_card.dart';
import '../widgets/loading_states.dart';

class WalletActivityScreen extends StatefulWidget {
  final ApiService api;
  final String userId;

  const WalletActivityScreen({
    super.key,
    required this.api,
    required this.userId,
  });

  @override
  State<WalletActivityScreen> createState() => _WalletActivityScreenState();
}

class _WalletActivityScreenState extends State<WalletActivityScreen> {
  static const _pageSize = 30;

  final List<dynamic> _activity = [];
  int _offset = 0;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadActivity();
  }

  Future<void> _loadActivity({bool refresh = false}) async {
    if (_loading || (!_hasMore && !refresh)) return;
    setState(() {
      _loading = true;
      _error = null;
      if (refresh) {
        _activity.clear();
        _offset = 0;
        _hasMore = true;
      }
    });

    try {
      final result = await widget.api.getWalletActivity(
        widget.userId,
        limit: _pageSize,
        offset: _offset,
      );
      if (!mounted) return;
      final items = result['activity'] as List<dynamic>;
      setState(() {
        _activity.addAll(items);
        _offset += items.length;
        _hasMore = result['has_more'] as bool;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error is ApiRequestException
            ? error.message
            : 'Could not load wallet activity. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final showSkeleton = _activity.isEmpty && _loading;
    return PremiumScaffold(
      appBar: const PremiumAppBar(
        title: 'Transaction History',
        subtitle: 'Every coin in and out of your wallet',
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: brandViolet,
          backgroundColor: surfaceAlt,
          onRefresh: () => _loadActivity(refresh: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              if (showSkeleton) ...[
                const FadeSlideIn(
                    child: SectionHeading(title: 'Loading activity')),
                const SizedBox(height: 14),
                for (var i = 0; i < 6; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SkeletonListCard(lines: i.isEven ? 2 : 1),
                  ),
              ] else if (_activity.isEmpty && _error != null)
                EmptyStateCard(
                  icon: Icons.cloud_off_rounded,
                  title: 'Activity unavailable',
                  message: _error!,
                  actionLabel: 'Try again',
                  onAction: () => _loadActivity(refresh: true),
                )
              else if (_activity.isEmpty)
                const EmptyStateCard(
                  icon: Icons.receipt_long_rounded,
                  title: 'Nothing here yet',
                  message:
                      'Your wallet transactions will appear here as you earn and redeem.',
                )
              else ...[
                FadeSlideIn(
                  child: SectionHeading(
                    title: 'Transaction history',
                    subtitle: '${_activity.length} entries loaded',
                  ),
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < _activity.length; i++)
                  FadeSlideIn(
                    delay: Duration(milliseconds: (i % 6) * 45),
                    child: _activityTile(_activity[i]),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: EmptyStateCard(
                      icon: Icons.error_outline_rounded,
                      title: 'Could not load more',
                      message: _error!,
                      actionLabel: 'Retry',
                      onAction: _loadActivity,
                    ),
                  ),
                if (_hasMore && _error == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: GhostButton(
                      label: _loading ? 'Loading more…' : 'Load more',
                      icon: Icons.expand_more_rounded,
                      onTap: _loadActivity,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _activityTile(dynamic item) {
    final data = item is Map ? item : <dynamic, dynamic>{};
    final activityType = (data['activity_type'] ?? '').toString();
    final amount = num.tryParse('${data['amount_coins'] ?? 0}') ?? 0;
    final rawTitle = (data['title'] ?? 'Wallet activity').toString();
    final rawStatus = (data['status'] ?? '').toString();
    final voucher = data['voucher_reference'];
    final status = voucher is String && voucher.isNotEmpty
        ? '$rawStatus · Voucher: $voucher'
        : rawStatus.replaceAll('_', ' ');
    final dateValue = DateTime.tryParse('${data['created_at'] ?? ''}');
    final dateLabel = dateValue == null
        ? ''
        : '${dateValue.toLocal().day.toString().padLeft(2, '0')}/'
            '${dateValue.toLocal().month.toString().padLeft(2, '0')}/'
            '${dateValue.toLocal().year}';
    final isCredit = amount > 0;
    final isWithdrawal = activityType == 'withdrawal';
    final icon =
        isWithdrawal ? Icons.card_giftcard_rounded : Icons.swap_vert_rounded;
    final color = isCredit ? mint : coral;
    final amountLabel =
        '${isCredit ? '+' : ''}${amount.toStringAsFixed(amount % 1 == 0 ? 0 : 2)} coins';

    return GlowCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      radius: radiusLarge,
      gradient: isWithdrawal
          ? violetMagentaGradient
          : isCredit
              ? cyanBlueGradient
              : royalGradient,
      child: Row(
        children: [
          IconBadge(
            icon: icon,
            color: color,
            size: 44,
            radius: 14,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rawTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: bodyLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [status, dateLabel]
                      .where((value) => value.isNotEmpty)
                      .join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: .88),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _amountPill(amountLabel, isCredit),
        ],
      ),
    );
  }

  Widget _amountPill(String label, bool positive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: Colors.white.withValues(alpha: .35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            positive
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
            size: 12,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: bodySmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
