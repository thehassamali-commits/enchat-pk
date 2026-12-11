import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter/painting.dart' show decodeImageFromList;
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../chat/chat_repository.dart';
import 'device_media.dart';
import 'media_ref.dart';

/// The only file that talks to the three media packages (image_picker,
/// record, audioplayers). Everything else uses the small interfaces in
/// `device_media.dart`, so a change in a package touches only this file.
/// Owner: Hassam.

/// Gallery and camera. Pictures are made smaller on the way in (at most
/// 1600 pixels, JPEG quality 80), so an upload is usually a few hundred KB.
class ImagePickerSource implements ImageSourcePicker {
  ImagePickerSource([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedImage?> pick(ImageOrigin origin) async {
    final XFile? file;
    try {
      file = await _picker.pickImage(
        source: origin == ImageOrigin.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
    } on PlatformException {
      throw const ChatFailure(
        'Could not open the camera or the gallery on this phone.',
      );
    }
    if (file == null) return null;
    final Uint8List bytes = await file.readAsBytes();
    if (bytes.length > MediaRef.maxBytes) {
      throw const ChatFailure('That picture is too big. The limit is 4 MB.');
    }
    try {
      final image = await decodeImageFromList(bytes);
      final width = image.width;
      final height = image.height;
      image.dispose();
      return PickedImage(bytes: bytes, width: width, height: height);
    } catch (_) {
      throw const ChatFailure('This kind of picture is not supported.');
    }
  }
}

/// Voice notes: AAC in an .m4a file, mono, 64 kbit/s (about 0.5 MB a minute).
/// The temporary file is deleted as soon as the bytes are read.
class RecordVoiceRecorder implements VoiceRecorder {
  final AudioRecorder _recorder = AudioRecorder();
  final Stopwatch _watch = Stopwatch();

  @override
  Future<bool> start() async {
    if (!await _recorder.hasPermission()) return false;
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/enchat_vn_${DateTime.now().microsecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 64000,
        sampleRate: 44100,
        numChannels: 1,
      ),
      path: path,
    );
    _watch
      ..reset()
      ..start();
    return true;
  }

  @override
  Future<RecordedVoice?> stop() async {
    _watch.stop();
    final path = await _recorder.stop();
    if (path == null) return null;
    final file = File(path);
    try {
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return null;
      return RecordedVoice(
        bytes: bytes,
        durationMs: _watch.elapsedMilliseconds,
      );
    } finally {
      try {
        await file.delete();
      } catch (_) {}
    }
  }

  @override
  Future<void> cancel() async {
    _watch.stop();
    await _recorder.cancel();
  }

  @override
  void dispose() {
    _recorder.dispose();
  }
}

/// Plays the unscrambled bytes straight from memory (no file is written).
class AudioplayersVoicePlayer extends ChangeNotifier implements VoicePlayer {
  AudioplayersVoicePlayer() {
    _subscriptions.addAll([
      _player.onPositionChanged.listen((value) {
        _position = value;
        notifyListeners();
      }),
      _player.onPlayerComplete.listen((_) {
        _playing = false;
        _position = Duration.zero;
        _currentId = null;
        notifyListeners();
      }),
    ]);
  }

  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  String? _currentId;
  bool _playing = false;
  Duration _position = Duration.zero;

  @override
  String? get currentId => _currentId;

  @override
  bool get playing => _playing;

  @override
  Duration get position => _position;

  @override
  Future<void> toggle(String id, Future<Uint8List> Function() load) async {
    if (_currentId == id) {
      if (_playing) {
        await _player.pause();
        _playing = false;
      } else {
        await _player.resume();
        _playing = true;
      }
      notifyListeners();
      return;
    }
    await _player.stop();
    _currentId = id;
    _position = Duration.zero;
    _playing = true;
    notifyListeners();
    try {
      final bytes = await load();
      if (_currentId != id) return; // the person tapped another one meanwhile
      await _player.play(BytesSource(bytes, mimeType: 'audio/mp4'));
    } on ChatFailure {
      _reset();
      rethrow;
    } catch (_) {
      _reset();
      throw const ChatFailure('Could not play this voice note.');
    }
  }

  void _reset() {
    _currentId = null;
    _playing = false;
    _position = Duration.zero;
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    _reset();
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }
}
