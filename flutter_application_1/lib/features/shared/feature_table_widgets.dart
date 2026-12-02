part of '../../main.dart';

String? _adminManilaDate(BuildContext context, Object? value) {
  final utc = value is String ? DateTime.tryParse(value)?.toUtc() : null;
  if (utc == null) return null;
  final manila = utc.add(const Duration(hours: 8));
  final labels = MaterialLocalizations.of(context);
  return '${labels.formatMediumDate(manila)} · '
      '${labels.formatTimeOfDay(TimeOfDay.fromDateTime(manila))} PHT';
}

InputDecoration _featureSearchDecoration(String hint) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(fontSize: 13, color: _muted),
  prefixIcon: const Icon(Icons.search_rounded, size: 18),
  prefixIconConstraints: const BoxConstraints(minWidth: 38),
  contentPadding: const EdgeInsets.symmetric(vertical: 12),
);

Widget _featureFilterPanel(Widget child) => _AdminSurface(
  padding: const EdgeInsets.all(14),
  child: SizedBox(width: double.infinity, child: child),
);

Widget _featureFilterButton(VoidCallback onPressed) => FilledButton(
  onPressed: onPressed,
  style: FilledButton.styleFrom(
    backgroundColor: _accent,
    foregroundColor: Colors.white,
    padding: const EdgeInsets.symmetric(vertical: 10),
  ),
  child: const Text(
    'Filter',
    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  ),
);

Widget _featureTable({
  required double width,
  required Widget header,
  required List<Widget> rows,
  required bool isEmpty,
}) => _AdminSurface(
  child: LayoutBuilder(
    builder: (context, bounds) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: math.max(width, bounds.maxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            ...rows,
            if (isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: _AdminNotice(
                  'No records match the selected filters.',
                  icon: Icons.search_off_rounded,
                  inline: true,
                ),
              ),
          ],
        ),
      ),
    ),
  ),
);

class _FeatureFilterDropdown extends StatelessWidget {
  const _FeatureFilterDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.icon,
  });

  final String value;
  final List<String> items;
  final ValueChanged<String>? onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 42),
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      border: Border.all(color: _border),
      color: const Color(0xFFF8FBF8),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      spacing: 8,
      children: [
        if (icon case final glyph?) Icon(glyph, size: 17, color: _accent),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              style: const TextStyle(color: _ink, fontSize: 13),
              items: [
                for (final item in items)
                  DropdownMenuItem(value: item, child: Text(item)),
              ],
              onChanged: onChanged == null
                  ? null
                  : (value) {
                      if (value != null) onChanged!(value);
                    },
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _adminChoiceField(
  String label,
  String? value,
  Map<String, String> options,
  ValueChanged<String?> onChange, {
  String empty = 'All',
  bool enabled = true,
}) => SizedBox(
  width: 220,
  child: InputDecorator(
    decoration: InputDecoration(labelText: label, isDense: true),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: options.containsKey(value) ? value : '',
        isExpanded: true,
        isDense: true,
        items: [
          DropdownMenuItem(value: '', child: Text(empty)),
          for (final entry in options.entries)
            DropdownMenuItem(
              value: entry.key,
              child: Text(entry.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: enabled ? (next) => onChange(next == '' ? null : next) : null,
      ),
    ),
  ),
);
