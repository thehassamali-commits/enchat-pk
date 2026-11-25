import '../format.dart';

/// The rules a sender chooses for ONE message.
///
/// The app only stores the choice here. Later (chunk 4) the server enforces
/// them, so a modified app cannot cheat:
///  * disappearAfterReading: the message is deleted once it has been read
///  * openLimit: how many times the receiver may open it (null = no limit)
///  * sealedUntil: the receiver cannot get it before this time
class MessageRules {
  const MessageRules({
    this.disappearAfterReading = false,
    this.openLimit,
    this.sealedUntil,
  });

  final bool disappearAfterReading;
  final int? openLimit;
  final DateTime? sealedUntil;

  /// The open limits the Rules panel offers.
  static const List<int> openLimitChoices = [1, 2, 3, 5, 10];

  /// True when the sender chose nothing special.
  bool get isDefault =>
      !disappearAfterReading && openLimit == null && sealedUntil == null;

  /// A copy with some values changed. Use the clear flags to remove a value,
  /// because passing null alone means "keep the old one".
  MessageRules copyWith({
    bool? disappearAfterReading,
    int? openLimit,
    DateTime? sealedUntil,
    bool clearOpenLimit = false,
    bool clearSealedUntil = false,
  }) {
    return MessageRules(
      disappearAfterReading:
          disappearAfterReading ?? this.disappearAfterReading,
      openLimit: clearOpenLimit ? null : (openLimit ?? this.openLimit),
      sealedUntil: clearSealedUntil ? null : (sealedUntil ?? this.sealedUntil),
    );
  }

  /// Short labels for chips and under bubbles.
  List<String> get labels {
    final out = <String>[];
    final sealed = sealedUntil;
    if (sealed != null) out.add('Sealed until ${formatWhen(sealed)}');
    final limit = openLimit;
    if (limit != null) out.add(limit == 1 ? 'Opens once' : 'Opens $limit times');
    if (disappearAfterReading) out.add('Disappears after reading');
    return out;
  }

  /// One plain sentence for the Rules panel.
  String get summary {
    if (isDefault) {
      return 'A normal message. It stays until someone deletes it.';
    }
    final parts = <String>[];
    final sealed = sealedUntil;
    if (sealed != null) {
      parts.add('Your friend cannot open it until ${formatWhen(sealed)}.');
    }
    final limit = openLimit;
    if (limit != null) {
      parts.add(
        limit == 1
            ? 'It can be opened only once.'
            : 'It can be opened only $limit times.',
      );
    }
    if (disappearAfterReading) {
      parts.add('It disappears after it is read.');
    }
    return parts.join(' ');
  }

  @override
  bool operator ==(Object other) =>
      other is MessageRules &&
      other.disappearAfterReading == disappearAfterReading &&
      other.openLimit == openLimit &&
      other.sealedUntil == sealedUntil;

  @override
  int get hashCode => Object.hash(disappearAfterReading, openLimit, sealedUntil);
}
