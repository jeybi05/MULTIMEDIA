part of '../../main.dart';

List<_DashboardPoint> _dailyDashboardPoints(
  List<_DashboardPoint> points,
  DateTimeRange range,
) {
  final start = DateTime.utc(
    range.start.year,
    range.start.month,
    range.start.day,
  );
  final end = DateTime.utc(range.end.year, range.end.month, range.end.day);
  final days = end.difference(start).inDays + 1;
  // Only the Supabase daily count RPC guarantees that omitted dates have zero events.
  if (days < 1 || days > 366) return points;
  final byDate = {for (final point in points) point.label: point};
  return [
    for (var day = 0; day < days; day++)
      _dailyDashboardPoint(
        byDate,
        _dashboardDate(start.add(Duration(days: day))),
      ),
  ];
}

_DashboardPoint _dailyDashboardPoint(
  Map<String, _DashboardPoint> points,
  String date,
) => points[date] ?? (label: date, value: 0, comparison: null);

enum _DashboardPlotKind { line, columns, distribution }

class _DashboardPlot extends StatefulWidget {
  const _DashboardPlot({super.key, required this.chart, required this.points});

  final _DashboardChart chart;
  final List<_DashboardPoint> points;

  @override
  State<_DashboardPlot> createState() => _DashboardPlotState();
}

class _DashboardPlotState extends State<_DashboardPlot> {
  static const _comparison = Color(0xFF9C580E);
  static const _distributionColors = [
    Color(0xFFA65319),
    Color(0xFF217352),
    Color(0xFF6541A2),
    Color(0xFF1E697B),
    Color(0xFF956342),
  ];

  int _selected = 0;
  int? _hovered;

  @override
  void initState() {
    super.initState();
    if (widget.points.every(
      (point) => DateTime.tryParse(point.label) != null,
    )) {
      final lastWithData = widget.points.lastIndexWhere(
        (point) => point.value > 0,
      );
      if (lastWithData >= 0) _selected = lastWithData;
    }
  }

  _DashboardPlotKind get _kind => switch (widget.chart) {
    _DashboardChart.registrations ||
    _DashboardChart.onlineQuizAttempts ||
    _DashboardChart.dailyActivePlayers ||
    _DashboardChart.monthlyActivePlayers ||
    _DashboardChart.gamesPlayed ||
    _DashboardChart.cosmeticPurchases ||
    _DashboardChart.dailyChallengeCompletion => _DashboardPlotKind.line,
    _DashboardChart.gameModePopularity => _DashboardPlotKind.distribution,
    _ => _DashboardPlotKind.columns,
  };

  String _pointText(_DashboardPoint point) {
    final chart = widget.chart;
    if (chart == _DashboardChart.ecoCoins) {
      return '${point.label} · Earned ${chart.display(point.value)} · Spent ${point.comparison == null ? 'unavailable' : chart.display(point.comparison!)}';
    }
    return '${point.label} · ${chart.display(point.value)}';
  }

