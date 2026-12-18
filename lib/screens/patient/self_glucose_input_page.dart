import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:glucosee/theme/app_theme.dart';
import 'package:glucosee/services/medic_service.dart';
import 'package:glucosee/services/patient_service.dart';

/// Halaman untuk pasien mencatat hasil cek gula darahnya sendiri.
class SelfGlucoseInputPage extends StatefulWidget {
  const SelfGlucoseInputPage({super.key});

  @override
  State<SelfGlucoseInputPage> createState() => _SelfGlucoseInputPageState();
}

class _SelfGlucoseInputPageState extends State<SelfGlucoseInputPage> {
  static const _types = [
    'Puasa',
    'Sebelum makan',
    '2 jam setelah makan',
    'Sewaktu',
    'Sebelum tidur',
  ];

  final _levelCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _type = 'Sewaktu';
  DateTime _checkTime = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _levelCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _levelCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double? get _level {
    final v = double.tryParse(_levelCtrl.text.replaceAll(',', '.'));
    if (v == null || v <= 0) return null;
    return v;
  }

  Color _conditionColor(String c) {
    switch (c) {
      case 'tinggi': return Colors.red;
      case 'rendah': return Colors.orange;
      default: return Colors.green;
    }
  }

  Future<void> _pickTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _checkTime,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_checkTime),
    );
    if (time == null) return;
    final picked = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() => _checkTime = picked.isAfter(DateTime.now()) ? DateTime.now() : picked);
  }

  Future<void> _save() async {
    final level = _level;
    if (level == null || level > 600) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Masukkan kadar gula darah yang valid (1–600 mg/dL)'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    setState(() => _saving = true);
    try {
      final condition = await PatientService.inputOwnGlucose(
        glucoseLevel: level,
        measurementType: _type,
        checkTime: _checkTime,
        notes: _notesCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(condition == 'normal'
            ? 'Tersimpan. Gula darahmu normal 👍'
            : 'Tersimpan. Gula darahmu ${condition.toUpperCase()}, keluarga sudah diberi tahu.'),
        backgroundColor: _conditionColor(condition),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Gagal menyimpan: $e'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final level = _level;
    final condition = level != null ? MedicService.conditionFromLevel(level) : null;

    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(title: const Text('Catat Gula Darah')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              children: [
                const Text('Hasil cek glukometer',
                    style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    SizedBox(
                      width: 140,
                      child: TextField(
                        controller: _levelCtrl,
                        autofocus: true,
                        textAlign: TextAlign.center,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: condition != null ? _conditionColor(condition) : Colors.black87,
                        ),
                        decoration: const InputDecoration(
                          hintText: '0',
                          filled: false,
                          border: UnderlineInputBorder(),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 14, left: 6),
                      child: Text('mg/dL', style: TextStyle(color: Colors.grey)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (condition != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: _conditionColor(condition).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(condition.toUpperCase(),
                        style: TextStyle(
                            color: _conditionColor(condition),
                            fontWeight: FontWeight.bold)),
                  ),
                const SizedBox(height: 8),
                const Text('Normal: 70–140 mg/dL',
                    style: TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text('Waktu pengukuran', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: _types
                .map((t) => ChoiceChip(
                      label: Text(t),
                      selected: _type == t,
                      selectedColor: AppColors.primaryBlue.withValues(alpha: 0.2),
                      onSelected: (_) => setState(() => _type = t),
                    ))
                .toList(),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.access_time, color: AppColors.primaryBlue),
              title: Text(DateFormat('EEEE, d MMM yyyy • HH:mm', 'id_ID').format(_checkTime)),
              subtitle: const Text('Ketuk untuk mengubah'),
              onTap: _pickTime,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _notesCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'Catatan (opsional), misal: habis olahraga, lupa minum obat…',
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.info_outline, size: 16, color: Colors.grey),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Kalau hasilnya tinggi atau rendah, keluarga yang terhubung akan otomatis diberi tahu.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save),
              label: const Text('Simpan'),
            ),
          ),
        ],
      ),
    );
  }
}
