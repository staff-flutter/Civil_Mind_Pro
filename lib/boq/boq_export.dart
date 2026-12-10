import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'boq_models.dart';

/// "v1 — Draft" contains characters that are unsafe in file names.
String _safe(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_');

String boqFileName(BoqDraft d, String ext) =>
    'BOQ_${_safe(d.project.code)}_${_safe(d.version)}.$ext';

/// The default PDF font has no em dash or ₹ glyph, so plain ASCII is used.
String _ascii(String s) => s.replaceAll('—', '-').replaceAll('₹', 'Rs.');

String _n(double? v) => v == null ? '-' : v.toStringAsFixed(2);

String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

// ───────────── PDF ─────────────
Future<Uint8List> buildBoqPdf(BoqDraft d) async {
  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (_) => [
        pw.Text(_ascii(d.project.name),
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 2),
        pw.Text('${_ascii(d.project.code)}  |  ${_ascii(d.version)}  |  '
            '${_date(d.generatedDate)}  |  '
            '${d.status.name[0].toUpperCase()}${d.status.name.substring(1)}'),
        pw.SizedBox(height: 14),
        for (final r in d.results) ...[
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('${_ascii(r.categoryName)}  (${_ascii(r.isCode)})',
                  style: pw.TextStyle(fontSize: 12.5, fontWeight: pw.FontWeight.bold)),
              pw.Text('Rs. ${r.subtotal.round()}',
                  style: pw.TextStyle(fontSize: 12.5, fontWeight: pw.FontWeight.bold)),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.TableHelper.fromTextArray(
            headers: ['#', 'Description', 'Unit', 'Qty', 'Rate (Rs.)', 'Amount (Rs.)', 'IS Ref'],
            data: [
              for (var i = 0; i < r.items.length; i++)
                [
                  '${i + 1}',
                  _ascii(r.items[i].description),
                  _ascii(r.items[i].unit),
                  _n(r.items[i].qty),
                  _n(r.items[i].rate),
                  r.items[i].amount.toStringAsFixed(2),
                  _ascii(r.items[i].isRef),
                ],
            ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8.5),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellAlignments: {
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
              5: pw.Alignment.centerRight,
            },
            columnWidths: {
              0: const pw.FixedColumnWidth(22),
              1: const pw.FlexColumnWidth(3.2),
              2: const pw.FixedColumnWidth(34),
              3: const pw.FixedColumnWidth(50),
              4: const pw.FixedColumnWidth(54),
              5: const pw.FixedColumnWidth(62),
              6: const pw.FlexColumnWidth(1.4),
            },
          ),
          pw.SizedBox(height: 14),
        ],
        pw.Divider(),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text('Grand total: Rs. ${d.grandTotal.round()}',
              style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          'Estimate based on standard IS code formulas. Actual quantities may vary. '
              'Have a licensed civil/structural engineer verify before procurement and construction.',
          style: const pw.TextStyle(fontSize: 8),
        ),
      ],
    ),
  );
  return doc.save();
}

// ───────────── Excel ─────────────
CellValue _num(double? v) => v == null ? TextCellValue('-') : DoubleCellValue(v);

Uint8List buildBoqExcel(BoqDraft d) {
  final excel = Excel.createExcel();
  excel.rename('Sheet1', 'BOQ');
  final sh = excel['BOQ'];

  sh.appendRow([TextCellValue(d.project.name)]);
  sh.appendRow([TextCellValue('${d.project.code} | ${d.version} | ${_date(d.generatedDate)}')]);
  sh.appendRow([]);

  for (final r in d.results) {
    sh.appendRow([TextCellValue('${r.categoryName} (${r.isCode})')]);
    sh.appendRow([
      for (final h in ['#', 'Description', 'Unit', 'Quantity', 'Rate (₹)', 'Amount (₹)', 'IS Ref'])
        TextCellValue(h),
    ]);
    for (var i = 0; i < r.items.length; i++) {
      final it = r.items[i];
      sh.appendRow([
        IntCellValue(i + 1),
        TextCellValue(it.description),
        TextCellValue(it.unit),
        _num(it.qty),
        _num(it.rate),
        DoubleCellValue(it.amount),
        TextCellValue(it.isRef),
      ]);
    }
    sh.appendRow([
      TextCellValue(''), TextCellValue(''), TextCellValue(''), TextCellValue(''),
      TextCellValue(''), TextCellValue('Category total'),
      DoubleCellValue(r.subtotal),
    ]);
    sh.appendRow([]);
  }
  sh.appendRow([
    TextCellValue(''), TextCellValue(''), TextCellValue(''), TextCellValue(''),
    TextCellValue(''), TextCellValue('GRAND TOTAL'),
    DoubleCellValue(d.grandTotal),
  ]);

  return Uint8List.fromList(excel.encode()!);
}