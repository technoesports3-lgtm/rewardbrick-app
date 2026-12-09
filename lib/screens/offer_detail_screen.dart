import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../theme_design_system.dart';
import '../utils/youtube_video.dart';
import '../widgets/glow_card.dart';
import '../widgets/loading_states.dart';

class OfferDetailScreen extends StatelessWidget {
  final Map<dynamic, dynamic> offer;
  final VoidCallback onStartTask;

  const OfferDetailScreen({
    super.key,
    required this.offer,
    required this.onStartTask,
  });

  static const _background = bgLight;
  static const _deepBlue = textDark;

  String _value(String key, [String fallback = '']) =>
      (offer[key] ?? fallback).toString();

  @override
  Widget build(BuildContext context) {
    final title = _value('offer_title', 'Offer');
    final description = _value('offer_description');
    final imageUrl = _value('offer_image');
    final videoUrl = _value('offer_video', _value('video_url'));
    final reward = _value('offer_virtual_currency');
    final type = _value('offer_type', 'Task').toUpperCase();
    final instructions = offer['offer_instructions'] is List
        ? (offer['offer_instructions'] as List)
            .map((instruction) => instruction.toString())
            .where((instruction) => instruction.trim().isNotEmpty)
            .toList()
        : description.trim().isEmpty
            ? <String>[]
            : <String>[description];

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        foregroundColor: _deepBlue,
        title: Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
                color: _deepBlue, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: [
          OfferMedia(imageUrl: imageUrl, videoUrl: videoUrl),
          const SizedBox(height: 14),
          _panel(
            title: 'Details',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.poppins(
                        color: Colors.white, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(13),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: .28)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total reward',
                          style: GoogleFonts.poppins(
                              color: Colors.white.withValues(alpha: .9),
                              fontSize: 12)),
                      if (reward.isNotEmpty)
                        Row(children: [
                          const Icon(Icons.monetization_on_rounded,
                              color: Color(0xFFE0A91F), size: 21),
                          const SizedBox(width: 5),
                          Text(reward,
                              style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17)),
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
                      style: GoogleFonts.poppins(
                          color: Colors.white.withValues(alpha: .92),
                          fontSize: 12,
                          height: 1.3))
                else
                  ...instructions.asMap().entries.map((entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Text('${entry.key + 1}. ${entry.value}',
                            style: GoogleFonts.poppins(
                                color: Colors.white.withValues(alpha: .92),
                                fontSize: 12,
                                height: 1.3)),
                      )),
              ],
            ),
          ),
        ],
      ),
      bottomSheet: Container(
        color: _background,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: SizedBox(
          width: double.infinity,
          child: GradientButton(
            label: 'Start Task',
            icon: Icons.play_arrow_rounded,
            onTap: onStartTask,
          ),
        ),
      ),
    );
  }

  Widget _panel({required String title, required Widget child}) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: title == 'Tasks' ? violetMagentaGradient : cyanBlueGradient,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: .32)),
          boxShadow: glowPurple(blur: 22, alpha: .18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 16,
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
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w600)),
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
