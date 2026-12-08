import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../theme_design_system.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glow_card.dart';
import '../widgets/loading_states.dart';

class ContentWebviewScreen extends StatefulWidget {
  final String url;
  final String title;

  const ContentWebviewScreen(
      {super.key, required this.url, required this.title});

  @override
  State<ContentWebviewScreen> createState() => _ContentWebviewScreenState();
}

class _ContentWebviewScreenState extends State<ContentWebviewScreen> {
  late final WebViewController controller;
  bool isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    // ఇది లేటెస్ట్ WebView కోడ్ (ఎర్రర్స్ రావు)
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(inkBase)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted && !isLoading) setState(() => isLoading = true);
          },
          onPageFinished: (url) {
            if (mounted) setState(() => isLoading = false);
          },
          onWebResourceError: (error) {
            // Only surface main-frame failures; sub-resource failures are common.
            if (!mounted || error.isForMainFrame == false) return;
            setState(() {
              _hasError = true;
              isLoading = false;
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  void _retry() {
    setState(() {
      _hasError = false;
      isLoading = true;
    });
    controller.loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return PremiumScaffold(
      animateBackground: false,
      appBar: PremiumAppBar(
        title: widget.title,
        subtitle: 'Secure in-app experience',
        actions: [
          IconButton(
            tooltip: 'Reload',
            onPressed: isLoading ? null : _retry,
            icon: const Icon(Icons.refresh_rounded, color: textSecondary),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _progressBar(),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(radiusLarge),
                      ),
                      child: WebViewWidget(controller: controller),
                    ),
                  ),
                  if (isLoading)
                    Positioned.fill(
                      child: ColoredBox(
                        color: inkBase.withValues(alpha: .82),
                        child: const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ConnectingLoader(size: 58),
                              SizedBox(height: 16),
                              Text(
                                'Loading content',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (_hasError)
                    Positioned.fill(
                      child: ColoredBox(
                        color: inkBase.withValues(alpha: .9),
                        child: Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: EmptyStateCard(
                              icon: Icons.wifi_off_rounded,
                              title: 'Page could not load',
                              message:
                                  'Check your connection and try opening this page again.',
                              actionLabel: 'Try again',
                              onAction: _retry,
                            ),
                          ),
                        ),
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

  Widget _progressBar() {
    return SizedBox(
      height: 3,
      child: isLoading
          ? const LinearProgressIndicator(
              minHeight: 3,
              backgroundColor: surfaceHigh,
              valueColor: AlwaysStoppedAnimation(brandViolet),
            )
          : const SizedBox.shrink(),
    );
  }
}
