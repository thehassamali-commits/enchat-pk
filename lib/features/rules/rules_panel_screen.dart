import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../core/models/message_rules.dart';
import '../../shared/widgets/app_buttons.dart';
import '../../shared/widgets/setting_widgets.dart';

/// Screen 7: Rules panel. Owner: Fawad.
///
/// The sender chooses rules for the NEXT message: disappear after reading,
/// an open limit, and a time it stays sealed until. "Apply" sends the choice
/// back to the chat with `context.pop(rules)`.
///
/// The rules are only stored here. The server starts enforcing them in
/// chunk 4.
class RulesPanelScreen extends StatefulWidget {
  const RulesPanelScreen({super.key, this.initial});

  /// The rules to start from. When null, the router's `extra` is used.
  final MessageRules? initial;

  @override
  State<RulesPanelScreen> createState() => _RulesPanelScreenState();
}

class _RulesPanelScreenState extends State<RulesPanelScreen> {
  late MessageRules _rules;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _rules = widget.initial ?? _fromRouter() ?? const MessageRules();
  }

  MessageRules? _fromRouter() {
    try {
      final extra = GoRouterState.of(context).extra;
      return extra is MessageRules ? extra : null;
    } catch (_) {
      // No router above this screen (for example in a test).
      return null;
    }
  }

  void _setSealed(DateTime time) {
    setState(() => _rules = _rules.copyWith(sealedUntil: time));
  }

  /// The next 9 PM (today if it has not come yet, otherwise tomorrow).
  DateTime _nextNinePm() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 21);
    return today.isAfter(now)
        ? today
        : DateTime(now.year, now.month, now.day + 1, 21);
  }

  DateTime _tomorrowNineAm() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + 1, 9);
  }

  Future<void> _pickTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null) return;
    if (!mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (time == null) return;
    if (!mounted) return;
    final picked = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (!picked.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a time in the future.')),
      );
      return;
    }
    _setSealed(picked);
  }

  Widget _chip({
    Key? key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sealed = _rules.sealedUntil;

    return Scaffold(
      appBar: AppBar(title: const Text('Message rules')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const InfoBanner(
            kind: BannerKind.info,
            text: 'These rules are for the next message you send. '
                'Your friend does not choose them.',
          ),
          const SectionLabel('When it is read'),
          SettingGroup(
            children: [
              SettingSwitchRow(
                icon: Icons.visibility_off_outlined,
                title: 'Disappear after reading',
                description: 'The message is removed once it has been read.',
                value: _rules.disappearAfterReading,
                onChanged: (on) => setState(
                  () => _rules = _rules.copyWith(disappearAfterReading: on),
                ),
              ),
            ],
          ),
          const SectionLabel('Open limit'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(
                key: const ValueKey('open-limit-none'),
                label: 'No limit',
                selected: _rules.openLimit == null,
                onTap: () => setState(
                  () => _rules = _rules.copyWith(clearOpenLimit: true),
                ),
              ),
              for (final n in MessageRules.openLimitChoices)
                _chip(
                  key: ValueKey('open-limit-$n'),
                  label: '$n',
                  selected: _rules.openLimit == n,
                  onTap: () =>
                      setState(() => _rules = _rules.copyWith(openLimit: n)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'How many times your friend can open this message.',
            style: TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SectionLabel('Sealed until'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(
                key: const ValueKey('sealed-none'),
                label: 'Not sealed',
                selected: sealed == null,
                onTap: () => setState(
                  () => _rules = _rules.copyWith(clearSealedUntil: true),
                ),
              ),
              _chip(
                key: const ValueKey('sealed-1h'),
                label: 'In 1 hour',
                selected: false,
                onTap: () =>
                    _setSealed(DateTime.now().add(const Duration(hours: 1))),
              ),
              _chip(
                key: const ValueKey('sealed-9pm'),
                label: 'Next 9 PM',
                selected: false,
                onTap: () => _setSealed(_nextNinePm()),
              ),
              _chip(
                key: const ValueKey('sealed-tomorrow'),
                label: 'Tomorrow 9 AM',
                selected: false,
                onTap: () => _setSealed(_tomorrowNineAm()),
              ),
              _chip(
                key: const ValueKey('sealed-pick'),
                label: 'Pick a time…',
                selected: false,
                onTap: _pickTime,
              ),
            ],
          ),
          if (sealed != null) ...[
            const SizedBox(height: 8),
            Text(
              'Sealed until ${formatWhen(sealed)}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
          const SizedBox(height: 20),
          InfoBanner(
            kind: BannerKind.success,
            text: 'In plain words: ${_rules.summary}',
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Apply to next message',
            onPressed: () => context.pop(_rules),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Reset all',
            onPressed: () => setState(() => _rules = const MessageRules()),
          ),
        ],
      ),
    );
  }
}
