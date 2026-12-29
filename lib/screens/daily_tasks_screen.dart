import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

import '../services/ad_service.dart';
import '../services/api_service.dart';
import '../theme_design_system.dart';
import '../widgets/aurora_background.dart';
import '../widgets/loading_states.dart';
import 'daily_task_detail_screen.dart';

class DailyTasksScreen extends StatefulWidget {
  final ApiService api;
  final String userId;
  final Future<void> Function()? onWalletUpdated;

  const DailyTasksScreen({
    super.key,
    required this.api,
    required this.userId,
    this.onWalletUpdated,
  });

  @override
  State<DailyTasksScreen> createState() => _DailyTasksScreenState();
}

class _DailyTasksScreenState extends State<DailyTasksScreen> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;
  bool _redeeming = false;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.getDailyTasks(widget.userId);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiRequestException
            ? error.message
            : 'Could not load daily tasks. Please try again.';
        _loading = false;
      });
    }
  }

  Future<void> _openTask(Map<String, dynamic> task) async {
    final submitted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => DailyTaskDetailScreen(
          api: widget.api,
          userId: widget.userId,
          task: task,
        ),
      ),
    );
    if (submitted == true) await _loadTasks();
  }

  Future<void> _showRedeemDialog() async {
    final controller = TextEditingController();
    final amount = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Redeem diamonds'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Diamonds to redeem',
            helperText:
                '100 Brick Coins = ₹1 · Redeem diamonds to Brick Coins.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value != null && value > 0) Navigator.pop(context, value);
            },
            child: const Text('Redeem'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (amount == null || !mounted) return;

    setState(() => _redeeming = true);
    try {
      final result = await widget.api.redeemDiamonds(widget.userId, amount);
      if (!mounted) return;
      await _loadTasks();
      await widget.onWalletUpdated?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('${result['coins_credited']} coins added to your wallet.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error is ApiRequestException
              ? error.message
              : 'Diamond redemption failed. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _redeeming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final tasks = data?['tasks'] is List
        ? (data!['tasks'] as List)
            .whereType<Map>()
            .where((task) {
              final submission = task['today_submission'];
              return submission is! Map ||
                  submission['status']?.toString() != 'approved';
            })
            .map((task) => Map<String, dynamic>.from(task))
            .toList()
        : <Map<String, dynamic>>[];
    final diamonds = data?['diamonds'] ?? 0;
    final monthlyReward = data?['monthly_diamond_reward'] ?? 700;
    final coinsPerDiamond = data?['coins_per_diamond'] ?? 10;

    return PremiumScaffold(
      appBar: const PremiumAppBar(
        title: 'Daily tasks',
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _loadTasks,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: violetMagentaGradient,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white.withValues(alpha: .3)),
                  boxShadow: glowPurple(blur: 24, alpha: .2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$monthlyReward monthly Diamonds',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(
                      'Complete every active daily task and get it approved each day for a full calendar month. Your diamonds are awarded the following month.',
                      style: GoogleFonts.poppins(
                          color: Colors.white.withValues(alpha: .9),
                          fontSize: 12,
                          height: 1.5),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Lottie.network(
                          'https://lottie.host/c694b5d6-07a4-4f73-9c38-ac6a6160b995/u8IIs9WsQr.lottie',
                          width: 46,
                          height: 46,
                          fit: BoxFit.contain,
                          repeat: true,
                          errorBuilder: (_, __, ___) => Image.asset(
                            'assets/illustrations/diamond_illustration.png',
                            width: 42,
                            height: 42,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$diamonds diamonds  •  $coinsPerDiamond coins each',
                            style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _redeeming || (diamonds as num) < 1
                              ? null
                              : _showRedeemDialog,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white70),
                          ),
                          child: _redeeming
                              ? const AppLottieLoader(size: 24)
                              : const Text('Redeem'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const AdMobBannerSlot(),
              const SizedBox(height: 14),
              Text('Keep your daily streak',
                  style: GoogleFonts.outfit(
                      color: textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                'Each task reward is credited after admin approval.',
                style: GoogleFonts.outfit(color: textSecondary, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: AppLottieLoader(size: 72),
                  ),
                )
              else if (_error != null)
                _messageCard(
                  _error!,
                  action: TextButton(
                    onPressed: _loadTasks,
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    child: const Text('Try again'),
                  ),
                )
              else if (tasks.isEmpty)
                _messageCard('Daily tasks will appear here when available.')
              else
                ...tasks.asMap().entries.map(
                      (entry) => _taskCard(entry.value, entry.key),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _taskCard(Map<String, dynamic> task, int index) {
    final submission = task['today_submission'];
    final status = submission is Map ? submission['status']?.toString() : null;
    final reward = task['reward_coins'] ?? 0;
    final isReviewed = status == 'pending' || status == 'approved';
    final statusLabel = status == 'approved'
        ? 'Approved'
        : status == 'pending'
            ? 'Under review'
            : status == 'rejected'
                ? 'Needs resubmission'
                : 'Available today';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.transparent,
      elevation: 0,
      shadowColor: brandPurple.withValues(alpha: .18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.white.withValues(alpha: .32)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          gradient: rewardCardGradient(index),
          borderRadius: BorderRadius.circular(18),
        ),
        child: ListTile(
          tileColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          selectedTileColor: Colors.transparent,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: _taskLeadingIcon(task),
          title: Text(task['title']?.toString() ?? 'Daily task',
              style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700)),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              statusLabel,
              style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: .92),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600),
            ),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFFE54C), Color(0xFFFFA800)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFC107).withValues(alpha: .35),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.monetization_on_rounded,
                        color: Color(0xFF1E103C), size: 15),
                    const SizedBox(width: 3),
                    Text(
                      '+$reward',
                      style: GoogleFonts.outfit(
                        color: const Color(0xFF1E103C),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Icon(
                isReviewed
                    ? Icons.check_circle_outline_rounded
                    : Icons.chevron_right,
                color: Colors.white,
                size: 18,
              ),
            ],
          ),
          onTap: () => _openTask(task),
        ),
      ),
    );
  }

  Widget _taskLeadingIcon(Map<String, dynamic> task) {
    final imageUrl =
        (task['image_url'] ?? task['offer_image'] ?? '').toString().trim();
    final hasVideo = (task['instruction_video_url'] ?? task['video_url'] ?? '')
        .toString()
        .trim()
        .isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _fallbackTaskIcon(hasVideo),
              )
            : _fallbackTaskIcon(hasVideo),
      ),
    );
  }

  Widget _fallbackTaskIcon(bool hasVideo) => Image.asset(
        'assets/illustrations/rewardbrick_logo.png',
        width: 44,
        height: 44,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Container(
          width: 44,
          height: 44,
          color: surfaceHigh,
          child: Icon(
            hasVideo ? Icons.play_circle_fill_rounded : Icons.bolt_rounded,
            color: brandViolet,
            size: 26,
          ),
        ),
      );

  Widget _messageCard(String message, {Widget? action}) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: cyanBlueGradient,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: .3)),
          boxShadow: glowPurple(blur: 20, alpha: .16),
        ),
        child: Column(
          children: [
            Text(message,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(color: Colors.white)),
            if (action != null) action,
          ],
        ),
      );
}
