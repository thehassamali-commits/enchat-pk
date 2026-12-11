/// What kind of file a message carries.
enum MediaKind { image, voice }

/// Where an attachment is and how to unlock it. It travels INSIDE the
/// encrypted text of a message, so the server never sees the key, the file
/// size, the picture size or the voice length. Owner: Hassam.
class MediaRef {
  const MediaRef({
    required this.kind,
    required this.path,
    required this.key,
    required this.size,
    this.width,
    this.height,
    this.durationMs,
  });

  final MediaKind kind;

  /// Where the scrambled file is stored: `<chat id>/<sender id>/<random>.bin`.
  final String path;

  /// The random key of THIS file (base64). One key per file.
  final String key;

  /// Size of the original file in bytes.
  final int size;

  /// Picture size (images only), so the bubble has the right shape before the
  /// picture has loaded.
  final int? width;
  final int? height;

  /// Length of a voice note in milliseconds.
  final int? durationMs;

  /// The biggest scrambled file we upload (matches the bucket limit, 5 MB).
  static const int maxBytes = 4 * 1024 * 1024;

  /// The longest voice note, in seconds.
  static const int maxVoiceSeconds = 120;

  Map<String, dynamic> toJson() => {
        'k': kind == MediaKind.image ? 'i' : 'v',
        'p': path,
        'x': key,
        'z': size,
        if (width != null) 'w': width,
        if (height != null) 'h': height,
        if (durationMs != null) 'd': durationMs,
      };

  /// Reads a reference from decrypted JSON. Returns null (never throws) when
  /// anything is missing or looks wrong, so a damaged message cannot crash
  /// the chat.
  static MediaRef? fromJson(Object? json) {
    if (json is! Map) return null;
    final kind = json['k'];
    final path = json['p'];
    final key = json['x'];
    final size = json['z'];
    if (path is! String || key is! String || size is! int) return null;
    if (kind != 'i' && kind != 'v') return null;
    if (path.isEmpty || key.isEmpty) return null;
    int? number(Object? v) => v is int ? v : null;
    return MediaRef(
      kind: kind == 'i' ? MediaKind.image : MediaKind.voice,
      path: path,
      key: key,
      size: size,
      width: number(json['w']),
      height: number(json['h']),
      durationMs: number(json['d']),
    );
  }
}
