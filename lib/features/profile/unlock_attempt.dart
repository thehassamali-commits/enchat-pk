/// One try to open the app. These are DEMO values, shown only when the app
/// runs without the app lock (demo mode and tests). The real list is kept by
/// `UnlockLog`.
class UnlockAttempt {
  const UnlockAttempt({
    required this.when,
    required this.result,
    required this.success,
  });

  final String when;
  final String result;
  final bool success;
}

const List<UnlockAttempt> demoUnlockAttempts = [
  UnlockAttempt(when: 'Today, 8:14 PM', result: 'Correct PIN', success: true),
  UnlockAttempt(
    when: 'Yesterday, 11:02 PM',
    result: '3 wrong PINs',
    success: false,
  ),
  UnlockAttempt(when: 'Mon, 6:40 AM', result: 'Correct PIN', success: true),
];
