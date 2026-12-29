import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../services/ad_service.dart';
import '../services/api_service.dart';
import '../theme_design_system.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glow_card.dart';
import '../widgets/loading_states.dart';
import 'content_webview_screen.dart';
import 'offer_detail_screen.dart';

class DailyTaskDetailScreen extends StatefulWidget {
  final ApiService api;
  final String userId;
  final Map<String, dynamic> task;

  const DailyTaskDetailScreen({
    super.key,
    required this.api,
    required this.userId,
    required this.task,
  });

  @override
  State<DailyTaskDetailScreen> createState() => _DailyTaskDetailScreenState();
}

class _DailyTaskDetailScreenState extends State<DailyTaskDetailScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final AdService _adService = AdService();
  XFile? _proof;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _adService.loadAd();
  }

  Future<void> _openLink(String url, String title) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') {
      _showMessage('This task link is unavailable.');
      return;
    }
    _adService.showAdGate(context, () {
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ContentWebviewScreen(url: url, title: title),
        ),
      );
    });
  }

  Future<void> _pickScreenshot() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image != null && mounted) setState(() => _proof = image);
    } catch (error) {
      debugPrint('Task screenshot could not be selected: $error');
      if (mounted) _showMessage('Could not open your photo gallery.');
    }
  }

  Future<void> _submitProof() async {
    final proof = _proof;
    if (proof == null) {
      _showMessage('Choose a screenshot before submitting.');
      return;
    }
    setState(() => _submitting = true);
    try {
      final bytes = await proof.readAsBytes();
      if (bytes.length > 10 * 1024 * 1024) {
        throw const ApiRequestException(
          'Choose a screenshot smaller than 10 MB.',
        );
      }
      final extension = proof.name.split('.').last.toLowerCase();
      final contentType = switch (extension) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'jpg' || 'jpeg' => 'image/jpeg',
        _ => throw const ApiRequestException(
            'Choose a PNG, JPEG or WebP screenshot.',
          ),
      };
      final proofUrl = await widget.api.uploadTaskProof(
        widget.userId,
        bytes,
        contentType,
      );
      await widget.api.submitDailyTaskProof(
        widget.userId,
        (widget.task['id'] as num).toInt(),
        proofUrl,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      _showMessage(error is ApiRequestException
          ? error.message
          : 'Could not submit your screenshot. Please try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final title = task['title']?.toString() ?? 'Daily task';
    final description = task['description']?.toString() ?? '';
    final taskUrl = task['task_url']?.toString() ?? '';
    final videoUrl = (task['instruction_video_url'] ??
            task['video_url'] ??
            task['offer_video'] ??
            '')
        .toString();
    final imageUrl =
        (task['image_url'] ?? task['offer_image'] ?? '').toString();
    final reward = task['reward_coins'] ?? 0;
    final submission = task['today_submission'];
    final status = submission is Map ? submission['status']?.toString() : null;
    final canSubmit = status != 'pending' && status != 'approved';

    return PremiumScaffold(
      appBar: PremiumAppBar(
        title: title,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
          children: [
            if (videoUrl.isNotEmpty || imageUrl.isNotEmpty) ...[
              OfferMedia(imageUrl: imageUrl, videoUrl: videoUrl),
              const SizedBox(height: 14),
            ],
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFE54C), Color(0xFFFFA800)],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFFFF59D).withValues(alpha: .85),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFC107).withValues(alpha: .46),
                    blurRadius: 18,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: () => _openLink(taskUrl, title),
                icon: const Icon(Icons.play_arrow_rounded, size: 26),
                label: const Text('Start Task'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: const Color(0xFF1E103C),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  textStyle: GoogleFonts.outfit(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const AdMobBannerSlot(),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: royalGradient,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: .36)),
                boxShadow: glowPurple(blur: 22, alpha: .2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Task details',
                      style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  Text(
                    description.isEmpty
                        ? 'Complete this task and upload proof.'
                        : description,
                    style: GoogleFonts.plusJakartaSans(
                        color: Colors.white.withValues(alpha: .94),
                        height: 1.5,
                        fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: goldGradient,
                          border: Border.all(
                              color: Colors.white.withValues(alpha: .7)),
                        ),
                        child: const Icon(Icons.star_rounded,
                            color: Color(0xFF78350F), size: 16),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('$reward Brick Coins after admin approval',
                            style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: berryGradient,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: .3)),
                boxShadow: glowPurple(blur: 22, alpha: .18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Upload screenshot',
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(
                    'Your reward will be added to your wallet after the admin verifies your screenshot.',
                    style: GoogleFonts.poppins(
                        color: Colors.white.withValues(alpha: .92),
                        fontSize: 12,
                        height: 1.45),
                  ),
                  const SizedBox(height: 14),
                  if (_submitting)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: ScreenshotUploadLoader(size: 96),
                      ),
                    )
                  else if (_proof != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: .3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.image_rounded, color: Colors.white),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(_proof!.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                    fontSize: 12, color: Colors.white)),
                          ),
                          IconButton(
                            onPressed: _pickScreenshot,
                            icon: const Icon(Icons.refresh_rounded),
                            color: Colors.white,
                          ),
                        ],
                      ),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: _submitting ? null : _pickScreenshot,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: const Text('Choose screenshot'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                            color: Colors.white.withValues(alpha: .65)),
                      ),
                    ),
                  if (status != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      status == 'approved'
                          ? 'Approved — your task reward has been credited.'
                          : status == 'pending'
                              ? 'Your screenshot is waiting for admin review.'
                              : 'Your previous submission was rejected. You can upload new proof.',
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                    if (status == 'rejected' &&
                        submission is Map &&
                        (submission['admin_note']?.toString().isNotEmpty ??
                            false))
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text('Admin note: ${submission['admin_note']}',
                            style: GoogleFonts.poppins(
                                color: Colors.white.withValues(alpha: .92),
                                fontSize: 12)),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: canSubmit
          ? Container(
              decoration: BoxDecoration(
                gradient: cyanBlueGradient,
                boxShadow: glowPurple(blur: 18, alpha: .18),
              ),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: GradientButton(
                label: status == 'rejected'
                    ? 'Resubmit for review'
                    : 'Submit for review',
                icon: Icons.check_circle_outline_rounded,
                onTap: _proof == null ? null : _submitProof,
                loading: _submitting,
                enabled: !_submitting && _proof != null,
              ),
            )
          : null,
    );
  }
}
