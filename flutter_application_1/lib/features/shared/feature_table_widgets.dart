part of '../../main.dart';

InputDecoration _featureSearchDecoration(String hint) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(fontSize: 12, color: _muted),
  prefixIcon: const Icon(Icons.search_rounded, size: 15),
  prefixIconConstraints: const BoxConstraints(minWidth: 29),
  contentPadding: const EdgeInsets.symmetric(vertical: 9),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(4),
    borderSide: const BorderSide(color: _border),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(4),
    borderSide: const BorderSide(color: _border),
  ),
);

Widget _featureFilterPanel(Widget child) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(10),
  decoration: BoxDecoration(
    color: _surface,
    border: Border.all(color: _border),
    borderRadius: BorderRadius.circular(10),
    boxShadow: const [
      BoxShadow(color: Color(0x080D3B20), blurRadius: 8, offset: Offset(0, 2)),
    ],
  ),
  child: child,
);

Widget _featureFilterButton(VoidCallback onPressed) => FilledButton(
  onPressed: onPressed,
  style: FilledButton.styleFrom(
    backgroundColor: _accent,
    foregroundColor: Colors.white,
    padding: const EdgeInsets.symmetric(vertical: 10),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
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
}) => Container(
  width: double.infinity,
  decoration: BoxDecoration(
    color: _surface,
    border: Border.all(color: _border),
    borderRadius: BorderRadius.circular(10),
    boxShadow: const [
      BoxShadow(color: Color(0x080D3B20), blurRadius: 8, offset: Offset(0, 2)),
    ],
  ),
  child: ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: width,
        child: Column(
          children: [
            header,
            ...rows,
            if (isEmpty)
              const Padding(
                padding: EdgeInsets.all(22),
                child: Text(
                  'No records match the selected filters.',
                  style: TextStyle(color: _muted, fontSize: 12),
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
  });

  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 34,
    padding: const EdgeInsets.symmetric(horizontal: 7),
    decoration: BoxDecoration(
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(4),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: value,
        isExpanded: true,
        style: const TextStyle(color: Color(0xFF526159), fontSize: 12),
        items: [
          for (final item in items)
            DropdownMenuItem(value: item, child: Text(item)),
        ],
        onChanged: (value) {
          if (value != null) onChanged(value);
        },
      ),
    ),
  );
}

class _FeatureActionButton extends StatelessWidget {
  const _FeatureActionButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.color = _muted,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 30,
    height: 30,
    child: IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      iconSize: 14,
      color: color,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(3),
          side: BorderSide(color: color.withValues(alpha: .55)),
        ),
      ),
      icon: Icon(icon),
    ),
  );
}

class _FeatureStatusPill extends StatelessWidget {
  const _FeatureStatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 5, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}
