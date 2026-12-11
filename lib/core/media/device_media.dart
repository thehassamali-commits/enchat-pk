import 'dart:typed_data';

import 'package:flutter/foundation.dart' show Listenable;

/// A picture chosen by the person (already made smaller).
class PickedImage {
  const PickedImage({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;
}

enum ImageOrigin { gallery, camera }

/// Picks a picture from the gallery or the camera. The real version
/// ([ImagePickerSource]) uses the `image_picker` package; tests use a fake.
abstract class ImageSourcePicker {
  /// Returns null when the person closes the picker without choosing.
  /// Throws `ChatFailure` when the gallery or camera cannot be used.
  Future<PickedImage?> pick(ImageOrigin origin);
}

/// A finished voice note.
class RecordedVoice {
  const RecordedVoice({required this.bytes, required this.durationMs});

  final Uint8List bytes;
  final int durationMs;
}

/// Records a voice note with the microphone.
abstract class VoiceRecorder {
  /// Starts recording. Returns false when the person did not allow the
  /// microphone.
  Future<bool> start();

  /// Stops and returns the recording (null if nothing was recorded).
  Future<RecordedVoice?> stop();

  /// Stops and throws the recording away.
  Future<void> cancel();

  void dispose();
}

/// Plays voice notes, one at a time. Screens listen to it to draw the
/// play/pause button and the progress bar.
abstract class VoicePlayer implements Listenable {
  /// The id of the message that is playing or paused, or null.
  String? get currentId;

  bool get playing;

  Duration get position;

  /// Tap on a voice note: starts it (loading the bytes with [load]), or
  /// pauses/resumes it when it is the current one.
  /// Throws `ChatFailure` when it cannot be played.
  Future<void> toggle(String id, Future<Uint8List> Function() load);

  /// Stops whatever is playing.
  Future<void> stop();
}
