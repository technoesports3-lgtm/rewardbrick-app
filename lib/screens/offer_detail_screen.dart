import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/api_service.dart';
import '../theme_design_system.dart';
import '../utils/youtube_video.dart';
import '../widgets/aurora_background.dart';
import '../widgets/loading_states.dart';

class OfferDetailScreen extends StatefulWidget {
  final Map<dynamic, dynamic> offer;
  final VoidCallback onStartTask;
  final ApiService? api;
  final String userId;

  const OfferDetailScreen({
    super.key,
    required this.offer,
    required this.onStartTask,
    this.api,
    this.userId = '',
  });

  @override
  State<OfferDetailScreen> createState() => _OfferDetailScreenState();
}

class _OfferDetailScreenState extends State<OfferDetailScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  XFile? _proof;
  bool _submitting = false;
  bool _submitted = false;

  String _value(String key, [String fallback = '']) =>
      (widget.offer[key] ?? fallback).toString();

  bool get _isAdminOffer {
    final source = _value('source').toLowerCase();
    final type = _value('offer_type').toLowerCase();
    return source == 'admin' ||
        widget.offer['is_admin_offer'] == true ||
        widget.offer['requires_proof'] == true ||
        widget.offer['allow_screenshot'] == true ||
        widget.offer['task_id'] != null ||
        type == 'admin' ||
        (widget.offer['id'] != null && widget.offer['offer_id'] == null);
  }

  int? get _taskId {
    final raw = widget.offer['task_id'] ?? widget.offer['id'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw');
  }

  Future<void> _pickScreenshot() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image != null && mounted) setState(() => _proof = image);
    } catch (error) {
      debugPrint('Offer screenshot could not be selected: $error');
      if (mounted) _showMessage('Could not open your photo gallery.');
    }
  }

  Future<void> _submitProof() async {
    final api = widget.api;
    final taskId = _taskId;
    final proof = _proof;
    if (api == null || widget.userId.isEmpty || taskId == null) {
      _showMessage('Screenshot upload is unavailable for this offer.');
      return;
    }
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
      final proofUrl = await api.uploadTaskProof(
        widget.userId,
        bytes,
        contentType,
      );
      await api.submitDailyTaskProof(widget.userId, taskId, proofUrl);
      if (!mounted) return;
      setState(() => _submitted = true);
      _showMessage(
          'Screenshot uploaded! Admin will verify and credit Brick Coins.');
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
    final title = _value('offer_title', 'Offer');
    final description = _value('offer_description');
    final imageUrl = _value('offer_image');
    final videoUrl = _value('offer_video', _value('video_url'));
    final reward = _value('offer_virtual_currency');
    final rewardNum = num.tryParse(reward.replaceAll(RegExp(r'[^0-9.]'), ''));
    final type = _value('offer_type', 'Task').toUpperCase();
    final instructions = widget.offer['offer_instructions'] is List
        ? (widget.offer['offer_instructions'] as List)
            .map((instruction) => instruction.toString())
            .where((instruction) => instruction.trim().isNotEmpty)
            .toList()
        : description.trim().isEmpty
            ? <String>[]
            : <String>[description];

    return PremiumScaffold(
      appBar: PremiumAppBar(
        title: title,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            if (imageUrl.isNotEmpty || videoUrl.isNotEmpty) ...[
              OfferMedia(imageUrl: imageUrl, videoUrl: videoUrl),
              const SizedBox(height: 14),
            ],
            _startTaskButton(),
            const SizedBox(height: 14),
            _panel(
              title: 'Details',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: .28)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total reward',
                                style: GoogleFonts.plusJakartaSans(
                                    color: Colors.white.withValues(alpha: .9),
                                    fontSize: 12)),
                            if (rewardNum != null && rewardNum > 0)
                              Text(
                                '100 Brick Coins = ₹1 (≈ ₹${(rewardNum / 100).toStringAsFixed(2)})',
                                style: GoogleFonts.plusJakartaSans(
                                  color: Colors.white.withValues(alpha: .78),
                                  fontSize: 10.5,
                                ),
                              ),
                          ],
                        ),
                        if (reward.isNotEmpty)
                          Row(children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: goldGradient,
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: .7)),
                              ),
                              child: const Icon(Icons.star_rounded,
                                  color: Color(0xFF78350F), size: 15),
                            ),
                            const SizedBox(width: 6),
                            Text('$reward Brick Coins',
                                style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16)),
                          ]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _metaPill(Icons.bolt_rounded, type),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _panel(
              title: 'Tasks',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (instructions.isEmpty)
                    Text('No additional instructions provided by the partner.',
                        style: GoogleFonts.plusJakartaSans(
                            color: Colors.white.withValues(alpha: .92),
                            fontSize: 12.5,
                            height: 1.35))
                  else
                    ...instructions.asMap().entries.map((entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text('${entry.key + 1}. ${entry.value}',
                              style: GoogleFonts.plusJakartaSans(
                                  color: Colors.white.withValues(alpha: .94),
                                  fontSize: 12.5,
                                  height: 1.35)),
                        )),
                ],
              ),
            ),
            if (_isAdminOffer && widget.api != null) ...[
              const SizedBox(height: 14),
              _screenshotUploadPanel(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _startTaskButton() => DecoratedBox(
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
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          onPressed: widget.onStartTask,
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
      );

  Widget _screenshotUploadPanel() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: berryGradient,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: .38)),
          boxShadow: glowPurple(blur: 22, alpha: .24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Upload screenshot',
                style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              'Upload your completion screenshot. Once verified and approved by the admin, Brick Coins will be credited automatically.',
              style: GoogleFonts.plusJakartaSans(
                  color: Colors.white.withValues(alpha: .92),
                  fontSize: 12,
                  height: 1.4),
            ),
            const SizedBox(height: 14),
            if (_submitting)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: ScreenshotUploadLoader(size: 96),
                ),
              )
            else if (_submitted)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Screenshot submitted for admin verification.',
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              )
            else ...[
              if (_proof != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: .3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.image_rounded, color: Colors.white),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(_proof!.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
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
                  onPressed: _pickScreenshot,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Choose screenshot'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side:
                        BorderSide(color: Colors.white.withValues(alpha: .72)),
                  ),
                ),
              if (_proof != null)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _submitProof,
                    icon: const Icon(Icons.cloud_upload_rounded),
                    label: const Text('Submit screenshot'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: const Color(0xFF1E103C),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: GoogleFonts.outfit(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      );

  Widget _panel({required String title, required Widget child}) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: title == 'Tasks' ? violetMagentaGradient : cyanBlueGradient,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: .36)),
          boxShadow: glowPurple(blur: 22, alpha: .22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            child,
          ],
        ),
      );

  Widget _metaPill(IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .16),
            border: Border.all(color: Colors.white.withValues(alpha: .3)),
            borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white, size: 15),
          const SizedBox(width: 4),
          Text(label,
              style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700)),
        ]),
      );
}

