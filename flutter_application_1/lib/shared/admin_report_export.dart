part of '../main.dart';

class _AdminReportExport {
  _AdminReportExport({
    required this.name,
    required this.title,
    required this.worksheet,
    required this.period,
    required this.filters,
    required this.headers,
    required this.rows,
    this.dateOnlyColumns = const {},
  });

  final String name, title, worksheet, period, filters;
  final List<String> headers;
  final List<List<Object?>> rows;
  final Set<int> dateOnlyColumns;
  final DateTime generatedAt = DateTime.now().toUtc();

  String get _filename => 'ecosort-$name-${_dashboardDate(generatedAt)}';
  String get _brandedTitle => 'EcoSort | $title';
  String get _filterLine => filters.isEmpty ? 'None' : filters;
  String get _generated => generatedAt.toIso8601String();

  List<List<String>> get _textRows => [
    for (final row in rows)
      [
        for (final (index, value) in row.indexed)
          switch (value) {
            DateTime() =>
              dateOnlyColumns.contains(index)
                  ? _dashboardDate(value.toUtc())
                  : value.toUtc().toIso8601String(),
            _ => value?.toString() ?? '',
          },
      ],
  ];

  Future<void> download(BuildContext context, {required bool workbook}) async {
    try {
      if (workbook) {
        final filename = '$_filename.xlsx';
        final bytes = buildAdminExportWorkbook(
          worksheet: worksheet,
          title: _brandedTitle,
          generatedAt: generatedAt,
          reportContext: 'Reporting period: $period',
          reportFilters: 'Applied filters: $_filterLine',
          headers: headers,
          rows: rows,
          dateOnlyColumns: dateOnlyColumns,
        );
        _notice(
          context,
          downloadSpreadsheetWorkbook(filename, bytes)
              ? 'Excel download started. $filename'
              : 'Open Web Admin in a browser to download Excel.',
        );
        return;
      }
      List<Object?> metadata(List<Object?> values) => [
        ...values,
        ...List<Object?>.filled(headers.length - values.length, null),
      ];
      final csv = _analyticsCsv([
        metadata([_brandedTitle]),
        metadata(['Date range', period]),
        metadata(['Generated (UTC)', _generated]),
        metadata(['Filters', _filterLine]),
        metadata(['Exported records', rows.length]),
        headers,
        ..._textRows,
      ]);
      final filename = '$_filename.csv';
      if (downloadAnalyticsCsv(filename, csv)) {
        _notice(context, 'CSV download started. $filename');
      } else {
        await _copyPlayerText(context, csv, 'Report CSV');
      }
    } on Exception {
      if (context.mounted) {
        _notice(context, 'The report could not be exported. Please try again.');
      }
    }
  }

  void print(BuildContext context) {
    if (printAnalyticsTable(
      _brandedTitle,
      'Reporting period: $period\nGenerated (UTC): $_generated\n'
      'Applied filters: $_filterLine\nExported records: ${rows.length}',
      headers,
      [
        for (final row in rows)
          [
            for (final (index, value) in row.indexed)
              switch (value) {
                DateTime() =>
                  dateOnlyColumns.contains(index)
                      ? _dashboardDate(value.toUtc())
                      : '${value.toUtc().toIso8601String().substring(0, 19).replaceFirst('T', ' ')} UTC',
                _ => value?.toString() ?? '',
              },
          ],
      ],
    )) {
      return;
    }
    _notice(context, 'Print Report requires Web Admin in a browser.');
  }

  void _notice(BuildContext context, String message) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }
}
