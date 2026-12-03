import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

bool downloadAnalyticsCsv(String filename, String csv) =>
    _downloadFile(filename, '\uFEFF$csv'.toJS, 'text/csv;charset=utf-8');

bool downloadSpreadsheetWorkbook(String filename, Uint8List bytes) =>
    _downloadFile(
      filename,
      bytes.toJS,
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );

bool _downloadFile(String filename, JSAny content, String type) {
  final blob = web.Blob([content].toJS, web.BlobPropertyBag(type: type));
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;
  web.document.body?.appendChild(link);
  link.click();
  link.remove();
  Future<void>.delayed(const Duration(seconds: 5), () {
    web.URL.revokeObjectURL(url);
  });
  return true;
}

bool printAnalyticsTable(
  String title,
  String metadata,
  List<String> columns,
  List<List<String>> rows,
) {
  final body = web.document.body;
  if (body == null) return false;
  const escape = HtmlEscape();
  final html =
      '''
    <!doctype html><html lang="en"><meta charset="utf-8">
    <title>${escape.convert(title)}</title>
    <style>
      @page {size: landscape; margin: 12mm}
      body {font: 9pt system-ui; color: #102a22}
      h1 {font-size: 19pt}
      p {white-space: pre-wrap; overflow-wrap: anywhere}
      table {border-collapse: collapse; width: 100%; table-layout: auto}
      thead {display: table-header-group}
      tr {break-inside: avoid; page-break-inside: avoid}
      td, th {border: 1px solid #bac9c0; padding: 4px; text-align: left; vertical-align: top; overflow-wrap: anywhere}
      th {background: #edf7f0}
    </style>
    <h1>${escape.convert(title)}</h1><p>${escape.convert(metadata)}</p>
    <table><thead><tr>${columns.map((cell) => '<th>${escape.convert(cell)}</th>').join()}</tr></thead>
    <tbody>${rows.isEmpty ? '<tr><td colspan="${columns.length}">No matching records</td></tr>' : rows.map((row) => '<tr>${row.map((cell) => '<td>${escape.convert(cell)}</td>').join()}</tr>').join()}</tbody></table>
    </html>
  ''';
  final frame = web.HTMLIFrameElement()
    ..title = 'Printable EcoSort report'
    ..srcdoc = html.toJS;
  frame.style
    ..position = 'fixed'
    ..left = '-100vw'
    ..width = '100vw'
    ..height = '100vh'
    ..border = '0';
  frame.addEventListener(
    'load',
    ((web.Event event) {
      final target = frame.contentWindow;
      if (target == null) {
        frame.remove();
        return;
      }
      target.addEventListener(
        'afterprint',
        ((web.Event event) {
          frame.remove();
        }).toJS,
      );
      target.focus();
      target.print();
    }).toJS,
  );
  body.appendChild(frame);
  return true;
}
