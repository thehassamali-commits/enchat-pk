import 'package:material_ui/material_ui.dart';

/// A 3 x 4 number pad for entering a PIN.
/// It only reports what was tapped; the screen decides what to do.
class PinPad extends StatelessWidget {
  const PinPad({super.key, required this.onDigit, required this.onBackspace});

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  static const List<List<String>> _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in _rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final digit in row)
                  _KeyButton(
                    key: ValueKey('pin-key-$digit'),
                    semanticLabel: digit,
                    onTap: () => onDigit(digit),
                    child: _KeyText(digit),
                  ),
              ],
            ),
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 92),
            _KeyButton(
              key: const ValueKey('pin-key-0'),
              semanticLabel: '0',
              onTap: () => onDigit('0'),
              child: const _KeyText('0'),
            ),
            _KeyButton(
              key: const ValueKey('pin-key-backspace'),
              semanticLabel: 'Delete last digit',
              onTap: onBackspace,
              child: const Icon(Icons.backspace_outlined, color: Colors.white),
            ),
          ],
        ),
      ],
    );
  }
}

class _KeyText extends StatelessWidget {
  const _KeyText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 28,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    super.key,
    required this.child,
    required this.semanticLabel,
    required this.onTap,
  });

  final Widget child;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Semantics(
        button: true,
        label: semanticLabel,
        excludeSemantics: true,
        child: Material(
          color: const Color.fromRGBO(255, 255, 255, 0.18),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 68,
              height: 68,
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}
