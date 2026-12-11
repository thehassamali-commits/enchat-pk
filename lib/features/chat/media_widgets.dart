import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../app/glass.dart';
import '../../app/motion.dart';
import '../../app/theme.dart';
import '../../core/chat/chat_repository.dart';
import '../../core/media/device_media.dart';
import '../../core/media/media_ref.dart';
import '../../core/media/media_store.dart';

/// "0:07" style time for voice notes.
String formatVoiceTime(Duration d) {
  final seconds = d.inSeconds;
  final m = seconds ~/ 60;
  final s = (seconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

String _failureText(Object? error) =>
    error is ChatFailure ? error.message : 'Could not load the file.';

/// A picture inside a message bubble. It downloads and unscrambles the file
/// once, shows a box of the right shape while waiting, and opens full screen
/// on tap. Owner: Hassam.
class MediaImageView extends StatefulWidget {
  const MediaImageView({super.key, required this.media, required this.store});

  final MediaRef media;
  final MediaStore store;

  @override
  State<MediaImageView> createState() => _MediaImageViewState();
}

class _MediaImageViewState extends State<MediaImageView> {
  late Future<Uint8List> _bytes = widget.store.download(widget.media);

  void _retry() => setState(() => _bytes = widget.store.download(widget.media));

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context);
    final width = math.min(240.0, screen.size.width * 0.6);
    final w = widget.media.width;
    final h = widget.media.height;
    final ratio = (w != null && h != null && w > 0)
        ? (h / w).clamp(0.6, 1.5).toDouble()
        : 0.75;
    final height = width * ratio;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: width,
        height: height,
        child: FutureBuilder<Uint8List>(
          future: _bytes,
          builder: (context, snapshot) {
            final data = snapshot.data;
            if (data != null) {
              return GestureDetector(
                key: const ValueKey('image-open'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ImageViewerScreen(bytes: data),
                  ),
                ),
                child: Image.memory(
                  data,
                  width: width,
                  height: height,
                  fit: BoxFit.cover,
                  cacheWidth: (width * screen.devicePixelRatio).round(),
                  gaplessPlayback: true,
                  errorBuilder: (context, error, stack) => const _Problem(
                    text: 'Could not show this picture',
                    onRetry: null,
                  ),
                ),
              );
            }
            if (snapshot.hasError) {
              return _Problem(
                text: _failureText(snapshot.error),
                onRetry: _retry,
              );
            }
            return const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({required this.text, required this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primarySoft,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.broken_image_outlined, color: AppColors.muted),
          const SizedBox(height: 4),
          Text(
            text,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          if (onRetry != null)
            TextButton(
              key: const ValueKey('media-retry'),
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
        ],
      ),
    );
  }
}

/// A picture full screen: pinch to zoom, drag to move.
class ImageViewerScreen extends StatelessWidget {
  const ImageViewerScreen({super.key, required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: InteractiveViewer(
          maxScale: 5,
          child: Center(child: Image.memory(bytes, fit: BoxFit.contain)),
        ),
      ),
    );
  }
}

/// A voice note inside a bubble: play / pause button, progress, time.
/// One note plays at a time (the [VoicePlayer] is shared).
class VoiceNoteView extends StatelessWidget {
  const VoiceNoteView({
    super.key,
    required this.messageId,
    required this.media,
    required this.store,
    required this.player,
    required this.color,
  });

  final String messageId;
  final MediaRef media;
  final MediaStore store;
  final VoicePlayer player;

  /// Colour of the button and the bar (white on my bubbles).
  final Color color;

  Future<void> _tap(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await player.toggle(messageId, () => store.download(media));
    } on ChatFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final active = player.currentId == messageId;
        final playing = active && player.playing;
        final total = Duration(milliseconds: media.durationMs ?? 0);
        final position = active ? player.position : Duration.zero;
        final value = total.inMilliseconds > 0
            ? (position.inMilliseconds / total.inMilliseconds)
                .clamp(0.0, 1.0)
                .toDouble()
            : 0.0;
        return SizedBox(
          width: 210,
          child: Row(
            children: [
              IconButton(
                key: ValueKey('voice-play-$messageId'),
                tooltip: playing ? 'Pause' : 'Play',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  playing ? Icons.pause_circle_filled : Icons.play_circle_fill,
                  size: 38,
                  color: color,
                ),
                onPressed: () => _tap(context),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 4,
                        color: color,
                        backgroundColor: color.withValues(alpha: 0.25),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatVoiceTime(active ? position : total),
                      key: ValueKey('voice-time-$messageId'),
                      style: TextStyle(color: color, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Replaces the message box while a voice note is being recorded.
class RecordingBar extends StatelessWidget {
  const RecordingBar({
    super.key,
    required this.seconds,
    required this.onCancel,
    required this.onSend,
  });

  final int seconds;
  final VoidCallback onCancel;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final left = MediaRef.maxVoiceSeconds - seconds;
    return Row(
      children: [
        IconButton(
          key: const ValueKey('record-cancel'),
          tooltip: 'Throw away',
          icon: Icon(Icons.delete_outline, color: AppColors.danger),
          onPressed: onCancel,
        ),
        const _BlinkingDot(),
        const SizedBox(width: 8),
        Text(
          formatVoiceTime(Duration(seconds: seconds)),
          key: const ValueKey('record-time'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            left <= 10 ? 'Stops in $left s' : 'Recording...',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.muted),
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: brandGradient,
          ),
          child: IconButton(
            key: const ValueKey('record-send'),
            tooltip: 'Send voice note',
            icon: const Icon(Icons.send, color: Colors.white),
            onPressed: onSend,
          ),
        ),
      ],
    );
  }
}

class _BlinkingDot extends StatefulWidget {
  const _BlinkingDot();

  @override
  State<_BlinkingDot> createState() => _BlinkingDotState();
}

class _BlinkingDotState extends State<_BlinkingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  bool _checked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checked) return;
    _checked = true;
    if (!Motion.off(context)) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.25).animate(_c),
      child: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: AppColors.danger,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

/// The "+" menu: gallery or camera. Returns null when closed.
Future<ImageOrigin?> showAttachSheet(BuildContext context) {
  return showModalBottomSheet<ImageOrigin>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const ValueKey('attach-gallery'),
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Photo from gallery'),
            onTap: () => Navigator.of(context).pop(ImageOrigin.gallery),
          ),
          ListTile(
            key: const ValueKey('attach-camera'),
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Take a photo'),
            onTap: () => Navigator.of(context).pop(ImageOrigin.camera),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
            child: Text(
              'Pictures are scrambled on your phone before they are '
              'uploaded. Only you and your friend can open them.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Shows the chosen picture with an optional caption. Returns the caption
/// (maybe empty) when the person taps Send, or null when they cancel.
Future<String?> showImageCaptionDialog(
  BuildContext context,
  PickedImage image,
) {
  // Not disposed on purpose: the dialog is still drawn while it fades out.
  final caption = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Send this photo?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: Image.memory(
                  image.bytes,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stack) => const SizedBox(
                    height: 80,
                    child: Center(child: Icon(Icons.image_outlined)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('media-caption'),
              controller: caption,
              maxLength: 300,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Add a caption'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('media-send'),
          onPressed: () => Navigator.of(context).pop(caption.text.trim()),
          child: const Text('Send'),
        ),
      ],
    ),
  );
}
