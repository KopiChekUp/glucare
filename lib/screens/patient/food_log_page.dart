import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:glucosee/theme/app_theme.dart';
import 'package:glucosee/services/food_log_service.dart';
import 'package:glucosee/screens/patient/add_food_log_page.dart';

/// Daftar makanan 14 hari terakhir, dikelompokkan per hari beserta
/// total karbohidrat hariannya.
class FoodLogPage extends StatefulWidget {
  const FoodLogPage({super.key});

  @override
  State<FoodLogPage> createState() => _FoodLogPageState();
}

class _FoodLogPageState extends State<FoodLogPage> {
  List<Map<String, dynamic>> _logs = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final now = DateTime.now();
      final since = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 13));
      final data = await FoodLogService.getFoodLogsSince(since);
      if (!mounted) return;
      setState(() {
        _logs = data.reversed.toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _add() async {
    final saved = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => const AddFoodLogPage()));
    if (saved == true) _load();
  }

  Future<void> _delete(Map<String, dynamic> log) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: Text('"${log['food_name']}" akan dihapus dari log makanan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await FoodLogService.deleteFoodLog(log['id']);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(title: const Text('Log Makanan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('Catat Makanan'),
      ),
      body: RefreshIndicator(onRefresh: _load, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          const Text(
            'Log makanan belum bisa dimuat. Pastikan tabel food_logs sudah dibuat di Supabase '
            '(jalankan supabase/fitur_baru.sql).',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(_error!, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      );
    }
    if (_logs.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 120),
          Icon(Icons.restaurant, size: 60, color: Colors.grey),
          SizedBox(height: 12),
          Text('Belum ada catatan makanan', textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey)),
          SizedBox(height: 4),
          Text('Catat makananmu supaya pengaruhnya ke gula darah kelihatan di grafik.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      );
    }

    // kelompokkan per hari (data sudah urut terbaru di atas)
    final groups = <DateTime, List<Map<String, dynamic>>>{};
    for (final log in _logs) {
      final t = DateTime.parse(log['eaten_at']).toLocal();
      final day = DateTime(t.year, t.month, t.day);
      groups.putIfAbsent(day, () => []).add(log);
    }

    final today = DateTime.now();
    final todayKey = DateTime(today.year, today.month, today.day);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        for (final entry in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 6),
            child: Row(
              children: [
                Text(
                  entry.key == todayKey
                      ? 'Hari ini'
                      : DateFormat('EEEE, d MMM', 'id_ID').format(entry.key),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Text(
                  'Total ${_sumCarbs(entry.value).toStringAsFixed(0)} g karbo',
                  style: const TextStyle(color: AppColors.primaryBlue, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          ...entry.value.map(_buildItem),
        ],
      ],
    );
  }

  double _sumCarbs(List<Map<String, dynamic>> logs) =>
      logs.fold(0.0, (s, l) => s + ((l['carbs_g'] as num?)?.toDouble() ?? 0));

  Widget _buildItem(Map<String, dynamic> log) {
    final t = DateTime.parse(log['eaten_at']).toLocal();
    final carbs = (log['carbs_g'] as num?)?.toDouble() ?? 0;
    final source = log['carb_source'] as String?;
    final subtitle = [
      MealType.labels[log['meal_type']] ?? '-',
      DateFormat('HH:mm').format(t),
      if (log['portion'] != null) log['portion'] as String,
    ].join(' • ');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.orange.shade50,
          child: Icon(Icons.restaurant, color: Colors.orange.shade700, size: 20),
        ),
        title: Text(log['food_name'] ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('${carbs.toStringAsFixed(carbs % 1 == 0 ? 0 : 1)} g',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            if (source == 'ai')
              const Text('estimasi AiGlo', style: TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
        onLongPress: () => _delete(log),
      ),
    );
  }
}
