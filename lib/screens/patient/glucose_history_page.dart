import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:glucosee/theme/app_theme.dart';
import 'package:glucosee/services/auth_service.dart';
import 'package:glucosee/services/patient_service.dart';
import 'package:glucosee/services/food_log_service.dart';
import 'package:glucosee/services/glucose_report_service.dart';
import 'package:glucosee/screens/patient/self_glucose_input_page.dart';
import 'package:glucosee/screens/patient/add_food_log_page.dart';

class GlucoseHistoryPage extends StatefulWidget {
  const GlucoseHistoryPage({super.key});

  @override
  State<GlucoseHistoryPage> createState() => _GlucoseHistoryPageState();
}

enum _ListTab { glucose, food }

class _GlucoseHistoryPageState extends State<GlucoseHistoryPage> {
  static const double _low = 70;
  static const double _high = 140;

  int _rangeDays = 7;
  _ListTab _tab = _ListTab.glucose;

  late DateTime _rangeStart;
  List<Map<String, dynamic>> _records = []; // urut lama → baru
  List<Map<String, dynamic>> _foods = []; // urut lama → baru
  bool _foodAvailable = true;
  bool _loading = true;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final now = DateTime.now();
    _rangeStart = DateTime(now.year, now.month, now.day).subtract(Duration(days: _rangeDays - 1));

    final records = await PatientService.getGlucoseRecordsSince(_rangeStart);
    List<Map<String, dynamic>> foods = [];
    var foodAvailable = true;
    try {
      foods = await FoodLogService.getFoodLogsSince(_rangeStart);
    } catch (e) {
      // tabel food_logs belum dibuat → grafik tetap jalan tanpa data makanan
      debugPrint('food_logs belum tersedia: $e');
      foodAvailable = false;
    }

