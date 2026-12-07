import 'package:material_ui/material_ui.dart';

/// A round picture for a person: their photo when they have one, otherwise
/// the first letter of their handle on a colour that is the same every time
/// for that handle. Owner: Hassam.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.handle,
    this.imageUrl,
    this.radius = 24,
  });

  final String handle;
  final String? imageUrl;
  final double radius;

  static const List<Color> _colors = [
    Color(0xFF2563EB),
    Color(0xFF7C3AED),
    Color(0xFF0D9488),
    Color(0xFFDB2777),
    Color(0xFFEA580C),
    Color(0xFF4F46E5),
    Color(0xFF16A34A),
    Color(0xFF0891B2),
  ];

  Color _color() {
    var sum = 0;
    for (final unit in handle.codeUnits) {
      sum += unit;
    }
    return _colors[sum % _colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final clean = handle.replaceAll('@', '').trim();
    final initial = clean.isEmpty ? '?' : clean.substring(0, 1).toUpperCase();
    final url = imageUrl;
    if (url != null && url.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: _color(),
        backgroundImage: NetworkImage(url),
        onBackgroundImageError: (_, _) {},
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: _color(),
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: radius * 0.85,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
