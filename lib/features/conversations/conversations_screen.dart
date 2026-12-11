import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/chat/chat_repository.dart';
import '../../core/format.dart';
import '../../core/models/conversation.dart';
import '../../core/safe_read.dart';
import '../../core/social/social_repository.dart';
import '../../core/ui_state.dart';
import '../../shared/state_views.dart';
import '../../shared/widgets/user_avatar.dart';
import '../protection/protection_settings.dart';
import '../../app/glass.dart';
import '../../app/motion.dart';

/// Screen 4: the Chats list. Owner: Abdullah.
class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({
    super.key,
    this.pollInterval = const Duration(seconds: 8),
  });

  /// How often the list refreshes by itself (new chats, new messages).
  final Duration pollInterval;

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  UiState<List<Conversation>> _state = const UiLoading();
  Timer? _poll;
  final _searchText = TextEditingController();
  bool _searching = false;
  bool _onlyUnread = false;

  /// Friend requests waiting for my answer (shown on the bell).
  int _requestCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(
      widget.pollInterval,
      (_) => _load(showSpinner: false, quiet: true),
    );
  }

  @override
  void dispose() {
    _poll?.cancel();
    _searchText.dispose();
    super.dispose();
  }

  /// Asks the repository for the chats and picks the right state to show.
  Future<void> _load({bool showSpinner = true, bool quiet = false}) async {
    final repo = context.read<ChatRepository>();
    if (showSpinner && _state is! UiLoading) {
      setState(() => _state = const UiLoading());
    }
    try {
      final chats = await repo.conversations();
      if (!mounted) return;
      setState(() {
        _state = chats.isEmpty ? const UiEmpty() : UiContent(chats);
      });
    } on ChatFailure catch (e) {
      // A quiet (automatic) refresh keeps the old list instead of an error.
      if (!mounted || quiet) return;
      setState(() => _state = UiError(e.message));
    }
    await _loadRequestCount();
  }

  /// How many friend requests wait for me. Errors are ignored: the bell just
  /// keeps its old number.
  Future<void> _loadRequestCount() async {
    final social = maybeRead<SocialRepository>(context);
    if (social == null) return;
    try {
      final list = await social.requests();
      if (!mounted) return;
      final n = list.where((r) => r.incoming).length;
      if (n != _requestCount) setState(() => _requestCount = n);
    } on SocialFailure {
      // Keep the old number.
    }
  }

  Future<void> _openRequests() async {
    await context.push('/requests');
    if (!mounted) return;
    await _load(showSpinner: false);
  }

  List<Conversation> _filtered(List<Conversation> all) {
    final query = _searchText.text.trim().toLowerCase();
    return [
      for (final c in all)
        if ((!_onlyUnread || c.unread > 0) &&
            (query.isEmpty ||
                c.handle.toLowerCase().contains(query) ||
                c.lastMessage.toLowerCase().contains(query)))
          c,
    ];
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) _searchText.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final social = maybeRead<SocialRepository>(context);
    final meetOnly = maybeWatch<ProtectionSettings>(context)
            ?.isOn(ProtectionSwitch.meetToConnectOnly) ??
        false;
    final canFind = social != null && !meetOnly;

    return GlassScaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                key: const ValueKey('chat-search'),
                controller: _searchText,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search chats',
                  border: InputBorder.none,
                ),
              )
            : const Text(
                'Enchat',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
        actions: [
          if (canFind)
            IconButton(
              key: const ValueKey('requests-button'),
              tooltip: 'Friend requests',
              icon: Badge(
                isLabelVisible: _requestCount > 0,
                label: Text('$_requestCount'),
                child: const Icon(Icons.notifications_none),
              ),
              onPressed: _openRequests,
            ),
          IconButton(
            tooltip: _searching ? 'Close search' : 'Search your chats',
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: _toggleSearch,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('new-chat'),
        tooltip: canFind ? 'Find a friend' : 'Connect with a friend',
        onPressed: () => canFind ? context.push('/find') : context.go('/connect'),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('New chat'),
      ),
      body: UiStateView<List<Conversation>>(
        state: _state,
        onRetry: _load,
        empty: const EmptyView(
          title: 'No chats yet',
          message: 'Tap "New chat" to find a friend.',
          icon: Icons.chat_bubble_outline,
        ),
        builder: (context, chats) {
          final shown = _filtered(chats);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: !_onlyUnread,
                      onSelected: (_) => setState(() => _onlyUnread = false),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Unread'),
                      selected: _onlyUnread,
                      onSelected: (_) => setState(() => _onlyUnread = true),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: shown.isEmpty
                    ? const EmptyView(
                        title: 'Nothing found',
                        message: 'Try another search.',
                        icon: Icons.search_off,
                      )
                    : RefreshIndicator(
                        onRefresh: () => _load(showSpinner: false),
                        // Lazy list: only the rows on screen are built.
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                          itemCount: shown.length,
                          addAutomaticKeepAlives: false,
                          itemBuilder: (context, index) => FadeSlideIn(
                            index: index,
                            child: RepaintBoundary(
                              child: _ConversationTile(chat: shown[index]),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.chat});

  final Conversation chat;

  @override
  Widget build(BuildContext context) {
    final unread = chat.unread > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Pressable(
        child: DecoratedBox(
          decoration: glassDecoration(context, radius: 20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
                key: ValueKey('chat-${chat.id}'),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                onTap: () => context.push('/chat', extra: chat),
                leading: _AvatarRing(chat: chat, highlight: unread),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        '@${chat.handle}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (chat.verified) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.verified_user,
                        size: 16,
                        color: AppColors.success,
                        semanticLabel: 'Safety code verified',
                      ),
                    ],
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    chat.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: unread ? AppColors.text : AppColors.muted,
                      fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                trailing: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatClock(chat.lastActivity),
                      style: TextStyle(
                        fontSize: 12,
                        color: unread ? AppColors.primary : AppColors.muted,
                        fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    if (unread) ...[
                      const SizedBox(height: 6),
                      _UnreadBadge(count: chat.unread),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The picture of the friend inside a thin ring (gradient when unread).
class _AvatarRing extends StatelessWidget {
  const _AvatarRing({required this.chat, required this.highlight});

  final Conversation chat;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: highlight ? brandGradient : null,
        border: highlight ? null : Border.all(color: context.glassBorder),
      ),
      child: UserAvatar(
        handle: chat.handle,
        imageUrl: chat.avatarUrl,
        radius: 24,
      ),
    );
  }
}

/// The unread number. It pops in when it first appears.
class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final badge = Semantics(
      label: '$count unread',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          gradient: brandGradient,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$count',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
    if (Motion.off(context)) return badge;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, v, child) => Transform.scale(scale: v, child: child),
      child: badge,
    );
  }
}
