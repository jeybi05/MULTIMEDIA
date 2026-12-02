part of '../../main.dart';

const _reportsBlue = Color(0xFF156DAE);

String _reportValue(num? value, {bool percent = false}) {
  if (value == null) return 'Unavailable';
  if (percent) return '${_dashboardNumber(value)}%';
  return value is int ? _formatReportNumber(value) : _dashboardNumber(value);
}

String _formatReportNumber(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ',',
);

class _ReportingHero extends StatelessWidget {
  const _ReportingHero({
    required this.title,
    required this.description,
    required this.economy,
    this.mascotAsset,
  });
  final String title, description;
  final bool economy;
  final String? mascotAsset;

  @override
  Widget build(BuildContext context) => _AdminExpeditionHero(
    title: title,
    description: description,
    icon: economy ? Icons.paid_rounded : Icons.bar_chart_rounded,
    color: economy ? _playerGold : _playerLime,
    scene: _PlayerScene.records,
    height: 132,
    mascotAsset: economy ? 'assets/expedition/reports/economy.webp' : mascotAsset,
  );
}

class _ReportNavigation extends StatelessWidget {
  const _ReportNavigation({required this.section, required this.open});
  final String? section;
  final ValueChanged<String> open;

  @override
  Widget build(BuildContext context) => _ReportControlGroup(
    children: [
      for (final (route, label) in const [
        ('Game Reports', 'Game Sessions'),
        ('Economy Reports', 'Economy Analytics'),
      ])
        _AdminTabChip(
          identifier: 'report-section-$route',
          chipKey: ValueKey('report-section-$route'),
          label: label,
          selected: (section ?? 'Game Reports') == route,
          onSelected: () {
            if ((section ?? 'Game Reports') != route) open(route);
          },
        ),
      PopupMenuButton<String>(
        tooltip: 'Other reports',
        icon: const Icon(Icons.more_horiz_rounded, color: _accent),
        onSelected: (route) {
          if (section != route) open(route);
        },
        itemBuilder: (_) => const [
          PopupMenuItem(
            value: 'Player Reports',
            child: Text('Player Analytics'),
          ),
          PopupMenuItem(
            value: 'Learning Reports',
            child: Text('Learning Analytics'),
          ),
        ],
      ),
    ],
  );
}

class _ReportControlGroup extends StatelessWidget {
  const _ReportControlGroup({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: _AdminSurface(
      raised: true,
      padding: const EdgeInsets.all(5),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      ),
    ),
  );
}

class _ReportMetrics extends StatelessWidget {
  const _ReportMetrics({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => _AdminSurface(
    raised: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: _AdminBalancedGrid(
        desktopWidth: 860,
        tabletWidth: 400,
        children: children,
      ),
    ),
  );
}

class _AnalyticsMetric extends StatelessWidget {
  const _AnalyticsMetric(
    this.label,
    this.value, {
    this.percent = false,
    this.detail,
    this.icon = Icons.analytics_outlined,
    this.color = _playerJade,
  });

  final String label;
  final num? value;
  final bool percent;
  final String? detail;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color.withValues(alpha: .055),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        spacing: 10,
        children: [
          _PlayerEmblem(icon, color, size: 34),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: _muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _reportValue(value, percent: percent),
                  style: _adminNumber.copyWith(
                    fontSize: value == null ? 16 : 23,
                    color: _ink,
                  ),
                ),
                if (detail != null)
                  Text(
                    detail!,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _ReportPanelPair extends StatelessWidget {
  const _ReportPanelPair({
    required this.frameKey,
    required this.first,
    required this.second,
    this.minHeight = 0,
  });
  final String frameKey;
  final Widget first, second;
  final double minHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      if (bounds.maxWidth < 760) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            _PlayerPanelSurface(child: first),
            _PlayerPanelSurface(child: second),
          ],
        );
      }
      return Stack(
        children: [
          Positioned.fill(
            child: Row(
              spacing: 14,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < 2; index++)
                  Expanded(
                    child: _PlayerPanelSurface(
                      key: ValueKey('$frameKey-$index'),
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Row(
              spacing: 14,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: first),
                Expanded(child: second),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final String title, subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _PlayerPanelTitle(title, icon, subtitle: subtitle),
        child,
      ],
    ),
  );
}

class _ReportUnavailable extends StatelessWidget {
  const _ReportUnavailable(
    this.message, {
    this.icon = Icons.cloud_off_outlined,
    this.action,
  });
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: _border),
      gradient: const LinearGradient(
        colors: [Color(0xFFF6FBF8), Color(0xFFEFF8F3)],
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(13),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 11,
        runSpacing: 7,
        children: [
          _PlayerEmblem(icon, _playerTeal, size: 35),
          Text(message, style: const TextStyle(color: _muted)),
          ?action,
        ],
      ),
    ),
  );
}

class _ReportLegend extends StatelessWidget {
  const _ReportLegend(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 5,
    children: [
      Icon(Icons.circle, size: 10, color: color),
      Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
    ],
  );
}

class _ReportBadge extends StatelessWidget {
  const _ReportBadge(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        label,
        style: _adminNumber.copyWith(color: color, letterSpacing: 0),
      ),
    ),
  );
}

class _ReportTable extends StatelessWidget {
  const _ReportTable({
    required this.labels,
    required this.flex,
    required this.minimum,
    required this.rows,
    this.emptyState,
    this.trailingColumns = const {},
  });
  final List<String> labels;
  final List<int> flex;
  final double minimum;
  final List<List<Widget>> rows;
  final Widget? emptyState;
  final Set<int> trailingColumns;

  @override
  Widget build(BuildContext context) => _featureTable(
    width: minimum,
    header: _row([
      for (final (i, label) in labels.indexed)
        Text(
          label,
          textAlign: trailingColumns.contains(i)
              ? TextAlign.end
              : TextAlign.start,
        ),
    ], header: true),
    rows: [
      for (final (index, cells) in rows.indexed)
        _row(cells, striped: index.isOdd),
      if (emptyState case final state? when rows.isEmpty)
        Padding(padding: const EdgeInsets.all(12), child: state),
    ],
    isEmpty: rows.isEmpty && emptyState == null,
  );

  Widget _row(
    List<Widget> cells, {
    bool header = false,
    bool striped = false,
  }) => Container(
    constraints: BoxConstraints(minHeight: header ? 42 : 49),
    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
    decoration: BoxDecoration(
      color: header
          ? _adminTableHeader
          : striped
          ? _background
          : null,
      border: const Border(bottom: BorderSide(color: _border)),
    ),
    child: DefaultTextStyle.merge(
      style: TextStyle(
        fontSize: 13,
        color: header ? _adminRailSelected : _ink,
        fontWeight: header ? FontWeight.w700 : FontWeight.w400,
      ),
      child: Row(
        spacing: 8,
        children: [
          for (final (i, cell) in cells.indexed)
            Expanded(flex: flex[i], child: cell),
        ],
      ),
    ),
  );
}
