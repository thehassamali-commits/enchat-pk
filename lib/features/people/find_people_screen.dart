import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/safe_read.dart';
import '../../core/social/social_models.dart';
import '../../core/social/social_repository.dart';
import '../../shared/widgets/user_avatar.dart';
import '../protection/protection_settings.dart';
import '../../app/glass.dart';

/// Find a person by handle or email and send a friend request.
/// The chat starts only after they accept.
class FindPeopleScreen extends StatefulWidget {
  const FindPeopleScreen({super.key});

  @override
  State<FindPeopleScreen> createState() => _FindPeopleScreenState();
}

class _FindPeopleScreenState extends State<FindPeopleScreen> {
  final _query = TextEditingController();
  List<FoundUser>? _results;
  bool _busy = false;
  String? _problem;
  final Set<String> _working = {};

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final text = _query.text.trim();
    if (text.isEmpty || _busy) return;
    final repo = context.read<SocialRepository>();
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final found = await repo.search(text);
      if (!mounted) return;
      setState(() {
        _results = found;
        _busy = false;
      });
    } on SocialFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _problem = e.message;
        _busy = false;
      });
    }
  }

  Future<void> _add(FoundUser user) async {
    if (_working.contains(user.id)) return;
    final repo = context.read<SocialRepository>();
    setState(() {
      _working.add(user.id);
      _problem = null;
    });
    try {
      final relation = await repo.sendRequest(user);
      if (!mounted) return;
      setState(() {
        _working.remove(user.id);
        _results = [
          for (final r in _results ?? const <FoundUser>[])
            r.id == user.id ? r.copyWith(relation: relation) : r,
        ];
      });
    } on SocialFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _working.remove(user.id);
        _problem = e.message;
      });
    }
  }

  Widget _action(FoundUser user) {
    final working = _working.contains(user.id);
    switch (user.relation) {
      case Relation.none:
        return FilledButton.tonal(
          key: ValueKey('add-${user.handle}'),
          onPressed: working ? null : () => _add(user),
          child: Text(working ? '...' : 'Add'),
        );
      case Relation.sent:
        return OutlinedButton(
          key: ValueKey('requested-${user.handle}'),
          onPressed: null,
          child: const Text('Requested'),
        );
      case Relation.received:
        return FilledButton(
          key: ValueKey('accept-${user.handle}'),
          onPressed: working ? null : () => _add(user),
          child: Text(working ? '...' : 'Accept'),
        );
      case Relation.friends:
        return TextButton(
          key: ValueKey('chat-${user.handle}'),
          onPressed: () => context.go('/chats'),
          child: const Text('Chat'),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final meetOnly = maybeWatch<ProtectionSettings>(context)
            ?.isOn(ProtectionSwitch.meetToConnectOnly) ??
        false;

    return GlassScaffold(
      appBar: AppBar(title: const Text('Find people')),
      body: SafeArea(
        child: meetOnly ? _meetOnlyView() : _body(),
      ),
    );
  }

  Widget _meetOnlyView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.groups_outlined, size: 56, color: AppColors.muted),
            const SizedBox(height: 16),
            const Text(
              '"Meet to connect only" is On, so you can only connect in person. '
              'Turn it off in Protection to find people by handle or email.',
              key: ValueKey('meet-only-note'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => context.go('/connect'),
              child: const Text('Meet in person'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    final results = _results;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            key: const ValueKey('find-field'),
            controller: _query,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              hintText: 'Handle or email',
              helperText:
                  'Type their handle (3 letters or more) or their full email.',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                key: const ValueKey('find-button'),
                tooltip: 'Search',
                icon: const Icon(Icons.arrow_forward),
                onPressed: _busy ? null : _search,
              ),
              filled: true,
              fillColor: context.glassFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: context.glassBorder),
              ),
            ),
          ),
        ),
        if (_problem != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              _problem!,
              key: const ValueKey('find-problem'),
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        Expanded(
          child: _busy
              ? const Center(child: CircularProgressIndicator())
              : results == null
                  ? _hint()
                  : results.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'No one found. Check the spelling. Some people '
                              'switch off "Let people find me".',
                              key: const ValueKey('find-empty'),
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.muted),
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: results.length,
                          separatorBuilder: (context, index) =>
                              Divider(height: 1, color: AppColors.border),
                          itemBuilder: (context, i) {
                            final user = results[i];
                            return ListTile(
                              key: ValueKey('found-${user.handle}'),
                              leading: UserAvatar(
                                handle: user.handle,
                                imageUrl: user.avatarUrl,
                              ),
                              title: Text(
                                '@${user.handle}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              trailing: _action(user),
                            );
                          },
                        ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: TextButton.icon(
            key: const ValueKey('meet-instead'),
            onPressed: () => context.go('/connect'),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Meet in person instead (QR code)'),
          ),
        ),
      ],
    );
  }

  Widget _hint() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.person_search_outlined, size: 56, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(
              'Find a friend, then send a request.\n'
              'You can chat after they accept.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
