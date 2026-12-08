import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// A simple emoji keyboard that opens under the message box. It has no
/// outside library: just a few tabs of ready-made emojis.
class EmojiPanel extends StatefulWidget {
  const EmojiPanel({super.key, required this.onPick, this.onBackspace});

  /// Called with the emoji the person tapped.
  final ValueChanged<String> onPick;

  /// Called when the person taps the delete key.
  final VoidCallback? onBackspace;

  static const Map<String, List<String>> groups = {
    'Smileys': [
      '😀', '😃', '😄', '😁', '😆', '😅', '😂', '🤣', '🙂', '😉', '😊', '😇',
      '🥰', '😍', '🤩', '😘', '😋', '😛', '😜', '🤪', '🤗', '🤔', '🤐', '😐',
      '😑', '😶', '🙄', '😏', '😴', '😌', '😔', '😪', '🤤', '😷', '🤒', '🤕',
      '🥵', '🥶', '😵', '🤯', '🥳', '😎', '🤓', '😕', '😟', '🙁', '😮', '😲',
      '😳', '🥺', '😢', '😭', '😱', '😖', '😞', '😓', '😩', '😫', '😤', '😡',
      '😠', '🤬', '💀', '👻', '🤡', '😈',
    ],
    'People': [
      '👍', '👎', '👌', '✌️', '🤞', '🤟', '🤘', '🤙', '👈', '👉', '👆', '👇',
      '☝️', '✋', '🤚', '🖐️', '🖖', '👋', '🤝', '🙏', '👏', '🙌', '👐', '🤲',
      '💪', '🦾', '✍️', '💅', '🤳', '👀', '👁️', '👅', '👄', '🧠', '👶', '🧒',
      '👦', '👧', '🧑', '👨', '👩', '🧓', '👴', '👵', '🙋', '🤷', '🤦', '💁',
    ],
    'Hearts': [
      '❤️', '🧡', '💛', '💚', '💙', '💜', '🖤', '🤍', '🤎', '💔', '❣️', '💕',
      '💞', '💓', '💗', '💖', '💘', '💝', '💟', '💯', '✨', '🔥', '⭐', '🌟',
      '🎉', '🎊', '🎁', '🎂', '🥳', '🏆', '🥇', '🎈',
    ],
    'Nature': [
      '🐶', '🐱', '🐭', '🐹', '🐰', '🦊', '🐻', '🐼', '🐨', '🐯', '🦁', '🐮',
      '🐷', '🐸', '🐵', '🐔', '🐧', '🐦', '🦅', '🦋', '🐝', '🐢', '🐍', '🐬',
      '🌹', '🌸', '🌼', '🌻', '🌴', '🌳', '🍀', '🌙', '☀️', '⛅', '🌧️', '❄️',
      '🌈', '⚡', '🌊', '🔥',
    ],
    'Food': [
      '🍎', '🍌', '🍉', '🍇', '🍓', '🍒', '🍑', '🥭', '🍍', '🥥', '🥝', '🍅',
      '🥑', '🌶️', '🥕', '🌽', '🍞', '🧀', '🍳', '🥞', '🍔', '🍟', '🍕', '🌭',
      '🌮', '🌯', '🍗', '🍖', '🍚', '🍛', '🍜', '🍝', '🍣', '🍰', '🍫', '🍪',
      '🍩', '🍦', '☕', '🍵', '🥤', '🍹',
    ],
    'Things': [
      '📱', '💻', '⌨️', '🖥️', '📷', '🎧', '🎮', '📚', '📖', '✏️', '📝', '📌',
      '📎', '🔒', '🔓', '🔑', '🛡️', '⚙️', '💡', '🔋', '⏰', '⌛', '✅', '❌',
      '❗', '❓', '⚠️', '🚫', '🚗', '✈️', '🏠', '🏫', '⚽', '🏏', '🎵', '🎬',
    ],
  };

  @override
  State<EmojiPanel> createState() => _EmojiPanelState();
}

class _EmojiPanelState extends State<EmojiPanel> {
  late String _group = EmojiPanel.groups.keys.first;

  @override
  Widget build(BuildContext context) {
    final items = EmojiPanel.groups[_group]!;
    return Container(
      key: const ValueKey('emoji-panel'),
      height: 260,
      color: AppColors.surface,
      child: Column(
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Expanded(
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: [
                      for (final name in EmojiPanel.groups.keys)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: ChoiceChip(
                            key: ValueKey('emoji-tab-$name'),
                            label: Text(name),
                            selected: _group == name,
                            onSelected: (_) => setState(() => _group = name),
                          ),
                        ),
                    ],
                  ),
                ),
                if (widget.onBackspace != null)
                  IconButton(
                    key: const ValueKey('emoji-backspace'),
                    tooltip: 'Delete last letter',
                    icon: const Icon(Icons.backspace_outlined),
                    onPressed: widget.onBackspace,
                  ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 48,
              ),
              itemCount: items.length,
              itemBuilder: (context, i) => InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => widget.onPick(items[i]),
                child: Center(
                  child: Text(items[i], style: const TextStyle(fontSize: 26)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
