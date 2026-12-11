import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../core/social/social_models.dart';
import '../../core/social/social_repository.dart';
import '../../core/ui_state.dart';
import '../../shared/state_views.dart';
import '../../shared/widgets/setting_widgets.dart';
import '../../shared/widgets/user_avatar.dart';
import '../../app/glass.dart';

/// Friend requests: the ones that came to me (accept or decline) and the ones
/// I sent (cancel).
class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  UiState<List<FriendRequest>> _state = const UiLoading();
  final Set<String> _working = {};
  String? _problem;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = context.read<SocialRepository>();
    try {
      final list = await repo.requests();
      if (!mounted) return;
      setState(() {
        _state = list.isEmpty ? const UiEmpty() : UiContent(list);
      });
    } on SocialFailure catch (e) {
      if (!mounted) return;
      setState(() => _state = UiError(e.message));
    }
  }

  Future<void> _do(
    FriendRequest request,
    Future<void> Function(SocialRepository repo) action,
  ) async {
    if (_working.contains(request.id)) return;
    final repo = context.read<SocialRepository>();
    setState(() {
      _working.add(request.id);
      _problem = null;
    });
    try {
      await action(repo);
    } on SocialFailure catch (e) {
      if (!mounted) return;
      setState(() => _problem = e.message);
    }
    if (!mounted) return;
    setState(() => _working.remove(request.id));
    await _load();
  }

  Widget _tile(FriendRequest r) {
    final busy = _working.contains(r.id);
    return ListTile(
      key: ValueKey('request-${r.handle}'),
      leading: UserAvatar(handle: r.handle, imageUrl: r.avatarUrl),
      title: Text(
        '@${r.handle}',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(formatWhen(r.createdAt)),
      trailing: r.incoming
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: ValueKey('req-decline-${r.handle}'),
                  tooltip: 'Decline',
                  icon: Icon(Icons.close, color: AppColors.danger),
                  onPressed: busy
                      ? null
                      : () => _do(
                            r,
                            (repo) => repo.respond(r.id, accept: false),
                          ),
                ),
                FilledButton(
                  key: ValueKey('req-accept-${r.handle}'),
                  onPressed: busy
                      ? null
                      : () => _do(
                            r,
                            (repo) => repo.respond(r.id, accept: true),
                          ),
                  child: const Text('Accept'),
                ),
              ],
            )
          : OutlinedButton(
              key: ValueKey('req-cancel-${r.handle}'),
              onPressed: busy ? null : () => _do(r, (repo) => repo.cancel(r.id)),
              child: const Text('Cancel'),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      appBar: AppBar(title: const Text('Friend requests')),
      body: UiStateView<List<FriendRequest>>(
        state: _state,
        onRetry: _load,
        empty: const EmptyView(
          title: 'No requests',
          message: 'When someone asks to connect, it shows up here.',
          icon: Icons.person_add_alt,
        ),
        builder: (context, list) {
          final incoming = [for (final r in list) if (r.incoming) r];
          final sent = [for (final r in list) if (!r.incoming) r];
          return ListView(
            children: [
              if (_problem != null)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _problem!,
                    style: TextStyle(color: AppColors.danger),
                  ),
                ),
              if (incoming.isNotEmpty) ...[
                const SectionLabel('Received'),
                for (final r in incoming) _tile(r),
              ],
              if (sent.isNotEmpty) ...[
                const SectionLabel('Sent'),
                for (final r in sent) _tile(r),
              ],
            ],
          );
        },
      ),
    );
  }
}
