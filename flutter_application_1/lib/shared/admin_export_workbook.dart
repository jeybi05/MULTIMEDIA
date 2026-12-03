import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';

const _sheetNs = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const _packageNs = 'http://schemas.openxmlformats.org/package/2006';
const _officeNs = 'http://schemas.openxmlformats.org/officeDocument/2006';
const _contentType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml';
const _xml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';

enum _CellStyle {
  normal,
  title,
  metadata,
  heading,
  text,
  number,
  date,
  timestamp,
  alternateText,
  alternateNumber,
  alternateDate,
  alternateTimestamp,
  percentage,
  alternatePercentage,
  decimal,
  alternateDecimal,
}

class ReportPercentage {
  const ReportPercentage(this.points);
  final num points;

  @override
  String toString() => '${points == points.round() ? points.round() : points}%';
}

Uint8List buildAdminExportWorkbook({
  required String worksheet,
  required String title,
  required DateTime generatedAt,
  required List<String> headers,
  required List<List<Object?>> rows,
  Set<int> dateOnlyColumns = const {},
  String? reportContext,
  String? reportFilters,
}) {
  final parts = {
    '[Content_Types].xml':
        '''
<Types xmlns="$_packageNs/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="$_contentType.sheet.main+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="$_contentType.worksheet+xml"/>
  <Override PartName="/xl/styles.xml" ContentType="$_contentType.styles+xml"/>
</Types>''',
    '_rels/.rels':
        '''
<Relationships xmlns="$_packageNs/relationships">
  <Relationship Id="rId1" Type="$_officeNs/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>''',
    'xl/workbook.xml':
        '''
<workbook xmlns="$_sheetNs" xmlns:r="$_officeNs/relationships">
  <bookViews><workbookView/></bookViews>
  <sheets><sheet name="${_escapeXml(worksheet)}" sheetId="1" r:id="rId1"/></sheets>
</workbook>''',
    'xl/_rels/workbook.xml.rels':
        '''
<Relationships xmlns="$_packageNs/relationships">
  <Relationship Id="rId1" Type="$_officeNs/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="$_officeNs/relationships/styles" Target="styles.xml"/>
</Relationships>''',
    'xl/styles.xml': _styles,
    'xl/worksheets/sheet1.xml': _sheet(
      title,
      generatedAt,
      headers,
      rows,
      dateOnlyColumns,
      reportContext,
      reportFilters,
    ),
  };
  final archive = Archive();
  for (final MapEntry(:key, :value) in parts.entries) {
    final bytes = utf8.encode('$_xml$value');
    archive.addFile(ArchiveFile(key, bytes.length, bytes));
  }
  return ZipEncoder().encodeBytes(archive);
}

String _sheet(
  String title,
  DateTime generatedAt,
  List<String> headers,
  List<List<Object?>> rows,
  Set<int> dateOnlyColumns,
  String? reportContext,
  String? reportFilters,
) {
  final details = [?reportContext, ?reportFilters];
  final headerRow = 3 + details.length;
  final firstRow = headerRow + 1;
  final end = _columnName(headers.length - 1);
  final widths = [
    for (final (index, header) in headers.indexed)
      rows
          .fold(index == 0 ? 40 : math.max(15, header.length + 5), (
            width,
            row,
          ) {
            final value = row[index];
            final needed = value is DateTime
                ? dateOnlyColumns.contains(index)
                      ? 19
                      : 31
                : _width(value);
            return math.max(width, needed);
          })
          .clamp(15, 72),
  ];
  final generated = generatedAt
      .toUtc()
      .toIso8601String()
      .substring(0, 19)
      .replaceFirst('T', ' ');
  final xml = StringBuffer('''
<worksheet xmlns="$_sheetNs">
  <sheetViews><sheetView showGridLines="0" workbookViewId="0">
    <pane ySplit="$headerRow" topLeftCell="A$firstRow" activePane="bottomLeft" state="frozen"/>
    <selection pane="bottomLeft" activeCell="A$firstRow" sqref="A$firstRow"/>
  </sheetView></sheetViews>
  <cols>
''');
  for (final (index, width) in widths.indexed) {
    final number = index + 1;
    xml.write(
      '<col min="$number" max="$number" width="$width" customWidth="1"/>',
    );
  }
  xml.write('''
  </cols><sheetData>
  <row r="1" ht="34" customHeight="1">${_cell('A1', title, _CellStyle.title)}</row>
  <row r="2" ht="25" customHeight="1">${_cell('A2', 'Generated $generated UTC  ·  ${rows.length} records', _CellStyle.metadata)}</row>
  ${[for (final (index, detail) in details.indexed) '<row r="${index + 3}" ht="${10 + 16 * (_textWidth(detail) / (widths.reduce((a, b) => a + b) - 4)).ceil()}" customHeight="1">${_cell('A${index + 3}', detail, _CellStyle.metadata)}</row>'].join()}
  <row r="$headerRow" ht="24" customHeight="1">
''');
  for (final (index, header) in headers.indexed) {
    xml.write(
      _cell('${_columnName(index)}$headerRow', header, _CellStyle.heading),
    );
  }
  xml.write('</row>');
  for (final (index, row) in rows.indexed) {
    final number = index + firstRow;
    final height = math.min(
      400,
      5 +
          16 *
              row.indexed.fold(1, (lines, pair) {
                final (column, value) = pair;
                if (value is! String) return lines;
                final capacity = widths[column] - 3;
                final wrapped = value
                    .split('\n')
                    .fold(
                      0,
                      (total, line) =>
                          total +
                          math.max(1, (_textWidth(line) / capacity).ceil()),
                    );
                return math.max(lines, wrapped);
              }),
    );
    xml.write('<row r="$number" ht="$height" customHeight="1">');
    for (final (column, value) in row.indexed) {
      final style = switch (value) {
        ReportPercentage() => _CellStyle.percentage,
        DateTime() =>
          dateOnlyColumns.contains(column)
              ? _CellStyle.date
              : _CellStyle.timestamp,
        num() =>
          value == value.round() ? _CellStyle.number : _CellStyle.decimal,
        _ => _CellStyle.text,
      };
      final stripe = index.isOdd
          ? style == _CellStyle.percentage || style == _CellStyle.decimal
                ? 1
                : _CellStyle.alternateText.index - _CellStyle.text.index
          : 0;
      xml.write(
        _cell(
          '${_columnName(column)}$number',
          value,
          _CellStyle.values[style.index + stripe],
        ),
      );
    }
    xml.write('</row>');
  }
  xml.write('''
  </sheetData>
  <autoFilter ref="A$headerRow:$end${headerRow + rows.length}"/>
  <mergeCells count="${headerRow - 1}">
    ${[for (var row = 1; row < headerRow; row++) '<mergeCell ref="A$row:$end$row"/>'].join()}
  </mergeCells>
</worksheet>''');
  return xml.toString();
}

