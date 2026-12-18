import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:glucosee/models/user_model.dart';
import 'package:glucosee/services/food_log_service.dart';

/// Membuat laporan PDF riwayat gula darah + log makanan, untuk dibagikan
/// ke nakes (WhatsApp, email, dll.) lewat menu share bawaan HP.
class GlucoseReportService {
  static const double _low = 70;
  static const double _high = 140;

  static final _blue = PdfColor.fromHex('#3b82a6');
  static final _lightBlue = PdfColor.fromHex('#e8f2f7');

  static Future<void> shareReport({
    required UserModel? patient,
    required DateTime from,
    required DateTime to,
    required List<Map<String, dynamic>> glucoseRecords,
    required List<Map<String, dynamic>> foodLogs,
  }) async {
    final bytes = await buildReport(
      patient: patient,
      from: from,
      to: to,
      glucoseRecords: glucoseRecords,
      foodLogs: foodLogs,
    );
    final name = _safeFileName(patient?.name ?? 'pasien');
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'laporan-gula-darah-$name-${DateFormat('yyyyMMdd').format(to)}.pdf',
    );
  }

  static Future<Uint8List> buildReport({
    required UserModel? patient,
    required DateTime from,
    required DateTime to,
    required List<Map<String, dynamic>> glucoseRecords,
    required List<Map<String, dynamic>> foodLogs,
  }) async {
    final dateFmt = DateFormat('d MMM yyyy', 'id_ID');
    final records = [...glucoseRecords]
      ..sort((a, b) => _t(a, 'check_time').compareTo(_t(b, 'check_time')));
    final foods = [...foodLogs]..sort((a, b) => _t(a, 'eaten_at').compareTo(_t(b, 'eaten_at')));

    final levels = records.map(_level).toList();
    final avg = levels.isEmpty ? 0.0 : levels.reduce((a, b) => a + b) / levels.length;
    final maxL = levels.isEmpty ? 0.0 : levels.reduce((a, b) => a > b ? a : b);
    final minL = levels.isEmpty ? 0.0 : levels.reduce((a, b) => a < b ? a : b);
    final high = levels.where((l) => l > _high).length;
    final low = levels.where((l) => l < _low).length;
    final inRange = levels.length - high - low;
    final pctIn = levels.isEmpty ? 0.0 : inRange * 100 / levels.length;
    final totalCarbs = foods.fold(0.0, (s, f) => s + _carbs(f));
    final foodDays = foods.map((f) => _day(_t(f, 'eaten_at'))).toSet().length;

    final doc = pw.Document(
      title: 'Laporan Gula Darah ${patient?.name ?? ''}',
      author: 'GluCare',
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (ctx) => ctx.pageNumber == 1
            ? pw.SizedBox()
            : pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 8),
                child: pw.Text(
                  _s('Laporan Gula Darah - ${patient?.name ?? '-'}'),
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                ),
              ),
        footer: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              _s('Dibuat dari aplikasi GluCare, ${DateFormat('d MMM yyyy HH:mm', 'id_ID').format(DateTime.now())}'),
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
            pw.Text('Hal. ${ctx.pageNumber}/${ctx.pagesCount}',
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
          ],
        ),
        build: (ctx) => [
          // judul
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(color: _blue, borderRadius: pw.BorderRadius.circular(8)),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Laporan Gula Darah',
                    style: pw.TextStyle(
                        fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
                pw.SizedBox(height: 4),
                pw.Text(_s('Periode ${dateFmt.format(from)} - ${dateFmt.format(to)}'),
                    style: const pw.TextStyle(fontSize: 11, color: PdfColors.white)),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          // identitas pasien
          _infoTable([
            ['Nama', patient?.name ?? '-'],
            ['Tipe diabetes', patient?.diabetesType ?? '-'],
            if (patient?.birthDate != null)
              ['Tanggal lahir', dateFmt.format(patient!.birthDate!)],
            if (patient?.gender != null) ['Jenis kelamin', patient!.gender!],
            if (patient?.phone != null) ['No. HP', patient!.phone!],
          ]),
          pw.SizedBox(height: 16),

          // ringkasan
          _sectionTitle('Ringkasan'),
          pw.Row(
            children: [
              _statBox('Rata-rata', levels.isEmpty ? '-' : '${avg.toStringAsFixed(0)} mg/dL'),
              _statBox('Tertinggi', levels.isEmpty ? '-' : '${_n(maxL)} mg/dL'),
              _statBox('Terendah', levels.isEmpty ? '-' : '${_n(minL)} mg/dL'),
              _statBox('Dalam target', levels.isEmpty ? '-' : '${pctIn.toStringAsFixed(0)}%'),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            _s('${levels.length} kali pengecekan: $inRange normal (${_low.toInt()}-${_high.toInt()} mg/dL), '
                '$high tinggi, $low rendah. '
                '${foodDays == 0 ? 'Tidak ada catatan makanan.' : 'Rata-rata karbohidrat tercatat ${(totalCarbs / foodDays).toStringAsFixed(0)} g/hari dari $foodDays hari.'}'),
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 16),

          // ringkasan harian
          _sectionTitle('Ringkasan per hari'),
          _dailyTable(records, foods),
          pw.SizedBox(height: 16),

          // detail gula darah
          _sectionTitle('Detail pengecekan gula darah'),
          records.isEmpty
              ? pw.Text('Tidak ada data.', style: const pw.TextStyle(fontSize: 10))
              : _table(
                  headers: ['Tanggal', 'Jam', 'Gula darah', 'Status', 'Keterangan'],
                  flex: [2, 1, 2, 1.5, 5],
                  rows: records.map((r) {
                    final t = _t(r, 'check_time');
                    final level = _level(r);
                    return <String>[
                      DateFormat('d MMM yy', 'id_ID').format(t),
                      DateFormat('HH:mm').format(t),
                      '${_n(level)} mg/dL',
                      (r['condition_status'] as String? ?? '-').toUpperCase(),
                      _firstLine(r['notes'] as String?),
                    ];
                  }).toList(),
                  highlight: records.map((r) {
                    final l = _level(r);
                    return l > _high
                        ? PdfColors.red50
                        : l < _low
                            ? PdfColors.orange50
                            : null;
                  }).toList(),
                ),
          pw.SizedBox(height: 16),

          // detail makanan
          _sectionTitle('Log makanan'),
          foods.isEmpty
              ? pw.Text('Tidak ada catatan makanan.', style: const pw.TextStyle(fontSize: 10))
              : _table(
                  headers: ['Tanggal', 'Jam', 'Waktu makan', 'Makanan', 'Karbo'],
                  flex: [2, 1, 2, 5, 1.5],
                  rows: foods.map((f) {
                    final t = _t(f, 'eaten_at');
                    final portion = f['portion'] as String?;
                    final name = (f['food_name'] as String?) ?? '-';
                    return <String>[
                      DateFormat('d MMM yy', 'id_ID').format(t),
                      DateFormat('HH:mm').format(t),
                      MealType.labels[f['meal_type']] ?? '-',
                      portion == null ? name : '$name ($portion)',
                      '${_n(_carbs(f))} g${f['carb_source'] == 'ai' ? '*' : ''}',
                    ];
                  }).toList(),
                ),
          if (foods.any((f) => f['carb_source'] == 'ai'))
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 4),
              child: pw.Text('* perkiraan karbohidrat oleh AI (AiGlo)',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
            ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Catatan: data dicatat oleh pasien dan/atau nakes melalui aplikasi GluCare. '
            'Angka karbohidrat adalah perkiraan. Laporan ini bukan pengganti pemeriksaan laboratorium.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ],
      ),
    );

    return doc.save();
  }

  // ── helper tampilan ────────────────────────────────────

  static pw.Widget _sectionTitle(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Text(text,
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: _blue)),
      );

  static pw.Widget _infoTable(List<List<String>> rows) => pw.Table(
        columnWidths: const {0: pw.FixedColumnWidth(100), 1: pw.FlexColumnWidth()},
        children: rows
            .map((r) => pw.TableRow(children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 2),
                    child: pw.Text(_s(r[0]),
                        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 2),
                    child: pw.Text(_s(r[1]),
                        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                  ),
                ]))
            .toList(),
      );

  static pw.Widget _statBox(String label, String value) => pw.Expanded(
        child: pw.Container(
          margin: const pw.EdgeInsets.only(right: 6),
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(color: _lightBlue, borderRadius: pw.BorderRadius.circular(6)),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
              pw.SizedBox(height: 2),
              pw.Text(value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            ],
          ),
        ),
      );

  static pw.Widget _table({
    required List<String> headers,
    required List<double> flex,
    required List<List<String>> rows,
    List<PdfColor?>? highlight,
  }) {
    pw.Widget cell(String text, {bool bold = false, PdfColor? color}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: pw.Text(_s(text),
              style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                  color: color)),
        );

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: {for (var i = 0; i < flex.length; i++) i: pw.FlexColumnWidth(flex[i])},
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _blue),
          repeat: true,
          children: headers.map((h) => cell(h, bold: true, color: PdfColors.white)).toList(),
        ),
        for (var i = 0; i < rows.length; i++)
          pw.TableRow(
            decoration: highlight?[i] != null ? pw.BoxDecoration(color: highlight![i]) : null,
            children: rows[i].map((c) => cell(c)).toList(),
          ),
      ],
    );
  }

  static pw.Widget _dailyTable(
      List<Map<String, dynamic>> records, List<Map<String, dynamic>> foods) {
    final days = <DateTime>{
      ...records.map((r) => _day(_t(r, 'check_time'))),
      ...foods.map((f) => _day(_t(f, 'eaten_at'))),
    }.toList()
      ..sort();
    if (days.isEmpty) {
      return pw.Text('Tidak ada data.', style: const pw.TextStyle(fontSize: 10));
    }

    final rows = days.map((d) {
      final lv = records.where((r) => _day(_t(r, 'check_time')) == d).map(_level).toList();
      final carbs = foods
          .where((f) => _day(_t(f, 'eaten_at')) == d)
          .fold(0.0, (s, f) => s + _carbs(f));
      final hasFood = foods.any((f) => _day(_t(f, 'eaten_at')) == d);
      return [
        DateFormat('EEE, d MMM', 'id_ID').format(d),
        '${lv.length}',
        lv.isEmpty ? '-' : (lv.reduce((a, b) => a + b) / lv.length).toStringAsFixed(0),
        lv.isEmpty ? '-' : _n(lv.reduce((a, b) => a < b ? a : b)),
        lv.isEmpty ? '-' : _n(lv.reduce((a, b) => a > b ? a : b)),
        hasFood ? '${carbs.toStringAsFixed(0)} g' : '-',
      ];
    }).toList();

    return _table(
      headers: ['Hari', 'Cek', 'Rata-rata', 'Min', 'Maks', 'Total karbo'],
      flex: [3, 1, 2, 1.5, 1.5, 2],
      rows: rows,
    );
  }

  // ── helper data ────────────────────────────────────────

  static DateTime _t(Map<String, dynamic> r, String key) => DateTime.parse(r[key]).toLocal();
  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);
  static double _level(Map<String, dynamic> r) => (r['glucose_level'] as num).toDouble();
  static double _carbs(Map<String, dynamic> f) => (f['carbs_g'] as num?)?.toDouble() ?? 0;
  static String _n(double v) => v.toStringAsFixed(v % 1 == 0 ? 0 : 1);

  static String _firstLine(String? notes) {
    if (notes == null || notes.trim().isEmpty) return '-';
    final oneLine = notes.trim().replaceAll(RegExp(r'\s*\n+\s*'), '; ');
    return oneLine.length > 120 ? '${oneLine.substring(0, 117)}...' : oneLine;
  }

  /// Font bawaan PDF hanya mendukung karakter Latin-1, jadi karakter lain
  /// (emoji, bullet, dsb.) diganti/dibuang supaya pembuatan PDF tidak gagal.
  static String _s(String text) {
    final replaced = text
        .replaceAll('•', '-')
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('…', '...');
    return String.fromCharCodes(replaced.runes.where((c) => c == 0x0A || (c >= 0x20 && c <= 0xFF)));
  }

  static String _safeFileName(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
}