  void _hover(int? index) {
    if (_hovered != index) setState(() => _hovered = index);
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    if (points.isEmpty) return const SizedBox.shrink();
    final active = _hovered ?? _selected;
    final point = points[active];
    final distribution = _kind == _DashboardPlotKind.distribution;
    final total = points.fold<num>(0, (sum, point) => sum + point.value);
    final comparative =
        widget.chart == _DashboardChart.ecoCoins &&
        points.any((point) => point.comparison != null);
    final count = points.length;
    final selection = _pointText(point);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFE6F1E9),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Semantics(
                liveRegion: _hovered == null,
                child: Text(
                  selection,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (comparative)
          const Wrap(
            spacing: 16,
            children: [
              Text('● Earned', style: TextStyle(color: _accent)),
              Text('● Spent', style: TextStyle(color: _comparison)),
            ],
          ),
        if (count == 1 && !distribution)
          _AdminNotice(
            'One observation in this period',
            icon: Icons.data_usage_rounded,
            inline: true,
          ),
        if (distribution && total > 0)
          _distribution(points, total, active)
        else if (distribution)
          const _AdminNotice('No sessions in this distribution.', inline: true)
        else if (count > 1 || comparative)
          _axes(points, active),
      ],
    );
  }

  Color _distributionColor(String label, int index) {
    final normalized = label.toLowerCase();
    if (normalized.contains('catcher')) return _ManagedGame.catcher.color;
    if (normalized.contains('maze')) return _ManagedGame.maze.color;
    if (normalized.contains('quiz')) return _ManagedGame.quiz.color;
    return _distributionColors[index % _distributionColors.length];
  }

  Widget _distribution(List<_DashboardPoint> points, num total, int active) {
    final colors = [
      for (final (index, point) in points.indexed)
        _distributionColor(point.label, index),
    ];
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox.square(
          dimension: 144,
          child: CustomPaint(
            painter: _DashboardRingPainter(points, colors, total, active),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _dashboardNumber(total),
                    style: _adminNumber.copyWith(fontSize: 24),
                  ),
                  const Text(
                    'Sessions',
                    style: TextStyle(fontSize: 12, color: _muted),
                  ),
                ],
              ),
            ),
          ),
        ),
        for (final (index, point) in points.indexed)
          MouseRegion(
            onEnter: (_) => _hover(index),
            onExit: (_) => _hover(null),
            child: OutlinedButton.icon(
              onPressed: () => setState(() => _selected = index),
              icon: Icon(Icons.circle, size: 9, color: colors[index]),
              label: Text(
                '${point.label} · ${_dashboardNumber(point.value)} · ${_dashboardNumber(point.value * 100 / total)}%',
              ),
            ),
          ),
      ],
    );
  }

  Widget _axes(List<_DashboardPoint> points, int active) {
    final chart = widget.chart;
    final observedMax = points.fold<num>(
      0,
      (max, point) =>
          math.max(max, math.max(point.value, point.comparison ?? 0)),
    );
    final roughStep = observedMax / 4;
    final magnitude = roughStep <= 1
        ? 1.0
        : math.pow(10, (math.log(roughStep) / math.ln10).floor()).toDouble();
    final step = const [1, 2, 2.5, 5, 10]
        .map((unit) => unit * magnitude)
        .firstWhere((candidate) => candidate >= roughStep);
    final intervals = !chart.percentage && observedMax <= 4
        ? math.max(1, observedMax.ceil())
        : 4;
    final scale = chart.percentage
        ? math.max(100.0, step * intervals)
        : step.ceilToDouble() * intervals;
    const axisStyle = TextStyle(color: _muted, fontSize: 11);
    Size measure(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: axisStyle),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final size = painter.size;
      painter.dispose();
      return size;
    }

    final ticks = [
      for (var tick = intervals; tick >= 0; tick--)
        chart.display(scale * tick / intervals),
    ];
    final tickSizes = ticks.map(measure).toList();
    final axisWidth = tickSizes.fold(
      52.0,
      (width, size) => math.max(width, size.width.ceilToDouble() + 3),
    );
    final plotHeight = math.max(
      144.0,
      tickSizes.fold(0.0, (height, size) => height + size.height + 2),
    );
    final labels = [
      for (final point in points)
        _axisLabel(context, point.label),
    ];
    final minCell = labels.fold(
      54.0,
      (width, label) =>
          math.max(width, measure(label).width.ceilToDouble() + 8),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: axisWidth,
          height: plotHeight,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [for (final tick in ticks) Text(tick, style: axisStyle)],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = math.max(
                constraints.maxWidth,
                points.length * minCell,
              );
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: width,
                  child: Column(
                    children: [
                      SizedBox(
                        height: plotHeight,
                        child: CustomPaint(
                          painter: _DashboardAxisPainter(
                            points,
                            _kind,
                            scale,
                            intervals,
                            active,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (index, point) in points.indexed)
                                Expanded(
                                  child: Semantics(
                                    identifier: 'dashboard-chart-point-$index',
                                    selected: _selected == index,
                                    child: Tooltip(
                                      preferBelow: false,
                                      decoration: BoxDecoration(
                                        color: _adminRail,
                                        borderRadius: BorderRadius.circular(8),
                                        boxShadow: _adminShadow,
                                      ),
                                      textStyle: const TextStyle(
                                        color: _adminRailText,
                                        fontSize: 13,
                                      ),
                                      message:
                                          '${chart.label} · ${_pointText(point)}',
                                      child: InkWell(
                                        onHover: (hovered) =>
                                            _hover(hovered ? index : null),
                                        onTap: () =>
                                            setState(() => _selected = index),
                                        focusColor: const Color(0x33249161),
                                        child: const SizedBox.expand(),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          for (var index = 0; index < labels.length; index++)
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _selected = index),
                                child: Text(
                                  labels[index],
                                  textAlign: TextAlign.center,
                                  style: axisStyle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _axisLabel(BuildContext context, String label) {
    final date = DateTime.tryParse(label);
    if (date != null && label.length == 10) {
      final locale = MaterialLocalizations.of(context);
      return locale.formatShortMonthDay(date);
    }
    return label;
  }
}

class _DashboardAxisPainter extends CustomPainter {
  _DashboardAxisPainter(
    this.points,
    this.kind,
    this.maximum,
    this.intervals,
    this.active,
  );

  final List<_DashboardPoint> points;
  final _DashboardPlotKind kind;
  final double maximum;
  final int intervals;
  final int active;

  @override
  void paint(Canvas canvas, Size size) {
    final top = 8.0;
    final bottom = size.height - 8;
    final cell = size.width / points.length;
    Offset position(int index, num value) => Offset(
      cell * (index + .5),
      bottom - (bottom - top) * (value / maximum).clamp(0, 1),
    );
    for (var tick = 0; tick <= intervals; tick++) {
      final y = top + (bottom - top) * tick / intervals;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()..color = tick == intervals ? _border : const Color(0xFFE8EFEA),
      );
    }
    final activeX = position(active, 0).dx;
    canvas.drawLine(
      Offset(activeX, top),
      Offset(activeX, bottom),
      Paint()
        ..color = const Color(0xFF9CC6AE)
        ..strokeWidth = 1.3,
    );

    if (kind == _DashboardPlotKind.line) {
      final coordinates = [
        for (final (index, point) in points.indexed)
          position(index, point.value),
      ];
      final line = Path()..moveTo(coordinates.first.dx, coordinates.first.dy);
      for (final point in coordinates.skip(1)) {
        line.lineTo(point.dx, point.dy);
      }
      final area = Path.from(line)
        ..lineTo(coordinates.last.dx, bottom)
        ..lineTo(coordinates.first.dx, bottom)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x4716865A), Color(0x0816865A)],
          ).createShader(Offset.zero & size),
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = _accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawCircle(coordinates[active], 6, Paint()..color = _surface);
      canvas.drawCircle(coordinates[active], 4, Paint()..color = _accent);
      return;
    }

    for (final (index, point) in points.indexed) {
      final compared = point.comparison;
      final w = math.min(cell / (compared == null ? 2 : 3), 17.0);
      final center = position(index, point.value);
      void bar(double x, double y, Color color) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(x - w / 2, y, x + w / 2, bottom),
            const Radius.circular(3),
          ),
          Paint()..color = color.withValues(alpha: index == active ? 1 : .76),
        );
      }

      bar(center.dx - (compared == null ? 0 : w * .57), center.dy, _accent);
      if (compared != null) {
        bar(
          center.dx + w * .57,
          position(index, compared).dy,
          _DashboardPlotState._comparison,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashboardAxisPainter old) =>
      old.points != points ||
      old.kind != kind ||
      old.maximum != maximum ||
      old.intervals != intervals ||
      old.active != active;
}

class _DashboardRingPainter extends CustomPainter {
  _DashboardRingPainter(this.points, this.colors, this.total, this.active);
  final List<_DashboardPoint> points;
  final List<Color> colors;
  final num total;
  final int active;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = (Offset.zero & size).deflate(15);
    var start = -math.pi / 2;
    for (final (index, point) in points.indexed) {
      final sweep = 2 * math.pi * point.value / total;
      canvas.drawArc(
        ring,
        start,
        sweep,
        false,
        Paint()
          ..color = colors[index]
          ..strokeWidth = index == active ? 18 : 14
          ..style = PaintingStyle.stroke,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DashboardRingPainter old) =>
      old.points != points || old.active != active;
}
