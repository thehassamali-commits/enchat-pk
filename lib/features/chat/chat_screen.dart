import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/chat/chat_repository.dart';
import '../../core/config.dart';
import '../../core/models/chat_message.dart';
import '../../core/models/conversation.dart';
import '../../core/models/message_rules.dart';
import '../../core/ui_state.dart';
import '../../shared/state_views.dart';
import '../protection/protection_settings.dart';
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
  final _messages = <ChatMessage>[];

  UiState<List<ChatMessage>> _state = const UiLoading();
  MessageRules _rules = const MessageRules();
  Conversation? _chat;
  bool _started = false;
  bool _sending = false;
  Timer? _poll;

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
    setState(() => _sending = true);
    try {
      final sent = await repo.send(chat.id, text, rules);
      if (!mounted) return;
      setState(() {
        _version++;
        _messages.add(sent);
        _state = _stateFor();
        _input.clear();
        _rules = const MessageRules(); // rules are for ONE message only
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

    return Scaffold(
      backgroundColor: AppColors.chatBg,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '@${chat.handle}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            Row(
              children: [
                const Icon(Icons.lock_outline, size: 12, color: AppColors.muted),
                const SizedBox(width: 4),
                // Honest label: only the real (Supabase) mode is encrypted.
                Flexible(
                  child: Text(
                    AppConfig.useSupabase
                        ? 'End-to-end encrypted'
                        : 'Demo chat. Not encrypted.',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Safety code',
            icon: const Icon(Icons.verified_user_outlined),
            onPressed: () => _openSafety(chat),
          ),
        ],
      ),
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
                empty: const EmptyView(
                  title: 'Say hello',
                  message: 'Send the first message. You can add rules to it.',
                  icon: Icons.lock_outline,
                ),
                builder: (context, list) => ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final message = _shown(list[list.length - 1 - index]);
                    return MessageBubble(
                      message: message,
                      opening: _openingId == message.id,
                      onOpen: message.needsOpen ? () => _open(message) : null,
                    );
                  },
                ),
              ),
            ),
            if (!_rules.isDefault) _rulesStrip(),
            _composer(privateKeyboard),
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
            const Icon(Icons.tune, size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _rules.labels.join(' · '),
                style: const TextStyle(fontSize: 13, color: AppColors.primary),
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
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              key: const ValueKey('rules-button'),
              tooltip: 'Message rules',
              icon: Icon(
                Icons.tune,
                color: _rules.isDefault ? AppColors.muted : AppColors.primary,
              ),
              onPressed: _editRules,
            ),
            Expanded(
              child: TextField(
                key: const ValueKey('message-field'),
                controller: _input,
                minLines: 1,
                maxLines: 4,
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
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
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
            const Icon(Icons.gpp_maybe_outlined, size: 56, color: AppColors.danger),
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
