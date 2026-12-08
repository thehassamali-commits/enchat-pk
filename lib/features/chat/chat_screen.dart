import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/chat/chat_eraser.dart';
import '../../core/chat/chat_repository.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/models/chat_message.dart';
import '../../core/models/conversation.dart';
import '../../core/models/message_payload.dart';
import '../../core/models/message_rules.dart';
import '../../core/ui_state.dart';
import '../../shared/state_views.dart';
import '../../shared/widgets/user_avatar.dart';
import '../protection/protection_settings.dart';
import 'emoji_panel.dart';
import 'message_bubble.dart';

/// Screen 6: one chat. Owner: Abdullah.
///
/// The chat to show comes from the Chats list through the router
/// (`context.push('/chat', extra: chat)`). Tests pass it in directly.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    this.conversation,
    this.pollInterval = const Duration(seconds: 5),
  });

  final Conversation? conversation;

  /// How often new messages are fetched while the chat is open.
  final Duration pollInterval;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _messages = <ChatMessage>[];

  UiState<List<ChatMessage>> _state = const UiLoading();
  MessageRules _rules = const MessageRules();
  Conversation? _chat;
  bool _started = false;
  bool _sending = false;
  Timer? _poll;

  /// Messages picked with a long press (select mode when not empty).
  final Set<String> _selected = {};

  /// The message the person is answering, shown above the box.
  ReplyRef? _replyTo;
  String _replyWho = '';

  bool _showEmoji = false;

  /// Texts the person opened in THIS visit. They live only in memory: leaving
  /// the chat forgets them, and opening again costs another open (the server
  /// counts every open).
  final Map<String, String> _opened = {};
  String? _openingId;

  /// The friend's key changed: sending and reading are blocked until the
  /// person compares the safety code.
  bool _keyChanged = false;

  /// Goes up each time WE change the list, so a slow background fetch that
  /// started earlier cannot overwrite our newer list.
  int _version = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _focus.addListener(() {
      if (_focus.hasFocus && _showEmoji) setState(() => _showEmoji = false);
    });
    _chat = widget.conversation ?? _fromRouter();
    if (_chat != null) {
      _load();
      _poll = Timer.periodic(widget.pollInterval, (_) => _refreshQuietly());
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Conversation? _fromRouter() {
    try {
      final extra = GoRouterState.of(context).extra;
      return extra is Conversation ? extra : null;
    } catch (_) {
      // No router above this screen (for example in a test).
      return null;
    }
  }

  UiState<List<ChatMessage>> _stateFor() =>
      _messages.isEmpty ? const UiEmpty() : UiContent(List.of(_messages));

  Future<void> _load() async {
    final chat = _chat;
    if (chat == null) return;
    final repo = context.read<ChatRepository>();
    if (_state is! UiLoading) setState(() => _state = const UiLoading());
    try {
      final list = await repo.messages(chat.id);
      if (!mounted) return;
      setState(() {
        _keyChanged = false;
        _messages
          ..clear()
          ..addAll(list);
        _state = _stateFor();
      });
    } on KeyChangedFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _keyChanged = true;
        _state = UiError(e.message);
      });
    } on ChatFailure catch (e) {
      if (!mounted) return;
      setState(() => _state = UiError(e.message));
    }
  }

  /// Fetches new messages without a spinner. Errors are ignored here: the
  /// chat keeps showing what it has, and the next try may work.
  Future<void> _refreshQuietly() async {
    final chat = _chat;
    if (chat == null || _sending || _state is UiLoading) return;
    final repo = context.read<ChatRepository>();
    final startedAt = _version;
    try {
      final list = await repo.messages(chat.id);
      if (!mounted || _sending || startedAt != _version) return;
      if (_signature(list) == _signature(_messages)) return;
      setState(() {
        _version++;
        _messages
          ..clear()
          ..addAll(list);
        _state = _stateFor();
      });
    } on ChatFailure {
      // Keep what we already show.
    }
  }

  /// Changes whenever a message is added, opened or erased.
  String _signature(List<ChatMessage> list) => [
        for (final m in list) '${m.id}:${m.gone}:${m.openCount}:${m.needsOpen}',
      ].join(',');

  /// Asks before opening, because every open is counted by the server.
  Future<void> _open(ChatMessage message) async {
    if (_openingId != null) return;
    final left = message.opensLeft;
    final detail = message.rules.disappearAfterReading
        ? 'It disappears for both of you after you read it.'
        : 'It can be opened $left more time${left == 1 ? '' : 's'}. '
            'Every open is counted.';
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Open this message?'),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            key: const ValueKey('confirm-open'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Open'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;

    final repo = context.read<ChatRepository>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _openingId = message.id);
    try {
      final text = await repo.open(message);
      if (!mounted) return;
      setState(() {
        _opened[message.id] = text;
        _openingId = null;
      });
      await _refreshQuietly();
    } on ChatFailure catch (e) {
      if (!mounted) return;
      setState(() => _openingId = null);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      await _refreshQuietly();
    }
  }

  /// What the bubble should show: the text opened in this visit, if any.
  ChatMessage _shown(ChatMessage m) {
    final text = _opened[m.id];
    if (text == null) return m;
    return m.copyWith(text: text, needsOpen: false, gone: false);
  }

  Future<void> _send() async {
    final chat = _chat;
    final text = _input.text.trim();
    if (chat == null || text.isEmpty || _sending) return;
    final repo = context.read<ChatRepository>();
    final messenger = ScaffoldMessenger.of(context);
    final rules = _rules;
    final reply = _replyTo;
    setState(() => _sending = true);
    try {
      final sent = await repo.send(
        chat.id,
        MessagePayload.encode(text, reply),
        rules,
      );
      if (!mounted) return;
      setState(() {
        _version++;
        _messages.add(sent);
        _state = _stateFor();
        _input.clear();
        _rules = const MessageRules(); // rules are for ONE message only
        _replyTo = null;
        _sending = false;
      });
    } on KeyChangedFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _keyChanged = true;
      });
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } on ChatFailure catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }


  bool _canAct(ChatMessage m) =>
      !m.deleted && !m.gone && !m.needsOpen && !m.isLockedFor(DateTime.now());

  void _startReply(ChatMessage m) {
    if (!_canAct(m)) return;
    setState(() {
      _selected.clear();
      _replyWho = m.fromMe ? 'You' : '@${_chat?.handle ?? ''}';
      _replyTo = ReplyRef(
        id: m.id,
        snippet: ReplyRef.shorten(_shown(m).shownText),
        byAuthor: m.fromMe,
      );
      _showEmoji = false;
    });
    _focus.requestFocus();
  }

  void _toggleSelect(ChatMessage m) {
    setState(() {
      if (!_selected.remove(m.id)) _selected.add(m.id);
    });
  }

  List<ChatMessage> _pickedMessages() =>
      [for (final m in _messages) if (_selected.contains(m.id)) m];

  Future<void> _copySelected() async {
    final texts = [
      for (final m in _pickedMessages())
        if (_canAct(m)) _shown(m).shownText,
    ];
    if (texts.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: texts.join('\n')));
    if (!mounted) return;
    setState(_selected.clear);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Copied')));
  }

  /// Asks how to delete the picked messages, then does it.
  Future<void> _deleteSelected() async {
    final chat = _chat;
    final Object repo = context.read<ChatRepository>();
    if (chat == null || repo is! ChatEraser || _selected.isEmpty) return;
    final picked = _pickedMessages();
    final everyone = picked.isNotEmpty &&
        picked.every((m) => m.fromMe && !m.deleted && !m.gone);
    final count = _selected.length;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                count == 1 ? 'Delete this message?' : 'Delete $count messages?',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ListTile(
              key: const ValueKey('delete-for-me'),
              leading: const Icon(Icons.person_outline),
              title: const Text('Delete for me'),
              subtitle: const Text('Your friend still has it.'),
              onTap: () => Navigator.of(context).pop('me'),
            ),
            if (everyone)
              ListTile(
                key: const ValueKey('delete-for-everyone'),
                leading: Icon(Icons.delete_outline, color: AppColors.danger),
                title: Text(
                  'Delete for everyone',
                  style: TextStyle(color: AppColors.danger),
                ),
                subtitle: const Text('It disappears for both of you.'),
                onTap: () => Navigator.of(context).pop('all'),
              ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    final ids = _selected.toList();
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (choice == 'all') {
        await repo.deleteForEveryone(chat.id, ids);
      } else {
        await repo.deleteForMe(chat.id, ids);
      }
      if (!mounted) return;
      setState(() {
        _selected.clear();
        _version++;
      });
      await _load();
    } on ChatFailure catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  /// Hides the whole chat for me, after one question.
  Future<void> _clearChat() async {
    final chat = _chat;
    final Object repo = context.read<ChatRepository>();
    if (chat == null || repo is! ChatEraser) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear this chat?'),
        content: const Text(
          'All messages disappear from this phone. '
          'Your friend keeps their copy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('confirm-clear'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear chat'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await repo.clearChat(chat.id);
      if (!mounted) return;
      setState(() {
        _selected.clear();
        _version++;
      });
      await _load();
    } on ChatFailure catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _insertEmoji(String emoji) {
    final v = _input.value;
    final sel = v.selection;
    final start = sel.isValid ? sel.start : v.text.length;
    final end = sel.isValid ? sel.end : v.text.length;
    final text = v.text.replaceRange(start, end, emoji);
    _input.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
  }

  void _emojiBackspace() {
    final v = _input.value;
    if (v.text.isEmpty) return;
    final sel = v.selection;
    final end = sel.isValid ? sel.start : v.text.length;
    if (end <= 0) return;
    final runes = v.text.substring(0, end).runes.toList();
    // An emoji can end with an invisible mark: remove it with the emoji.
    while (runes.isNotEmpty && (runes.last == 0xFE0F || runes.last == 0x200D)) {
      runes.removeLast();
    }
    if (runes.isNotEmpty) runes.removeLast();
    final cut = String.fromCharCodes(runes);
    _input.value = TextEditingValue(
      text: cut + v.text.substring(end),
      selection: TextSelection.collapsed(offset: cut.length),
    );
  }

  void _toggleEmoji() {
    if (_showEmoji) {
      setState(() => _showEmoji = false);
      _focus.requestFocus();
    } else {
      _focus.unfocus();
      setState(() => _showEmoji = true);
    }
  }

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final that = DateTime(d.year, d.month, d.day);
    final diff = today.difference(that).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return formatWhen(DateTime(d.year, d.month, d.day)).split(',').first;
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Opens the Safety code screen. When the person comes back, try again:
  /// they may have accepted a changed key.
  Future<void> _openSafety(Conversation chat) async {
    await context.push('/safety', extra: chat);
    if (!mounted) return;
    await _load();
  }

  Future<void> _editRules() async {
    final result = await context.push<MessageRules>('/rules', extra: _rules);
    if (!mounted || result == null) return;
    setState(() => _rules = result);
  }

  @override
  Widget build(BuildContext context) {
    final chat = _chat;
    if (chat == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: const EmptyView(
          title: 'Chat not found',
          message: 'Go back and choose a chat from the list.',
          icon: Icons.chat_bubble_outline,
        ),
      );
    }

    final privateKeyboard = context
        .watch<ProtectionSettings>()
        .isOn(ProtectionSwitch.privateKeyboard);
    final Object repoObject = context.read<ChatRepository>();
    final canErase = repoObject is ChatEraser;
    final selecting = _selected.isNotEmpty;

    return PopScope(
      canPop: !selecting && !_showEmoji,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        setState(() {
          _selected.clear();
          _showEmoji = false;
        });
      },
      child: Scaffold(
        backgroundColor: AppColors.chatBg,
        appBar: selecting ? _selectionBar(canErase) : _normalBar(chat, canErase),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: _keyChanged
                    ? _KeyChangedView(
                        message: _state is UiError<List<ChatMessage>>
                            ? (_state as UiError<List<ChatMessage>>).message
                            : const KeyChangedFailure().message,
                        onCompare: () => _openSafety(chat),
                      )
                    : UiStateView<List<ChatMessage>>(
                        state: _state,
                        onRetry: _load,
                        empty: const _FirstHints(),
                        builder: (context, list) => ListView.builder(
                          reverse: true,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: list.length,
                          itemBuilder: (context, index) {
                            final at = list.length - 1 - index;
                            final message = _shown(list[at]);
                            final older = at > 0 ? list[at - 1] : null;
                            final newDay = older == null ||
                                !_sameDay(older.sentAt, message.sentAt);
                            final bubble = MessageBubble(
                              message: message,
                              handle: chat.handle,
                              opening: _openingId == message.id,
                              selected: _selected.contains(message.id),
                              onOpen: message.needsOpen
                                  ? () => _open(message)
                                  : null,
                              onTap: selecting
                                  ? () => _toggleSelect(message)
                                  : null,
                              onLongPress: () => _toggleSelect(message),
                              onSwipeReply: selecting || !_canAct(message)
                                  ? null
                                  : () => _startReply(message),
                            );
                            if (!newDay) return bubble;
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _DayChip(label: _dayLabel(message.sentAt)),
                                bubble,
                              ],
                            );
                          },
                        ),
                      ),
              ),
              if (_replyTo != null) _replyStrip(),
              if (!_rules.isDefault) _rulesStrip(),
              _composer(privateKeyboard),
              if (_showEmoji)
                EmojiPanel(
                  onPick: _insertEmoji,
                  onBackspace: _emojiBackspace,
                ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _normalBar(Conversation chat, bool canErase) {
    return AppBar(
      title: Row(
        children: [
          UserAvatar(
            handle: chat.handle,
            imageUrl: chat.avatarUrl,
            radius: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '@${chat.handle}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Row(
                  children: [
                    Icon(Icons.lock_outline, size: 12, color: AppColors.muted),
                    const SizedBox(width: 4),
                    // Honest label: only the real (Supabase) mode is encrypted.
                    Flexible(
                      child: Text(
                        AppConfig.useSupabase
                            ? 'End-to-end encrypted'
                            : 'Demo chat. Not encrypted.',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Safety code',
          icon: const Icon(Icons.verified_user_outlined),
          onPressed: () => _openSafety(chat),
        ),
        if (canErase)
          PopupMenuButton<String>(
            key: const ValueKey('chat-menu'),
            tooltip: 'More',
            onSelected: (value) {
              if (value == 'select' && _messages.isNotEmpty) {
                setState(() => _selected.add(_messages.last.id));
              } else if (value == 'clear') {
                _clearChat();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'select',
                child: ListTile(
                  leading: Icon(Icons.check_circle_outline),
                  title: Text('Select messages'),
                ),
              ),
              PopupMenuItem(
                value: 'clear',
                child: ListTile(
                  leading: Icon(Icons.delete_sweep_outlined),
                  title: Text('Clear chat'),
                ),
              ),
            ],
          ),
      ],
    );
  }

  PreferredSizeWidget _selectionBar(bool canErase) {
    final picked = _pickedMessages();
    final canReply = picked.length == 1 && _canAct(picked.first);
    return AppBar(
      leading: IconButton(
        key: const ValueKey('select-cancel'),
        tooltip: 'Cancel selection',
        icon: const Icon(Icons.close),
        onPressed: () => setState(_selected.clear),
      ),
      title: Text('${_selected.length} selected'),
      actions: [
        if (canReply)
          IconButton(
            key: const ValueKey('select-reply'),
            tooltip: 'Reply',
            icon: const Icon(Icons.reply),
            onPressed: () => _startReply(picked.first),
          ),
        IconButton(
          key: const ValueKey('select-copy'),
          tooltip: 'Copy',
          icon: const Icon(Icons.copy_outlined),
          onPressed: _copySelected,
        ),
        IconButton(
          key: const ValueKey('select-all'),
          tooltip: 'Select all',
          icon: const Icon(Icons.select_all),
          onPressed: () => setState(() {
            _selected
              ..clear()
              ..addAll(_messages.map((m) => m.id));
          }),
        ),
        if (canErase)
          IconButton(
            key: const ValueKey('select-delete'),
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: _deleteSelected,
          ),
      ],
    );
  }

  Widget _replyStrip() {
    final reply = _replyTo!;
    return Material(
      key: const ValueKey('reply-strip'),
      color: AppColors.surface,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(10),
          border: Border(left: BorderSide(color: AppColors.primary, width: 4)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Replying to $_replyWho',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    reply.snippet,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.text, fontSize: 13),
                  ),
                ],
              ),
            ),
            IconButton(
              key: const ValueKey('reply-cancel'),
              tooltip: 'Cancel reply',
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => setState(() => _replyTo = null),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rulesStrip() {
    return Material(
      key: const ValueKey('rules-strip'),
      color: AppColors.primarySoft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            Icon(Icons.tune, size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _rules.labels.join(' · '),
                style: TextStyle(fontSize: 13, color: AppColors.primary),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _rules = const MessageRules()),
              child: const Text('Clear'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _composer(bool privateKeyboard) {
    return Material(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              key: const ValueKey('emoji-button'),
              tooltip: _showEmoji ? 'Keyboard' : 'Emojis',
              icon: Icon(
                _showEmoji
                    ? Icons.keyboard_outlined
                    : Icons.emoji_emotions_outlined,
                color: AppColors.muted,
              ),
              onPressed: _toggleEmoji,
            ),
            Expanded(
              child: TextField(
                key: const ValueKey('message-field'),
                controller: _input,
                focusNode: _focus,
                minLines: 1,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                // "Private keyboard" switch: the keyboard must not learn what
                // is typed (SEC-13).
                autocorrect: !privateKeyboard,
                enableSuggestions: !privateKeyboard,
                enableIMEPersonalizedLearning: !privateKeyboard,
                decoration: InputDecoration(
                  hintText: 'Message',
                  filled: true,
                  fillColor: AppColors.bg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  suffixIcon: IconButton(
                    key: const ValueKey('rules-button'),
                    tooltip: 'Message rules',
                    icon: Icon(
                      Icons.tune,
                      color: _rules.isDefault
                          ? AppColors.muted
                          : AppColors.primary,
                    ),
                    onPressed: _editRules,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _input,
              builder: (context, value, child) => IconButton.filled(
                key: const ValueKey('send-button'),
                tooltip: 'Send',
                icon: const Icon(Icons.send),
                onPressed:
                    (value.text.trim().isEmpty || _sending) ? null : _send,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The small "Today" / "Yesterday" label between days.
class _DayChip extends StatelessWidget {
  const _DayChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ),
    );
  }
}

/// Shown in an empty chat. It explains the buttons in plain words, so a new
/// person does not have to guess (no popups).
class _FirstHints extends StatelessWidget {
  const _FirstHints();

  @override
  Widget build(BuildContext context) {
    Widget row(IconData icon, String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(text, style: TextStyle(color: AppColors.text)),
              ),
            ],
          ),
        );
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Icon(Icons.lock_outline, size: 44, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'Say hello',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 16),
            row(Icons.tune, 'The tune button sets rules for ONE message: '
                'disappear after reading, open limit, or sealed until a time.'),
            row(Icons.emoji_emotions_outlined, 'The smiley opens emojis.'),
            row(Icons.swipe_right_alt, 'Swipe a message to the right to reply.'),
            row(Icons.touch_app_outlined,
                'Press and hold a message to select, copy or delete it.'),
            row(Icons.verified_user_outlined,
                'The shield checks that nobody is listening in.'),
          ],
        ),
      ),
    );
  }
}

/// Shown instead of the chat when the friend's key changed.
class _KeyChangedView extends StatelessWidget {
  const _KeyChangedView({required this.message, required this.onCompare});

  final String message;
  final VoidCallback onCompare;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.gpp_maybe_outlined, size: 56, color: AppColors.danger),
            const SizedBox(height: 16),
            Text(
              message,
              key: const ValueKey('key-changed'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onCompare,
              child: const Text('Compare safety code'),
            ),
          ],
        ),
      ),
    );
  }
}