    if (!mounted) return;
    setState(() {
      _records = records;
      _foods = foods;
      _foodAvailable = foodAvailable;
      _loading = false;
    });
  }

  DateTime _time(Map<String, dynamic> r, String key) => DateTime.parse(r[key]).toLocal();
  double _level(Map<String, dynamic> r) => (r['glucose_level'] as num).toDouble();
  double _carbs(Map<String, dynamic> f) => (f['carbs_g'] as num?)?.toDouble() ?? 0;
  double _x(DateTime t) => t.difference(_rangeStart).inMinutes / 60.0;

  Color _conditionColor(String? c) {
    switch (c) {
      case 'tinggi': return Colors.red;
      case 'rendah': return Colors.orange;
      default: return Colors.green;
    }
  }

  IconData _conditionIcon(String? c) {
    switch (c) {
      case 'tinggi': return Icons.arrow_upward;
      case 'rendah': return Icons.arrow_downward;
      default: return Icons.check_circle;
    }
  }

  String _fmtNum(double v) => v.toStringAsFixed(v % 1 == 0 ? 0 : 1);

  /// Hasil cek gula darah pertama 1–3 jam setelah makan, kalau ada.
  Map<String, dynamic>? _glucoseAfterMeal(Map<String, dynamic> food) {
    final eaten = _time(food, 'eaten_at');
    for (final r in _records) {
      final diff = _time(r, 'check_time').difference(eaten).inMinutes;
      if (diff >= 60 && diff <= 180) return r;
    }
    return null;
  }

  Future<void> _openAdd() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.water_drop, color: Colors.red),
              title: const Text('Catat gula darah'),
              subtitle: const Text('Hasil cek glukometer di rumah'),
              onTap: () => Navigator.pop(ctx, 'glucose'),
            ),
            ListTile(
              leading: Icon(Icons.restaurant, color: Colors.orange.shade700),
              title: const Text('Catat makanan'),
              subtitle: const Text('Lengkap dengan perkiraan karbohidrat'),
              onTap: () => Navigator.pop(ctx, 'food'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => choice == 'glucose' ? const SelfGlucoseInputPage() : const AddFoodLogPage(),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _exportPdf() async {
    setState(() => _exporting = true);
    try {
      await GlucoseReportService.shareReport(
        patient: AuthService.currentUser,
        from: _rangeStart,
        to: DateTime.now(),
        glucoseRecords: _records,
        foodLogs: _foods,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Gagal membuat PDF: $e'),
        backgroundColor: Colors.red,
      ));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        title: const Text('Riwayat Gula Darah'),
        backgroundColor: AppColors.primaryBlue,
        actions: [
          IconButton(
            tooltip: 'Ekspor laporan PDF',
            icon: _exporting
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.picture_as_pdf),
            onPressed: _loading || _exporting || _records.isEmpty ? null : _exportPdf,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAdd,
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 90),
                children: [
                  _buildRangeSelector(),
                  _buildSummary(),
                  _buildChartCard(),
                  _buildTabSelector(),
                  ..._tab == _ListTab.glucose ? _buildGlucoseList() : _buildFoodList(),
                ],
              ),
            ),
    );
  }

  Widget _buildRangeSelector() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [7, 30]
            .map((d) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('$d hari'),
                    selected: _rangeDays == d,
                    selectedColor: AppColors.primaryBlue.withValues(alpha: 0.2),
                    onSelected: (_) {
                      if (_rangeDays == d) return;
                      setState(() => _rangeDays = d);
                      _load();
                    },
                  ),
                ))
            .toList(),
      ),
    );
  }

  Widget _buildSummary() {
    final levels = _records.map(_level).toList();
    final avg = levels.isEmpty ? null : levels.reduce((a, b) => a + b) / levels.length;
    final inRange = levels.where((l) => l >= _low && l <= _high).length;
    final pct = levels.isEmpty ? null : inRange * 100 / levels.length;
    final totalCarbs = _foods.fold(0.0, (s, f) => s + _carbs(f));
    final carbDays = _foods
        .map((f) {
          final t = _time(f, 'eaten_at');
          return DateTime(t.year, t.month, t.day);
        })
        .toSet()
        .length;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _summaryItem('Rata-rata', avg == null ? '-' : '${avg.toStringAsFixed(0)} mg/dL'),
          _summaryItem('Dalam target', pct == null ? '-' : '${pct.toStringAsFixed(0)}%'),
          _summaryItem('Pengecekan', '${_records.length}x'),
          _summaryItem('Karbo/hari',
              carbDays == 0 ? '-' : '${(totalCarbs / carbDays).toStringAsFixed(0)} g'),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ],
    );
  }

  Widget _buildChartCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 8, bottom: 12),
            child: Text('Gula darah & waktu makan',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          SizedBox(
            height: 230,
            child: _records.isEmpty && _foods.isEmpty
                ? const Center(
                    child: Text('Belum ada data di periode ini',
                        style: TextStyle(color: Colors.grey)))
                : _buildChart(),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              _legend(Colors.green, 'Normal'),
              _legend(Colors.red, 'Tinggi'),
              _legend(Colors.orange, 'Rendah'),
              _legend(Colors.orange.shade300, 'Makan (g karbo)', dashed: true),
            ],
          ),
          if (!_foodAvailable)
            const Padding(
              padding: EdgeInsets.only(top: 6, left: 8),
              child: Text(
                'Data makanan belum bisa dimuat (tabel food_logs belum dibuat).',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _legend(Color c, String label, {bool dashed = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        dashed
            ? Container(width: 2, height: 12, color: c)
            : Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
      ],
    );
  }

  Widget _buildChart() {
    final maxX = _x(DateTime.now());
    final levels = _records.map(_level).toList();
    final maxLevel = levels.isEmpty ? _high : levels.reduce(math.max);
    final minLevel = levels.isEmpty ? _low : levels.reduce(math.min);
    final maxY = (math.max(220.0, maxLevel + 20) / 20).ceil() * 20.0;
    final minY = (math.max(0.0, math.min(40.0, minLevel - 20)) / 20).floor() * 20.0;
    final dayInterval = _rangeDays <= 7 ? 24.0 : 24.0 * 5;
    final showFoodLabels = _rangeDays <= 7;

    final spots = _records.map((r) => FlSpot(_x(_time(r, 'check_time')), _level(r))).toList();

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: maxX,
        minY: minY,
        maxY: maxY,
        clipData: const FlClipData.all(),
        gridData: FlGridData(
          drawVerticalLine: true,
          verticalInterval: 24,
          horizontalInterval: 40,
          getDrawingHorizontalLine: (_) => FlLine(color: Colors.grey.shade200, strokeWidth: 1),
          getDrawingVerticalLine: (_) => FlLine(color: Colors.grey.shade100, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        rangeAnnotations: RangeAnnotations(
          horizontalRangeAnnotations: [
            HorizontalRangeAnnotation(
              y1: _low,
              y2: _high,
              color: Colors.green.withValues(alpha: 0.07),
            ),
          ],
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            for (final y in [_low, _high])
              HorizontalLine(
                y: y,
                color: Colors.green.withValues(alpha: 0.5),
                strokeWidth: 1,
                dashArray: [4, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  style: const TextStyle(fontSize: 9, color: Colors.green),
                  labelResolver: (l) => l.y.toStringAsFixed(0),
                ),
              ),
          ],
          verticalLines: [
            for (final f in _foods)
              VerticalLine(
                x: _x(_time(f, 'eaten_at')),
                color: Colors.orange.shade300,
                strokeWidth: 1.5,
                dashArray: [3, 3],
                label: VerticalLineLabel(
                  show: showFoodLabels,
                  alignment: Alignment.topCenter,
                  padding: const EdgeInsets.only(bottom: 2),
                  style: TextStyle(fontSize: 9, color: Colors.orange.shade800, fontWeight: FontWeight.bold),
                  labelResolver: (_) => '${_carbs(f).toStringAsFixed(0)}g',
                ),
              ),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: 40,
              getTitlesWidget: (v, meta) => SideTitleWidget(
                meta: meta,
                child: Text(v.toStringAsFixed(0),
                    style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: dayInterval,
              getTitlesWidget: (v, meta) {
                if (v > maxX - 6 && v != 0 && (v % dayInterval) != 0) return const SizedBox();
                final t = _rangeStart.add(Duration(minutes: (v * 60).round()));
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    DateFormat(_rangeDays <= 7 ? 'E\nd' : 'd/M', 'id_ID').format(t),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 9, color: Colors.grey),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => Colors.black87,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (touched) => touched.map((s) {
              final t = _rangeStart.add(Duration(minutes: (s.x * 60).round()));
              return LineTooltipItem(
                '${_fmtNum(s.y)} mg/dL\n',
                const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                children: [
                  TextSpan(
                    text: DateFormat('E d MMM, HH:mm', 'id_ID').format(t),
                    style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.normal),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: false,
            color: AppColors.primaryBlue,
            barWidth: 2,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, _, __, ___) => FlDotCirclePainter(
                radius: 3.5,
                color: spot.y > _high
                    ? Colors.red
                    : spot.y < _low
                        ? Colors.orange
                        : Colors.green,
                strokeWidth: 1.5,
                strokeColor: Colors.white,
              ),
            ),
            belowBarData: BarAreaData(show: false),
          ),
        ],
      ),
    );
  }

  Widget _buildTabSelector() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: SegmentedButton<_ListTab>(
        segments: [
          ButtonSegment(
            value: _ListTab.glucose,
            icon: const Icon(Icons.water_drop, size: 18),
            label: Text('Gula darah (${_records.length})'),
          ),
          ButtonSegment(
            value: _ListTab.food,
            icon: const Icon(Icons.restaurant, size: 18),
            label: Text('Makanan (${_foods.length})'),
          ),
        ],
        selected: {_tab},
        onSelectionChanged: (s) => setState(() => _tab = s.first),
      ),
    );
  }

  List<Widget> _buildGlucoseList() {
    if (_records.isEmpty) {
      return [_emptyState(Icons.water_drop_outlined, 'Belum ada data pemeriksaan di periode ini')];
    }
    final myId = AuthService.currentUser?.id;
    return _records.reversed.map((r) {
      final level = _level(r);
      final condition = r['condition_status'] as String?;
      final color = _conditionColor(condition);
      final time = _time(r, 'check_time');
      final bySelf = r['recorded_by'] != null && r['recorded_by'] == myId;
      final notes = r['notes'] as String?;

      return Card(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(_conditionIcon(condition), color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${_fmtNum(level)} mg/dL',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: color)),
                    Row(
                      children: [
                        Text(condition?.toUpperCase() ?? '-',
                            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w500)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(bySelf ? 'Mandiri' : 'Nakes',
                              style: const TextStyle(fontSize: 10, color: Colors.black54)),
                        ),
                      ],
                    ),
                    if (notes != null && notes.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(notes, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(DateFormat('d MMM').format(time),
                      style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  Text(DateFormat('HH:mm').format(time),
                      style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ],
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildFoodList() {
    if (!_foodAvailable) {
      return [
        _emptyState(Icons.cloud_off,
            'Log makanan belum aktif. Jalankan supabase/fitur_baru.sql di Supabase dulu.'),
      ];
    }
    if (_foods.isEmpty) {
      return [_emptyState(Icons.restaurant, 'Belum ada catatan makanan di periode ini')];
    }
    return _foods.reversed.map((f) {
      final t = _time(f, 'eaten_at');
      final after = _glucoseAfterMeal(f);
      final afterCond = after?['condition_status'] as String?;

      return Card(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.orange.shade50,
                    child: Icon(Icons.restaurant, color: Colors.orange.shade700, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f['food_name'] ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(
                          '${MealType.labels[f['meal_type']] ?? '-'} • ${DateFormat('d MMM, HH:mm', 'id_ID').format(t)}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  Text('${_fmtNum(_carbs(f))} g',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              if (after != null)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _conditionColor(afterCond).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.trending_up, size: 16, color: _conditionColor(afterCond)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Gula darah ${_time(after, 'check_time').difference(t).inMinutes ~/ 60} jam '
                          'setelahnya: ${_fmtNum(_level(after))} mg/dL',
                          style: TextStyle(fontSize: 12, color: _conditionColor(afterCond)),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    }).toList();
  }

  Widget _emptyState(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 32),
      child: Column(
        children: [
          Icon(icon, size: 48, color: Colors.grey),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}
