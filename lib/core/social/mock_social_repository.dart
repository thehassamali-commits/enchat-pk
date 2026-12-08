import 'social_models.dart';
import 'social_repository.dart';

/// Demo people and requests, kept in memory.
class MockSocialRepository implements SocialRepository {
  MockSocialRepository({
    this.delay = const Duration(milliseconds: 200),
    this.onFriendAdded,
  }) {
    _people.addAll(const [
      _Person('u-zainab', 'zainab', 'zainab@example.com'),
      _Person('u-usman', 'usman.k', 'usman@example.com'),
      _Person('u-hira', 'hira', 'hira@example.com'),
      _Person('u-hidden', 'hidden.one', 'hidden@example.com', findable: false),
    ]);
    // Hira has already asked me.
    _relations['u-hira'] = Relation.received;
    _requestIds['u-hira'] = 'r-hira';
    _created['u-hira'] = DateTime.now().subtract(const Duration(hours: 2));
  }

  final Duration delay;

  /// Called with the handle when someone becomes a friend (the demo chat
  /// list uses it to add the chat).
  final void Function(String handle)? onFriendAdded;

  final List<_Person> _people = [];
  final Map<String, Relation> _relations = {};
  final Map<String, String> _requestIds = {};
  final Map<String, DateTime> _created = {};
  bool _discoverable = true;
  int _next = 1;

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _handle = RegExp(r'^[a-z0-9_.]+$');

  FoundUser _found(_Person p) => FoundUser(
        id: p.id,
        handle: p.handle,
        relation: _relations[p.id] ?? Relation.none,
      );

  @override
  Future<List<FoundUser>> search(String query) async {
    await Future<void>.delayed(delay);
    var q = query.trim().toLowerCase();
    if (q.contains('@') && q.indexOf('@') > 0) {
      if (!_email.hasMatch(q)) return const [];
      return [
        for (final p in _people)
          if (p.findable && p.email == q) _found(p),
      ];
    }
    q = q.replaceFirst(RegExp(r'^@+'), '');
    if (q.length < 3 || !_handle.hasMatch(q)) return const [];
    return [
      for (final p in _people)
        if (p.findable && p.handle.startsWith(q)) _found(p),
    ];
  }

  @override
  Future<Relation> sendRequest(FoundUser user) async {
    await Future<void>.delayed(delay);
    final now = _relations[user.id] ?? Relation.none;
    if (now == Relation.friends) return Relation.friends;
    if (now == Relation.received) {
      _relations[user.id] = Relation.friends;
      _requestIds.remove(user.id);
      onFriendAdded?.call(user.handle);
      return Relation.friends;
    }
    _relations[user.id] = Relation.sent;
    _requestIds[user.id] = 'r${_next++}';
    _created[user.id] = DateTime.now();
    return Relation.sent;
  }

  @override
  Future<List<FriendRequest>> requests() async {
    await Future<void>.delayed(delay);
    final list = <FriendRequest>[
      for (final p in _people)
        if ((_relations[p.id] == Relation.received ||
                _relations[p.id] == Relation.sent) &&
            _requestIds[p.id] != null)
          FriendRequest(
            id: _requestIds[p.id]!,
            userId: p.id,
            handle: p.handle,
            incoming: _relations[p.id] == Relation.received,
            createdAt: _created[p.id] ?? DateTime.now(),
          ),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  String? _userOf(String requestId) {
    for (final e in _requestIds.entries) {
      if (e.value == requestId) return e.key;
    }
    return null;
  }

  @override
  Future<String?> respond(String requestId, {required bool accept}) async {
    await Future<void>.delayed(delay);
    final userId = _userOf(requestId);
    if (userId == null || _relations[userId] != Relation.received) {
      throw const SocialFailure('This request is no longer available.');
    }
    _requestIds.remove(userId);
    if (!accept) {
      _relations[userId] = Relation.none;
      return null;
    }
    _relations[userId] = Relation.friends;
    final handle = _people.firstWhere((p) => p.id == userId).handle;
    onFriendAdded?.call(handle);
    return 'chat-$handle';
  }

  @override
  Future<void> cancel(String requestId) async {
    await Future<void>.delayed(delay);
    final userId = _userOf(requestId);
    if (userId == null || _relations[userId] != Relation.sent) return;
    _requestIds.remove(userId);
    _relations[userId] = Relation.none;
  }

  @override
  Future<bool> discoverable() async => _discoverable;

  @override
  Future<void> setDiscoverable(bool on) async => _discoverable = on;
}

class _Person {
  const _Person(this.id, this.handle, this.email, {this.findable = true});

  final String id;
  final String handle;
  final String email;
  final bool findable;
}