String _columnName(int index) => String.fromCharCode(65 + index);

int _width(Object? value) {
  if (value is! String) return 0;
  return value
      .split('\n')
      .fold(0, (largest, line) => math.max(largest, _textWidth(line) + 4));
}

// Keep width and wrapped-row estimates consistent for Unicode names.
int _textWidth(String line) =>
    (line.runes.fold(0, (size, code) => size + (code > 0xff ? 2 : 1)) * 1.12)
        .ceil();

String _cell(String address, Object? value, _CellStyle style) {
  final start = '<c r="$address" s="${style.index}"';
  return switch (value) {
    null => '$start/>',
    DateTime() =>
      '$start><v>${value.toUtc().difference(_epoch).inMilliseconds / Duration.millisecondsPerDay}</v></c>',
    ReportPercentage() => '$start><v>${value.points / 100}</v></c>',
    num() => '$start><v>$value</v></c>',
    _ =>
      '$start t="inlineStr"><is><t xml:space="preserve">${_escapeXml(value.toString())}</t></is></c>',
  };
}

final _epoch = DateTime.utc(1899, 12, 30);
final _invalidXml = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\uFFFE\uFFFF]');
final _excelEscapePattern = RegExp(r'_x[0-9a-fA-F]{4}_');

String _escapeXml(String text) => const HtmlEscape(HtmlEscapeMode.attribute)
    .convert(
      text
          .replaceAll(_invalidXml, '')
          .replaceAllMapped(
            _excelEscapePattern,
            (match) => '_x005F${match[0]}',
          ),
    );

final _styles =
    '''
<styleSheet xmlns="$_sheetNs">
  <numFmts count="4">
    <numFmt numFmtId="165" formatCode="dd mmm yyyy"/>
    <numFmt numFmtId="166" formatCode="dd mmm yyyy hh:mm:ss &quot;UTC&quot;"/>
    <numFmt numFmtId="167" formatCode="0.0%"/>
    <numFmt numFmtId="168" formatCode="#,##0.0#"/>
  </numFmts>
  <fonts count="4">
    <font><sz val="11"/><color rgb="FF17372C"/><name val="Calibri"/></font>
    <font><b/><sz val="19"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>
    <font><sz val="11"/><color rgb="FF365B4D"/><name val="Calibri"/></font>
    <font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>
  </fonts>
  <fills count="5">
    <fill><patternFill patternType="none"/></fill>
    <fill><patternFill patternType="gray125"/></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF07513B"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFFFFFFF"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFEDF7F0"/><bgColor indexed="64"/></patternFill></fill>
  </fills>
  <borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>
  <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
  <cellXfs count="${_CellStyle.values.length}">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
    ${_style(font: 1, fill: 2)}
    ${_style(font: 2, fill: 4, wrap: true)}
    ${_style(font: 3, fill: 2)}
    ${[
      for (final fill in [3, 4]) ...[_style(fill: fill, wrap: true), _style(fill: fill, number: 3, align: 'right'), _style(fill: fill, number: 165, align: 'center'), _style(fill: fill, number: 166, align: 'center')],
    ].join()}
    ${_style(fill: 3, number: 167, align: 'right')}
    ${_style(fill: 4, number: 167, align: 'right')}
    ${_style(fill: 3, number: 168, align: 'right')}
    ${_style(fill: 4, number: 168, align: 'right')}
  </cellXfs>
  <cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
</styleSheet>''';

String _style({
  int font = 0,
  required int fill,
  int number = 0,
  String align = 'left',
  bool wrap = false,
}) =>
    '''
<xf numFmtId="$number" fontId="$font" fillId="$fill" borderId="0" xfId="0"
    applyNumberFormat="1" applyFont="1" applyFill="1" applyAlignment="1">
  <alignment horizontal="$align" vertical="center" wrapText="${wrap ? 1 : 0}"/>
</xf>''';
