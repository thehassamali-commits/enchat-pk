import 'package:material_ui/material_ui.dart';

import '../../app/glass.dart';
import '../../app/theme.dart';
import '../../core/format.dart';
import '../../core/media/device_media.dart';
import '../../core/media/media_ref.dart';
import '../../core/media/media_store.dart';
import '../../core/models/chat_message.dart';
import 'media_widgets.dart';

/// One message in the chat. My messages are blue on the right, the other
/// person's are on the left. A sealed message from the other person shows a
/// lock instead of its text. A message with an open limit (or that disappears
/// after reading) waits behind "Tap to open". A message the server erased
/// shows a short note.
///
/// New in 1.2: a quote of the message that is answered, a highlight when the
/// message is selected, and swipe-to-reply.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.handle = '',
    this.now,
    this.onOpen,
    this.opening = false,
    this.selected = false,
    this.onTap,
    this.onLongPress,
    this.onSwipeReply,
    this.mediaStore,
    this.voicePlayer,
  });

  final ChatMessage message;

  /// The friend's handle, used to name the author of a quote.
  final String handle;

  /// Only for tests: the clock used to decide if a message is still sealed.
  final DateTime? now;

  /// Called when the person taps a message that must be opened first.
  final VoidCallback? onOpen;

  /// True while the open request is running.
  final bool opening;

  /// The message is picked (the chat is in "select" mode).
  final bool selected;

  /// A tap while the chat is in select mode.
  final VoidCallback? onTap;

  /// A long press starts or extends the selection.
  final VoidCallback? onLongPress;

  /// A swipe to the right: reply to this message.
  final VoidCallback? onSwipeReply;

  /// Where pictures and voice notes are loaded from. Null: they are shown
  /// as a short note (for example in screens that have no media support).
  final MediaStore? mediaStore;

  /// Plays voice notes (shared by the whole chat).
  final VoicePlayer? voicePlayer;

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
    if (message.deleted) {
      content = _note(
        Icons.block,
        mine ? 'You deleted this message' : 'This message was deleted',
        captionColor,
        italic: true,
      );
    } else if (message.gone) {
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
      final payload = message.payload;
      final reply = payload.reply;
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (reply != null) _quote(reply.byAuthor == mine, reply.snippet, mine),
          if (payload.media != null)
            _attachment(payload.media!, textColor, captionColor),
          if (payload.text.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: payload.media != null ? 6 : 0),
              child: Text(
                payload.text,
                style: TextStyle(color: textColor, fontSize: 16, height: 1.3),
              ),
            ),
        ],
      );
    }

    final canOpen = message.needsOpen && !message.gone && !opening;
    final tap = onTap ?? (canOpen ? onOpen : null);

    final bubbleRadius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(mine ? 18 : 4),
      bottomRight: Radius.circular(mine ? 4 : 18),
    );
    final bubble = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.78,
      ),
      child: Container(
        key: ValueKey('bubble-${message.id}'),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        // Sent: brand gradient. Received: see-through glass (no blur, so a
        // long chat scrolls smoothly).
        decoration: mine
            ? BoxDecoration(
                gradient: brandGradient,
                borderRadius: bubbleRadius,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              )
            : glassDecoration(
                context,
                borderRadius: bubbleRadius,
                shadow: false,
              ),
        // IntrinsicWidth makes the box only as wide as its words (like
        // WhatsApp), up to the maximum width set above.
        child: IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(alignment: Alignment.centerLeft, child: content),
              const SizedBox(height: 3),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  caption,
                  style: TextStyle(color: captionColor, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: tap,
      onLongPress: onLongPress,
      onHorizontalDragEnd: onSwipeReply == null
          ? null
          : (details) {
              if ((details.primaryVelocity ?? 0) > 250) onSwipeReply!();
            },
      child: Container(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.18)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 12),
        child: Align(
          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
          child: bubble,
        ),
      ),
    );
  }

  /// A picture or a voice note.
  Widget _attachment(MediaRef ref, Color textColor, Color captionColor) {
    final store = mediaStore;
    if (store == null) {
      return _note(
        Icons.attachment,
        ref.kind == MediaKind.image ? 'Photo' : 'Voice note',
        captionColor,
        italic: true,
      );
    }
    if (ref.kind == MediaKind.image) {
      return MediaImageView(
        key: ValueKey('media-${message.id}'),
        media: ref,
        store: store,
      );
    }
    final player = voicePlayer;
    if (player == null) {
      return _note(Icons.mic_none, 'Voice note', captionColor, italic: true);
    }
    return VoiceNoteView(
      key: ValueKey('media-${message.id}'),
      messageId: message.id,
      media: ref,
      store: store,
      player: player,
      color: message.fromMe ? Colors.white : AppColors.primary,
    );
  }

  /// The small box with the words of the message that is answered.
  Widget _quote(bool quotedIsMine, String snippet, bool inMine) {
    final who = quotedIsMine ? 'You' : '@$handle';
    final bar = inMine ? Colors.white70 : AppColors.primary;
    return Container(
      key: const ValueKey('reply-quote'),
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      decoration: BoxDecoration(
        color: inMine
            ? Colors.white.withValues(alpha: 0.16)
            : AppColors.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: bar, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            who,
            style: TextStyle(
              color: bar,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            snippet,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: inMine ? Colors.white : AppColors.text,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _note(IconData icon, String label, Color color, {bool italic = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: italic ? FontWeight.w400 : FontWeight.w600,
              fontStyle: italic ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ),
      ],
    );
  }
}
