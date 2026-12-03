part of '../main.dart';

Future<void> _showAdminExportDialog(
  BuildContext context, {
  required String title,
  required String summary,
  required String description,
  required void Function({required bool workbook}) export,
}) => showDialog<void>(
  context: context,
  builder: (dialogContext) {
    void download({required bool workbook}) {
      Navigator.of(dialogContext).pop();
      export(workbook: workbook);
    }

    return AlertDialog(
      scrollable: true,
      title: Row(
        spacing: 14,
        children: [
          const _PlayerEmblem(Icons.download_rounded, _playerTeal, size: 42),
          Expanded(child: Text(title)),
        ],
      ),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            _PlayerPanelSurface(
              tint: _playerTeal,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  spacing: 10,
                  children: [
                    const Icon(Icons.table_rows_outlined, color: _playerTeal),
                    Expanded(
                      child: Text(
                        summary,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Text(description, style: const TextStyle(color: _muted)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cancel'),
        ),
        OutlinedButton(
          onPressed: () => download(workbook: false),
          child: const Text('CSV (.csv)'),
        ),
        FilledButton.icon(
          onPressed: () => download(workbook: true),
          icon: const Icon(Icons.download_rounded, size: 18),
          label: const Text('Excel (.xlsx)'),
        ),
      ],
    );
  },
);

class _AdminExpeditionHero extends StatelessWidget {
  const _AdminExpeditionHero({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.scene,
    this.mascotAsset,
    this.height = 153,
  });

  final String title, description;
  final IconData icon;
  final Color color;
  final _PlayerScene scene;
  final String? mascotAsset;
  final double height;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 500;
    return _PlayerCinematicHero(
      scene: scene,
      bannerHeight: height,
      mascotAsset: mascotAsset,
      child: Row(
        spacing: 16,
        children: [
          _PlayerEmblem(icon, color, size: compact ? 44 : 63),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 5,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      color: Colors.white,
                      fontSize: compact ? 25 : 34,
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 545),
                  child: Text(
                    description,
                    style: const TextStyle(color: _adminRailText, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _background = Color(0xFFF4F7F3);
const _surface = Color(0xFFFDFEFC);
const _border = Color(0xFFDCE6DE);
const _ink = Color(0xFF142E28);
const _muted = Color(0xFF566C63);
const _accent = Color(0xFF146B4C);
const _adminRail = Color(0xFF102F29);
const _adminRailSelected = Color(0xFF235646);
const _adminRailText = Color(0xFFF0F8F3);
const _adminRailMuted = Color(0xFFB8D1C7);
const _adminEmerald = Color(0xFFB7EC8E);
const _adminGold = Color(0xFFF2C365);
const _adminRadius = 16.0;
const _adminInset = 20.0;
const _adminGap = 16.0;
const _adminCompactWidth = 920.0;
const _adminMotion = Duration(milliseconds: 160);
const _adminPearl = Color(0xFFFBFEFC);
const _adminJade = Color(0xFF007649);
const _adminTableHeader = Color(0xFFE9F5EE);

EdgeInsets _adminWorkspacePadding(double viewport) {
  final gutter = viewport < 480
      ? 12.0
      : viewport < _adminCompactWidth
      ? 16.0
      : 22.0;
  return EdgeInsets.fromLTRB(gutter, 18, gutter, 32);
}

const _adminShadow = [
  BoxShadow(color: Color(0x1114372B), blurRadius: 20, offset: Offset(0, 7)),
  BoxShadow(color: Color(0x0714372B), blurRadius: 4, offset: Offset(0, 2)),
];
const _adminNumber = TextStyle(
  fontFeatures: [FontFeature.tabularFigures()],
  fontWeight: FontWeight.w700,
  letterSpacing: -.65,
);

final _adminTheme = _buildAdminTheme();

ThemeData _buildAdminTheme() {
  const colors = ColorScheme.light(
    primary: _accent,
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFDBF0E1),
    onPrimaryContainer: _ink,
    secondary: Color(0xFF406C5B),
    secondaryContainer: Color(0xFFE3F2E8),
    onSecondaryContainer: _ink,
    surface: _surface,
    onSurface: _ink,
    onSurfaceVariant: _muted,
    outline: Color(0xFF7E9387),
    outlineVariant: _border,
    error: Color(0xFFB22828),
    onError: Colors.white,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: _background,
    fontFamily: 'Outfit',
    visualDensity: VisualDensity.standard,
  );
  final text = base.textTheme.apply(bodyColor: _ink, displayColor: _ink);
  const controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(10)),
  );
  const cardShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(_adminRadius)),
    side: BorderSide(color: _border),
  );
  OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        borderSide: BorderSide(color: color, width: width),
      );

  return base.copyWith(
    textTheme: text.copyWith(
      headlineLarge: text.headlineLarge?.copyWith(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        letterSpacing: -.9,
        height: 1.1,
      ),
      headlineMedium: text.headlineMedium?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -.65,
      ),
      headlineSmall: text.headlineSmall?.copyWith(
        fontSize: 23,
        fontWeight: FontWeight.w700,
        letterSpacing: -.4,
      ),
      titleLarge: text.titleLarge?.copyWith(
        fontSize: 19,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: text.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: text.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: text.bodyLarge?.copyWith(fontSize: 16, height: 1.45),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 14, height: 1.4),
      bodySmall: text.bodySmall?.copyWith(
        fontSize: 12,
        height: 1.4,
        color: _muted,
      ),
      labelLarge: text.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: text.labelMedium?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: _border,
      space: 1,
      thickness: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: _adminJade,
        minimumSize: const Size(0, 42),
        shape: controlShape,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _ink,
        minimumSize: const Size(0, 42),
        side: const BorderSide(color: _border),
        shape: controlShape,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 40),
        shape: controlShape,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        shape: controlShape,
        foregroundColor: _accent,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: const Color(0xFFF8FBF8),
      hoverColor: const Color(0xFFF0F7F1),
      labelStyle: const TextStyle(color: _muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: inputBorder(_border),
      enabledBorder: inputBorder(_border),
      disabledBorder: inputBorder(_border),
      focusedBorder: inputBorder(_accent, 2),
      errorBorder: inputBorder(colors.error),
      focusedErrorBorder: inputBorder(colors.error, 2),
    ),
    cardTheme: const CardThemeData(
      color: _surface,
      elevation: 0,
      shape: cardShape,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: _surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      actionsPadding: EdgeInsets.fromLTRB(24, 0, 24, 20),
      insetPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: _surface,
      surfaceTintColor: Colors.transparent,
      shape: cardShape,
    ),
    dropdownMenuTheme: const DropdownMenuThemeData(
      menuStyle: MenuStyle(
        surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: _surface,
      selectedColor: Color(0xFFE3F2E8),
      side: BorderSide(color: _border),
      shape: controlShape,
      labelStyle: TextStyle(color: _ink, fontSize: 13),
      showCheckmark: false,
    ),
    dataTableTheme: DataTableThemeData(
      headingRowColor: const WidgetStatePropertyAll(_adminTableHeader),
      headingTextStyle: const TextStyle(
        color: _ink,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      dataTextStyle: const TextStyle(color: _ink, fontSize: 14),
      dataRowColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.hovered)
            ? const Color(0xFFF0F7F1)
            : _surface,
      ),
      dataRowMinHeight: 54,
      dataRowMaxHeight: 74,
      dividerThickness: 1,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: _accent,
      linearTrackColor: Color(0xFFE2EFE6),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: _adminRail,
      contentTextStyle: TextStyle(color: _adminRailText),
      behavior: SnackBarBehavior.floating,
      shape: controlShape,
    ),
  );
}

class _AdminSurface extends StatelessWidget {
  const _AdminSurface({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.raised = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool raised;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      borderRadius: BorderRadius.all(Radius.circular(_adminRadius)),
    ).copyWith(boxShadow: raised ? _adminShadow : const []),
    child: Material(
      color: _adminPearl,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(_adminRadius)),
        side: BorderSide(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class _AdminNotice extends StatelessWidget {
  const _AdminNotice(
    this.message, {
    this.icon = Icons.info_outline_rounded,
    this.inline = false,
  });
  final String message;
  final IconData icon;
  final bool inline;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: inline ? _background : const Color(0xFFEAF4EE),
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      spacing: 9,
      children: [
        Icon(icon, size: 17, color: _accent),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: _muted, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

enum _AdminTone {
  positive(Color(0xFF176148), Color(0xFFE6F5EB)),
  caution(Color(0xFF785312), Color(0xFFFFF3D5)),
  danger(Color(0xFF902B2B), Color(0xFFFBEAEA)),
  neutral(_muted, Color(0xFFEFF3F0));

  const _AdminTone(this.foreground, this.background);
  final Color foreground, background;
}

class _AdminStatus extends StatelessWidget {
  const _AdminStatus(this.label, this.tone);
  final String label;
  final _AdminTone tone;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: tone.background,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(
            tone == _AdminTone.positive
                ? Icons.check_circle_outline
                : tone == _AdminTone.neutral
                ? Icons.remove_circle_outline
                : Icons.info_outline,
            color: tone.foreground,
            size: 14,
          ),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: tone.foreground,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _AdminTabChip extends StatelessWidget {
  const _AdminTabChip({
    required this.identifier,
    required this.chipKey,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.secondary = false,
  });
  final String identifier, label;
  final Key chipKey;
  final bool selected, secondary;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: identifier,
    selected: selected,
    child: ChoiceChip(
      key: chipKey,
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      labelStyle: TextStyle(
        color: selected && !secondary
            ? Colors.white
            : selected
            ? _accent
            : _ink,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        fontSize: secondary ? 13 : 14,
      ),
      padding: EdgeInsets.symmetric(horizontal: secondary ? 5 : 9, vertical: 5),
      backgroundColor: secondary ? _background : _surface,
      selectedColor: secondary ? const Color(0xFFDFF2E5) : _adminJade,
      side: selected
          ? BorderSide(color: secondary ? const Color(0xFFB8DCC5) : _adminJade)
          : BorderSide.none,
      onSelected: (_) => onSelected(),
    ),
  );
}

class _AdminBalancedGrid extends StatelessWidget {
  const _AdminBalancedGrid({
    required this.children,
    this.desktopColumns = 4,
    this.desktopWidth = 1000,
    this.tabletWidth = 580,
    this.gap = 14,
  });

  final List<Widget> children;
  final int desktopColumns;
  final double desktopWidth, tabletWidth, gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final columns = bounds.maxWidth >= desktopWidth
          ? desktopColumns
          : bounds.maxWidth >= tabletWidth
          ? 2
          : 1;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          for (var start = 0; start < children.length; start += columns)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: [
                  for (var i = 0; i < columns; i++)
                    Expanded(
                      child: start + i < children.length
                          ? children[start + i]
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _AdminPanelHeading extends StatelessWidget {
  const _AdminPanelHeading(this.title, this.description, {required this.icon});

  final String title, description;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      _PlayerEmblem(icon, _adminJade, size: 42),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 3,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            if (description.isNotEmpty)
              Text(
                description,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: _muted),
              ),
          ],
        ),
      ),
    ],
  );
}
