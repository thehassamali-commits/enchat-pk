import 'package:enchat_pk/core/social/mock_social_repository.dart';
import 'package:enchat_pk/core/social/social_models.dart';
import 'package:enchat_pk/core/social/social_repository.dart';
import 'package:flutter_test/flutter_test.dart';

MockSocialRepository _repo({List<String>? added}) => MockSocialRepository(
      delay: Duration.zero,
      onFriendAdded: added?.add,
    );

void main() {
  test('search finds a handle by its first letters, needs 3 or more', () async {
    final repo = _repo();
    expect((await repo.search('zai')).map((u) => u.handle), ['zainab']);
    expect(await repo.search('za'), isEmpty);
    expect((await repo.search('@usman')).single.handle, 'usman.k');
  });

  test('search finds an email only when it is complete', () async {
    final repo = _repo();
    expect((await repo.search('zainab@example.com')).single.handle, 'zainab');
    expect(await repo.search('zainab@example'), isEmpty);
    expect(await repo.search('zainab@'), isEmpty);
  });

  test('a person who switched off "find me" never shows up', () async {
    final repo = _repo();
    expect(await repo.search('hidden.one'), isEmpty);
    expect(await repo.search('hidden@example.com'), isEmpty);
  });

  test('sending a request makes it "sent" and lists it', () async {
    final repo = _repo();
    final user = (await repo.search('zainab')).single;
    expect(user.relation, Relation.none);
    expect(await repo.sendRequest(user), Relation.sent);

    expect((await repo.search('zainab')).single.relation, Relation.sent);
    final list = await repo.requests();
    expect(list.where((r) => !r.incoming).single.handle, 'zainab');
  });

  test('accepting a request makes a friend and tells the chat list', () async {
    final added = <String>[];
    final repo = _repo(added: added);
    final incoming = (await repo.requests()).singleWhere((r) => r.incoming);
    expect(incoming.handle, 'hira');

    final chat = await repo.respond(incoming.id, accept: true);
    expect(chat, isNotNull);
    expect(added, ['hira']);
    expect((await repo.search('hira')).single.relation, Relation.friends);
    expect(await repo.requests(), isEmpty);
  });

  test('declining a request makes no chat', () async {
    final added = <String>[];
    final repo = _repo(added: added);
    final incoming = (await repo.requests()).singleWhere((r) => r.incoming);
    expect(await repo.respond(incoming.id, accept: false), isNull);
    expect(added, isEmpty);
    expect((await repo.search('hira')).single.relation, Relation.none);
  });

  test('asking someone who already asked me connects at once', () async {
    final added = <String>[];
    final repo = _repo(added: added);
    final hira = (await repo.search('hira')).single;
    expect(hira.relation, Relation.received);
    expect(await repo.sendRequest(hira), Relation.friends);
    expect(added, ['hira']);
  });

  test('a request can be cancelled; an old one cannot be answered', () async {
    final repo = _repo();
    final user = (await repo.search('usman')).single;
    await repo.sendRequest(user);
    final mine = (await repo.requests()).singleWhere((r) => !r.incoming);
    await repo.cancel(mine.id);
    expect((await repo.search('usman')).single.relation, Relation.none);
    await expectLater(
      repo.respond(mine.id, accept: true),
      throwsA(isA<SocialFailure>()),
    );
  });
}
