import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../app/glass.dart';

/// A temporary screen. The owner replaces it with the real design.
/// Owner: Hassam.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.title,
    required this.owner,
    this.links = const [],
  });

  final String title;
  final String owner;

  /// Pairs of (button label, route path) so we can walk through the app.
  final List<(String, String)> links;

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      appBar: AppBar(title: Text(title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Screen to build: $title'),
            const SizedBox(height: 8),
            Text('Owner: $owner'),
            const SizedBox(height: 24),
            for (final link in links)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FilledButton.tonal(
                  onPressed: () => context.go(link.$2),
                  child: Text(link.$1),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
