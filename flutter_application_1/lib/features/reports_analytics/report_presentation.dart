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
  });
  final String title, description;
  final bool economy;

  @override
  Widget build(BuildContext context) => _AdminExpeditionHero(
    title: title,
    description: description,
    icon: economy ? Icons.paid_rounded : Icons.bar_chart_rounded,
    color: economy ? _playerGold : _playerLime,
    scene: _PlayerScene.records,
    mascotAsset: economy ? 'assets/expedition/reports/economy.webp' : null,
  );
}

class _AnalyticsMetric extends StatelessWidget {
  const _AnalyticsMetric(
    this.label,
    this.value,
    this.detail,
    this.icon,
    this.color, {
    this.percent = false,
  });
  final String label, detail;
  final num? value;
  final IconData icon;
  final Color color;
  final bool percent;

  @override
  Widget build(BuildContext context) => _PlayerPanelSurface(
    tint: color,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            Color.alphaBlend(color.withValues(alpha: .105), _adminPearl),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          spacing: 11,
          children: [
            _PlayerEmblem(icon, color, size: 49),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    _reportValue(value, percent: percent),
                    style: _adminNumber.copyWith(
                      fontSize: value == null ? 19 : 30,
                      color: _ink,
                    ),
                  ),
                  Text(
                    detail,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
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

class _ReportTable extends StatelessWidget {
  const _ReportTable({
    required this.labels,
    required this.flex,
    required this.minimum,
    required this.rows,
    this.emptyState,
  });
  final List<String> labels;
  final List<int> flex;
  final double minimum;
  final List<List<Widget>> rows;
  final Widget? emptyState;

  @override
  Widget build(BuildContext context) => _featureTable(
    width: minimum,
    header: _row([for (final label in labels) Text(label)], header: true),
    rows: [
      for (final cells in rows) _row(cells),
      if (emptyState case final state? when rows.isEmpty)
        Padding(padding: const EdgeInsets.all(12), child: state),
    ],
    isEmpty: rows.isEmpty && emptyState == null,
  );

  Widget _row(List<Widget> cells, {bool header = false}) => Container(
    constraints: BoxConstraints(minHeight: header ? 38 : 47),
    padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 11),
    decoration: BoxDecoration(
      color: header ? _adminTableHeader : null,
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
