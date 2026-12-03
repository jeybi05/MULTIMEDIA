import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_application_1/shared/admin_export_workbook.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dashboard workbook separates the period and snapshot metrics', () {
    final bytes = buildAdminExportWorkbook(
      worksheet: 'Dashboard Summary',
      title: 'EcoSort Dashboard Summary',
      generatedAt: DateTime.utc(2026, 12, 3, 9),
      reportContext: 'Reporting period 2026-11-27 to 2026-12-03 (UTC)',
      headers: const ['Metric', 'Value', 'Scope'],
      rows: const [
        ['Active Players', 9, 'Selected reporting period'],
        ['Online Now', 1, 'Live snapshot'],
        ['Online Quiz Accuracy', null, 'Selected reporting period'],
      ],
    );
    final archive = ZipDecoder().decodeBytes(bytes, verify: true);
    final sheet = utf8.decode(
      archive.findFile('xl/worksheets/sheet1.xml')!.content,
    );
    expect(sheet, contains('Reporting period 2026-11-27 to 2026-12-03 (UTC)'));
    expect(sheet, contains('ySplit="4" topLeftCell="A5"'));
    expect(sheet, contains('<autoFilter ref="A4:C7"/>'));
    expect(sheet, contains('<c r="B5" s="5"><v>9</v></c>'));
    expect(sheet, contains('<c r="B6" s="9"><v>1</v></c>'));
    expect(sheet, contains('<c r="B7" s="4"/>'));
    expect(sheet, contains('Live snapshot'));
  });

  test('player workbook keeps formatted dates, text and missing values', () {
    final bytes = buildAdminExportWorkbook(
      worksheet: 'All Players',
      title: 'EcoSort | All Players',
      generatedAt: DateTime.utc(2026, 12, 3, 9),
      dateOnlyColumns: const {6},
      headers: const [
        'Player ID',
        'Player Name',
        'Username',
        'Rank',
        'XP',
        'Presence',
        'Registration Date',
        'Last Activity (UTC)',
      ],
      rows: [
        [
          'P-1',
          '=José & Friends',
          'explorer',
          'Eco Rookie',
          0,
          'Online',
          DateTime.utc(2026, 12, 1),
          DateTime.parse('2026-12-03T12:30:00+08:00'),
        ],
        ['P-2', 'Second Player', 'second', null, null, null, null, null],
      ],
    );
    final archive = ZipDecoder().decodeBytes(bytes, verify: true);
    String part(String name) => utf8.decode(archive.findFile(name)!.content);

    expect(part('xl/workbook.xml'), contains('name="All Players"'));
    final sheet = part('xl/worksheets/sheet1.xml');
    expect(sheet, contains('EcoSort | All Players'));
    expect(sheet, contains('Generated 2026-12-03 09:00:00 UTC  ·  2 records'));
    expect(sheet, contains('state="frozen"'));
    expect(sheet, contains('<autoFilter ref="A3:H5"/>'));
    expect(sheet, contains('width="40"'));
    expect(
      sheet,
      contains('t="inlineStr"><is><t xml:space="preserve">=José &amp; Friends'),
    );
    expect(sheet, isNot(contains('<f>')));
    expect(sheet, contains('<c r="E4" s="5"><v>0</v></c>'));
    expect(sheet, contains('<c r="H4" s="7"><v>46359.1875</v></c>'));
    expect(sheet, contains('<c r="E5" s="8"/>'));
    expect(sheet, contains('<c r="H5" s="8"/>'));
    final styles = part('xl/styles.xml');
    expect(styles, contains('hh:mm:ss &quot;UTC&quot;'));
    expect(styles, contains('rgb="FF07513B"'));
    expect(styles, contains('rgb="FFEDF7F0"'));
  });
}
