import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

bool printReportPage() {
  web.window.print();
  return true;
}

bool downloadAnalyticsCsv(String filename, String csv) {
  final blob = web.Blob(
    ['\uFEFF$csv'.toJS].toJS,
    web.BlobPropertyBag(type: 'text/csv;charset=utf-8'),
  );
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
      @page {size: landscape; margin: 15mm}
      body {font: 11pt system-ui; color: #102a22}
      h1 {font-size: 19pt}
      table {border-collapse: collapse; width: 100%}
      thead {display: table-header-group}
      tr {break-inside: avoid}
      td, th {border: 1px solid #bac9c0; padding: 5px; text-align: left; overflow-wrap: anywhere}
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
    ..width = '0'
    ..height = '0'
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
