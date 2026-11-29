import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/chat/chat_repository.dart';
import '../../core/format.dart';
import '../../core/models/conversation.dart';
import '../../core/ui_state.dart';
import '../../shared/state_views.dart';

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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        actions: [
          IconButton(
            tooltip: 'Meet someone new',
            icon: const Icon(Icons.person_add_alt_1_outlined),
            onPressed: () => context.go('/connect'),
          ),
        ],
      ),
      body: UiStateView<List<Conversation>>(
        state: _state,
        onRetry: _load,
        empty: const EmptyView(
          title: 'No chats yet',
          message: 'Meet someone in person to start. Open the Connect tab.',
          icon: Icons.chat_bubble_outline,
        ),
        builder: (context, chats) => RefreshIndicator(
          onRefresh: () => _load(showSpinner: false),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: chats.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) =>
                _ConversationTile(chat: chats[index]),
          ),
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.chat});

  final Conversation chat;

  @override
  Widget build(BuildContext context) {
    // A Card is a Material, so the tap ripple of the ListTile stays visible.
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ListTile(
        key: ValueKey('chat-${chat.id}'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        onTap: () => context.push('/chat', extra: chat),
        leading: CircleAvatar(
          backgroundColor: AppColors.primarySoft,
          foregroundColor: AppColors.primary,
          child: Text(chat.handle.substring(0, 1).toUpperCase()),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                '@${chat.handle}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            if (chat.verified) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.verified_user,
                size: 16,
                color: AppColors.success,
                semanticLabel: 'Safety code verified',
              ),
            ],
          ],
        ),
        subtitle: Text(
          chat.lastMessage,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.muted),
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatClock(chat.lastActivity),
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            if (chat.unread > 0) ...[
              const SizedBox(height: 4),
              Semantics(
                label: '${chat.unread} unread',
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${chat.unread}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