class OfferMedia extends StatefulWidget {
  final String imageUrl;
  final String videoUrl;

  const OfferMedia({
    super.key,
    required this.imageUrl,
    required this.videoUrl,
  });

  @override
  State<OfferMedia> createState() => _OfferMediaState();
}

class _OfferMediaState extends State<OfferMedia> {
  WebViewController? _controller;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final videoId = youtubeVideoId(widget.videoUrl);
    if (videoId == null) {
      _loading = false;
      return;
    }

    final videoUri = Uri.https(
      'www.youtube-nocookie.com',
      '/embed/$videoId',
      const {
        'autoplay': '1',
        'mute': '1',
        'playsinline': '1',
        'rel': '0',
      },
    );
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (_) {
            if (mounted) {
              setState(() {
                _failed = true;
                _loading = false;
              });
            }
          },
        ),
      )
      ..loadRequest(videoUri);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (controller != null && !_failed)
              WebViewWidget(controller: controller)
            else
              _fallbackImage(),
            if (_loading && controller != null)
              const Center(child: AppLottieLoader(size: 64)),
          ],
        ),
      ),
    );
  }

  Widget _fallbackImage() {
    if (widget.imageUrl.isEmpty) {
      return Container(
        color: primaryLightBlue,
        child: const Icon(Icons.apps_rounded, color: primaryDarkBlue, size: 58),
      );
    }
    return Image.network(
      widget.imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: primaryLightBlue,
        child: const Icon(Icons.apps_rounded, color: primaryDarkBlue, size: 58),
      ),
    );
  }
}
