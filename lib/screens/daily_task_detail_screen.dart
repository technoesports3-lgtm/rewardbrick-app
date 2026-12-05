import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';
import '../theme_design_system.dart';
import 'content_webview_screen.dart';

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
  XFile? _proof;
  bool _submitting = false;

  Future<void> _openLink(String url, String title) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') {
      _showMessage('This task link is unavailable.');
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ContentWebviewScreen(url: url, title: title),
      ),
    );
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
    final videoUrl = task['instruction_video_url']?.toString() ?? '';
    final reward = task['reward_coins'] ?? 0;
    final submission = task['today_submission'];
    final status = submission is Map ? submission['status']?.toString() : null;
    final canSubmit = status != 'pending' && status != 'approved';

    return Scaffold(
      backgroundColor: bgLight,
      appBar: AppBar(
        title: Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        backgroundColor: bgLight,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x140D3254),
                  blurRadius: 16,
                  offset: Offset(0, 7),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Task details',
                    style: GoogleFonts.poppins(
                        color: textDark,
                        fontSize: 17,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Text(
                  description.isEmpty ? 'Complete this task and upload proof.' : description,
                  style: GoogleFonts.poppins(
                      color: textMedium, height: 1.5, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.monetization_on_rounded,
                        color: Color(0xFFE0A91F)),
                    const SizedBox(width: 6),
                    Text('$reward coins after admin approval',
                        style: GoogleFonts.poppins(
                            color: textDark, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 16),
                if (videoUrl.isNotEmpty)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _openLink(videoUrl, 'Instructions'),
                      icon: const Icon(Icons.play_circle_outline_rounded),
                      label: const Text('Watch video instructions'),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _openLink(taskUrl, title),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('Open task'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Upload screenshot',
                    style: GoogleFonts.poppins(
                        color: textDark,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(
                  'Your reward will be added to your wallet after the admin verifies your screenshot.',
                  style: GoogleFonts.poppins(
                      color: textMedium, fontSize: 12, height: 1.45),
                ),
                const SizedBox(height: 14),
                if (_proof != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: bgLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.image_rounded, color: primaryDarkBlue),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(_proof!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(fontSize: 12)),
                        ),
                        IconButton(
                          onPressed: _pickScreenshot,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: _submitting ? null : _pickScreenshot,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Choose screenshot'),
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
                        color: status == 'rejected'
                            ? Colors.red.shade700
                            : primaryDarkBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                  if (status == 'rejected' &&
                      submission is Map &&
                      (submission['admin_note']?.toString().isNotEmpty ?? false))
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text('Admin note: ${submission['admin_note']}',
                          style: GoogleFonts.poppins(
                              color: textMedium, fontSize: 12)),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomSheet: canSubmit
          ? Container(
              color: bgLight,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed:
                      _submitting || _proof == null ? null : _submitProof,
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryDarkBlue,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(status == 'rejected'
                          ? 'Resubmit for review'
                          : 'Submit for review'),
                ),
              ),
            )
          : null,
    );
  }
}
