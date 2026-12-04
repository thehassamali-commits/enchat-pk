import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../core/models/chat_message.dart';

/// One message in the chat. My messages are blue on the right, the other
/// person's are white on the left. A sealed message from the other person
/// shows a lock instead of its text. A message with an open limit (or that
/// disappears after reading) waits behind "Tap to open". A message the server
/// erased shows a short note. Owner: Abdullah.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.now,
    this.onOpen,
    this.opening = false,
  });

  /// Called when the person taps a message that must be opened first.
  final VoidCallback? onOpen;

  /// True while the open request is running.
  final bool opening;

  final ChatMessage message;

  /// Only for tests: the clock used to decide if a message is still sealed.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final clock = now ?? DateTime.now();
    final locked = message.isLockedFor(clock);
    final mine = message.fromMe;
    final textColor = mine ? Colors.white : AppColors.text;
    final captionColor = mine ? Colors.white70 : AppColors.muted;
    final sealed = message.rules.sealedUntil;

    final caption = <String>[
      formatClock(message.sentAt),
      ...message.rules.labels,
      if (mine && message.openCount > 0)
        'opened ${message.openCount} time${message.openCount == 1 ? '' : 's'}',
    ].join(' · ');

    final Widget content;
    if (message.gone) {
      content = _note(
        Icons.visibility_off_outlined,
        mine ? 'Your message disappeared' : 'This message disappeared',
        textColor,
      );
    } else if (locked) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _note(Icons.lock_outline, 'Sealed message', textColor),
          if (sealed != null)
            Text(
              'Opens ${formatWhen(sealed)}',
              style: TextStyle(color: captionColor, fontSize: 13),
            ),
        ],
      );
    } else if (message.needsOpen) {
      final left = message.opensLeft;
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _note(
            Icons.touch_app_outlined,
            opening ? 'Opening...' : 'Tap to open',
            textColor,
          ),
          Text(
            message.rules.disappearAfterReading
                ? 'It disappears after you read it'
                : '$left open${left == 1 ? '' : 's'} left',
            style: TextStyle(color: captionColor, fontSize: 13),
          ),
        ],
      );
    } else {
      content = Text(
        message.text,
        style: TextStyle(color: textColor, fontSize: 16, height: 1.3),
      );
    }

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        child: GestureDetector(
          onTap: message.needsOpen && !message.gone && !opening ? onOpen : null,
          child: Container(
          key: ValueKey('bubble-${message.id}'),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: mine ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: mine ? null : Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              content,
              const SizedBox(height: 4),
              Text(
                caption,
                style: TextStyle(color: captionColor, fontSize: 12),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _note(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
