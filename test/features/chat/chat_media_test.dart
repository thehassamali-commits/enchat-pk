import 'dart:convert';
import 'dart:typed_data';

import 'package:enchat_pk/core/chat/chat_repository.dart';
import 'package:enchat_pk/core/chat/mock_chat_repository.dart';
import 'package:enchat_pk/core/media/device_media.dart';
import 'package:enchat_pk/core/media/media_ref.dart';
import 'package:enchat_pk/core/media/media_store.dart';
import 'package:enchat_pk/core/media/mock_media_store.dart';
import 'package:enchat_pk/core/models/chat_message.dart';
import 'package:enchat_pk/core/models/conversation.dart';
import 'package:enchat_pk/core/models/message_payload.dart';
import 'package:enchat_pk/core/models/message_rules.dart';
import 'package:enchat_pk/features/chat/chat_screen.dart';
import 'package:enchat_pk/features/chat/message_bubble.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

final Conversation _ayesha = Conversation(
  id: 'c1',
  handle: 'ayesha',
  lastMessage: 'x',
  lastActivity: DateTime(2026, 11, 25, 12),
);

Future<void> _pumpUi(WidgetTester tester) async {
  // ChatScreen polls periodically, so settling the full tree can never finish.
  // Advance enough time for async actions and their animations to render.
  for (var frame = 0; frame < 3; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// A real 1x1 picture, so the image widgets have valid bytes.
final Uint8List _png = base64.decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

class _FakePicker implements ImageSourcePicker {
  PickedImage? result;
  ChatFailure? failure;
  ImageOrigin? last;

  @override
  Future<PickedImage?> pick(ImageOrigin origin) async {
    last = origin;
    if (failure != null) throw failure!;
    return result;
  }
}

class _FakeRecorder implements VoiceRecorder {
  bool allowed = true;
  RecordedVoice? voice;
  bool started = false;
  bool cancelled = false;

  @override
  Future<bool> start() async {
    started = allowed;
    return allowed;
  }

  @override
  Future<RecordedVoice?> stop() async => voice;

  @override
  Future<void> cancel() async => cancelled = true;

  @override
  void dispose() {}
}

class _FakePlayer extends ChangeNotifier implements VoicePlayer {
  final List<String> taps = [];
  String? _id;

  @override
  String? get currentId => _id;

  @override
  bool get playing => _id != null;

  @override
  Duration get position => Duration.zero;

  @override
  Future<void> toggle(String id, Future<Uint8List> Function() load) async {
    taps.add(id);
    await load(); // proves the voice file can be fetched
    _id = id;
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    _id = null;
  }
}

class _Parts {
  _Parts()
    : repo = MockChatRepository(delay: Duration.zero),
      store = MockMediaStore(),
      picker = _FakePicker(),
      recorder = _FakeRecorder(),
      player = _FakePlayer() {
    picker.result = PickedImage(bytes: _png, width: 1, height: 1);
    recorder.voice = RecordedVoice(
      bytes: Uint8List.fromList([1, 2, 3, 4]),
      durationMs: 3000,
    );
  }

  final MockChatRepository repo;
  final MockMediaStore store;
  final _FakePicker picker;
  final _FakeRecorder recorder;
  final _FakePlayer player;

  Widget app({bool withMedia = true}) {
    return MultiProvider(
      providers: [
        Provider<ChatRepository>.value(value: repo),
        ChangeNotifierProvider<ProtectionSettings>(
          create: (_) => ProtectionSettings(),
        ),
        if (withMedia) ...[
          Provider<MediaStore?>.value(value: store),
          Provider<ImageSourcePicker?>.value(value: picker),
          Provider<VoiceRecorder?>.value(value: recorder),
          ListenableProvider<VoicePlayer?>.value(value: player),
        ],
      ],
      child: MaterialApp(
        home: ChatScreen(
          conversation: _ayesha,
          pollInterval: const Duration(days: 1),
        ),
      ),
    );
  }
}

Future<void> _sendPhoto(WidgetTester tester, String caption) async {
  await tester.tap(find.byKey(const ValueKey('attach-button')));
  await _pumpUi(tester);
  final gallery = find.byKey(const ValueKey('attach-gallery'));
  tester.widget<ListTile>(gallery).onTap!();
  await _pumpUi(tester);
  expect(find.text('Send this photo?'), findsOneWidget);
  await tester.enterText(find.byKey(const ValueKey('media-caption')), caption);
  await tester.tap(find.byKey(const ValueKey('media-send')));
  await _pumpUi(tester);
}

Finder _voicePlay() => find.byWidgetPredicate((w) {
  final key = w.key;
  return key is ValueKey<String> && key.value.startsWith('voice-play-');
});

void main() {
  testWidgets('without media support there is no plus and no microphone', (
    tester,
  ) async {
    final parts = _Parts();
    await tester.pumpWidget(parts.app(withMedia: false));
    await _pumpUi(tester);

    expect(find.byKey(const ValueKey('attach-button')), findsNothing);
    expect(find.byKey(const ValueKey('mic-button')), findsNothing);
    expect(find.byKey(const ValueKey('send-button')), findsOneWidget);
  });

  testWidgets('an empty box shows the microphone, typing shows send', (
    tester,
  ) async {
    final parts = _Parts();
    await tester.pumpWidget(parts.app());
    await _pumpUi(tester);

    expect(find.byKey(const ValueKey('mic-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('send-button')), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('message-field')), 'hi');
    await tester.pump();
    expect(find.byKey(const ValueKey('mic-button')), findsNothing);
    expect(find.byKey(const ValueKey('send-button')), findsOneWidget);
  });

  testWidgets('a photo with a caption is uploaded and shown', (tester) async {
    final parts = _Parts();
    await tester.pumpWidget(parts.app());
    await _pumpUi(tester);

    await _sendPhoto(tester, 'sunset');

    expect(parts.picker.last, ImageOrigin.gallery);
    expect(parts.store.count, 1);
    expect(find.text('sunset'), findsOneWidget);
    expect(find.byKey(const ValueKey('image-open')), findsOneWidget);

    // The message that was stored carries the picture reference.
    final messages = await tester.runAsync(() => parts.repo.messages('c1'));
    final saved = messages!.last;
    expect(saved.media?.kind, MediaKind.image);
    expect(saved.shownText, 'sunset');
    expect(saved.media?.width, 1);
  });

  testWidgets('cancelling the photo dialog sends nothing', (tester) async {
    final parts = _Parts();
    await tester.pumpWidget(parts.app());
    await _pumpUi(tester);

    await tester.tap(find.byKey(const ValueKey('attach-button')));
    await _pumpUi(tester);
    final camera = find.byKey(const ValueKey('attach-camera'));
    tester.widget<ListTile>(camera).onTap!();
    await _pumpUi(tester);
    expect(parts.picker.last, ImageOrigin.camera);
    await tester.tap(find.text('Cancel'));
    await _pumpUi(tester);

    expect(parts.store.count, 0);
    expect(find.byKey(const ValueKey('image-open')), findsNothing);
  });

  testWidgets('a picker problem is explained in plain words', (tester) async {
    final parts = _Parts();
    parts.picker.failure = const ChatFailure('Could not open the camera.');
    await tester.pumpWidget(parts.app());
    await _pumpUi(tester);

    await tester.tap(find.byKey(const ValueKey('attach-button')));
    await _pumpUi(tester);
    final camera = find.byKey(const ValueKey('attach-camera'));
    tester.widget<ListTile>(camera).onTap!();
    await _pumpUi(tester);

    expect(find.text('Could not open the camera.'), findsOneWidget);
    expect(parts.store.count, 0);
  });

  testWidgets('a voice note is recorded, sent and can be played', (
    tester,
  ) async {
    final parts = _Parts();
    await tester.pumpWidget(parts.app());
    await _pumpUi(tester);

    await tester.tap(find.byKey(const ValueKey('mic-button')));
    await _pumpUi(tester);
    expect(parts.recorder.started, isTrue);
    expect(find.byKey(const ValueKey('record-time')), findsOneWidget);
    expect(find.byKey(const ValueKey('message-field')), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('0:03'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('record-send')));
    await _pumpUi(tester);

    expect(parts.store.count, 1);
    expect(find.byKey(const ValueKey('message-field')), findsOneWidget);
    final messages = await tester.runAsync(() => parts.repo.messages('c1'));
    final saved = messages!.last;
    expect(saved.media?.kind, MediaKind.voice);
    expect(saved.media?.durationMs, 3000);

    expect(_voicePlay(), findsOneWidget);
    await tester.tap(_voicePlay());
    await _pumpUi(tester);
    expect(parts.player.taps, [saved.id]);
  });

  testWidgets('throwing a recording away sends nothing', (tester) async {
    final parts = _Parts();
    await tester.pumpWidget(parts.app());
    await _pumpUi(tester);

    await tester.tap(find.byKey(const ValueKey('mic-button')));
    await _pumpUi(tester);
    await tester.tap(find.byKey(const ValueKey('record-cancel')));
    await _pumpUi(tester);

    expect(parts.recorder.cancelled, isTrue);
    expect(parts.store.count, 0);
    expect(find.byKey(const ValueKey('message-field')), findsOneWidget);
  });

  testWidgets('a very short recording is not sent', (tester) async {
    final parts = _Parts();
    parts.recorder.voice = RecordedVoice(
      bytes: Uint8List.fromList([1]),
      durationMs: 300,
    );
    await tester.pumpWidget(parts.app());
    await _pumpUi(tester);

    await tester.tap(find.byKey(const ValueKey('mic-button')));
    await _pumpUi(tester);
    await tester.tap(find.byKey(const ValueKey('record-send')));
    await _pumpUi(tester);

    expect(find.text('That voice note was too short.'), findsOneWidget);
    expect(parts.store.count, 0);
  });

  testWidgets('a refused microphone is explained', (tester) async {
    final parts = _Parts();
    parts.recorder.allowed = false;
    await tester.pumpWidget(parts.app());
    await _pumpUi(tester);

    await tester.tap(find.byKey(const ValueKey('mic-button')));
    await _pumpUi(tester);

    expect(find.textContaining('Allow the microphone'), findsOneWidget);
    expect(find.byKey(const ValueKey('record-time')), findsNothing);
  });

  testWidgets('delete for everyone also removes the stored picture', (
    tester,
  ) async {
    final parts = _Parts();
    await tester.pumpWidget(parts.app());
    await _pumpUi(tester);
    await _sendPhoto(tester, 'bye');
    expect(parts.store.count, 1);

    final messages = await tester.runAsync(() => parts.repo.messages('c1'));
    final id = messages!.last.id;
    await tester.longPress(find.byKey(ValueKey('bubble-$id')));
    await _pumpUi(tester);
    await tester.tap(find.byKey(const ValueKey('select-delete')));
    await _pumpUi(tester);
    await tester.tap(find.byKey(const ValueKey('delete-for-everyone')));
    await _pumpUi(tester);

    expect(parts.store.count, 0);
  });

  testWidgets('a bubble without media support names the attachment', (
    tester,
  ) async {
    const ref = MediaRef(
      kind: MediaKind.voice,
      path: 'p',
      key: 'k',
      size: 1,
      durationMs: 1000,
    );
    final message = ChatMessage(
      id: 'm9',
      conversationId: 'c1',
      text: MessagePayload.encode('', null, media: ref),
      fromMe: false,
      sentAt: DateTime(2026, 12, 1, 10),
      rules: const MessageRules(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MessageBubble(message: message)),
      ),
    );
    expect(find.text('Voice note'), findsOneWidget);
    expect(message.preview, 'Voice note');
  });
}
