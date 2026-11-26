import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../core/models/chat_message.dart';

/// One message in the chat. My messages are blue on the right, the other
/// person's are white on the left. A sealed message from the other person
/// shows a lock instead of its text. Owner: Abdullah.
class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.message, this.now});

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
    ].join(' · ');

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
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
              if (locked) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline, size: 18, color: textColor),
                    const SizedBox(width: 6),
                    Text(
                      'Sealed message',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                if (sealed != null)
                  Text(
                    'Opens ${formatWhen(sealed)}',
                    style: TextStyle(color: captionColor, fontSize: 13),
                  ),
              ] else
                Text(
                  message.text,
                  style: TextStyle(color: textColor, fontSize: 16, height: 1.3),
                ),
              const SizedBox(height: 4),
              Text(
                caption,
                style: TextStyle(color: captionColor, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
