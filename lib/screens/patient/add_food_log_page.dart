import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:glucosee/theme/app_theme.dart';
import 'package:glucosee/services/food_carb_data.dart';
import 'package:glucosee/services/food_log_service.dart';

/// Form untuk mencatat makanan + perkiraan karbohidratnya.
/// Dua cara: pilih dari daftar makanan umum, atau tulis bebas lalu
/// minta AiGlo memperkirakan karbohidratnya.
class AddFoodLogPage extends StatefulWidget {
  const AddFoodLogPage({super.key});

  @override
  State<AddFoodLogPage> createState() => _AddFoodLogPageState();
}

enum _Mode { list, custom }

class _AddFoodLogPageState extends State<AddFoodLogPage> {
  _Mode _mode = _Mode.list;

  // mode daftar
  final _searchCtrl = TextEditingController();
  FoodCarbItem? _selected;
  double _servings = 1;

  // mode tulis sendiri
  final _customNameCtrl = TextEditingController();
  final _customCarbsCtrl = TextEditingController();
  String _customSource = 'manual';
  String? _aiExplanation;
  bool _estimating = false;

  late DateTime _eatenAt;
  late String _mealType;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _eatenAt = DateTime.now();
    _mealType = MealType.guess(_eatenAt);
    _searchCtrl.addListener(() => setState(() {}));
    _customCarbsCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _customNameCtrl.dispose();
    _customCarbsCtrl.dispose();
    super.dispose();
  }

  double? get _carbs {
    if (_mode == _Mode.list) {
      return _selected == null ? null : _selected!.carbsG * _servings;
    }
    return double.tryParse(_customCarbsCtrl.text.replaceAll(',', '.'));
  }

  String _fmtServings(double s) =>
      s == s.truncateToDouble() ? s.toStringAsFixed(0) : s.toString();

  Future<void> _estimate() async {
    final text = _customNameCtrl.text.trim();
    if (text.isEmpty) {
      _snack('Tulis dulu makanannya, misal: nasi 1 piring, ayam goreng, es teh manis');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _estimating = true);
    try {
      final est = await FoodLogService.estimateCarbsWithAi(text);
      if (!mounted) return;
      setState(() {
        _customCarbsCtrl.text = est.carbsG.toStringAsFixed(est.carbsG % 1 == 0 ? 0 : 1);
        _customSource = 'ai';
        _aiExplanation = est.explanation;
        _estimating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _estimating = false);
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  Future<void> _pickTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _eatenAt,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_eatenAt),
    );
    if (time == null) return;
    final picked = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() => _eatenAt = picked.isAfter(DateTime.now()) ? DateTime.now() : picked);
  }

  Future<void> _save() async {
    final carbs = _carbs;
    final String name;
    final String? portion;
    final String source;

    if (_mode == _Mode.list) {
      if (_selected == null) return _snack('Pilih makanannya dulu');
      name = _selected!.name;
      portion = '${_fmtServings(_servings)} × ${_selected!.portion}';
      source = 'database';
    } else {
      name = _customNameCtrl.text.trim();
      if (name.isEmpty) return _snack('Nama makanan belum diisi');
      portion = null;
      source = _customSource;
    }
    if (carbs == null || carbs < 0 || carbs > 1000) {
      return _snack('Isi perkiraan karbohidrat (gram) dengan angka yang valid');
    }

    setState(() => _saving = true);
    try {
      await FoodLogService.addFoodLog(
        foodName: name,
        portion: portion,
        carbsG: double.parse(carbs.toStringAsFixed(1)),
        mealType: _mealType,
        carbSource: source,
        eatenAt: _eatenAt,
        notes: source == 'ai' ? _aiExplanation : null,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack('Gagal menyimpan: $e', error: true);
    }
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? Colors.red : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final carbs = _carbs;
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(title: const Text('Catat Makanan')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: SegmentedButton<_Mode>(
              segments: const [
                ButtonSegment(value: _Mode.list, icon: Icon(Icons.list), label: Text('Pilih dari daftar')),
                ButtonSegment(value: _Mode.custom, icon: Icon(Icons.edit), label: Text('Tulis sendiri')),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
          ),
          Expanded(child: _mode == _Mode.list ? _buildListMode() : _buildCustomMode()),
          _buildBottomBar(carbs),
        ],
      ),
    );
  }

  Widget _buildListMode() {
    final results = FoodCarbData.search(_searchCtrl.text);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: TextField(
            controller: _searchCtrl,
            decoration: const InputDecoration(
              hintText: 'Cari makanan, misal: nasi, pisang, teh…',
              prefixIcon: Icon(Icons.search),
              fillColor: Colors.white,
            ),
          ),
        ),
        if (_selected != null) _buildServingPicker(),
        Expanded(
          child: results.isEmpty
              ? Center(
                  child: TextButton.icon(
                    onPressed: () => setState(() {
                      _mode = _Mode.custom;
                      _customNameCtrl.text = _searchCtrl.text;
                    }),
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Tidak ada di daftar? Tulis sendiri & tanya AiGlo'),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: results.length,
                  itemBuilder: (_, i) {
                    final item = results[i];
                    final selected = identical(item, _selected);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 6),
                      color: selected ? AppColors.primaryBlue.withValues(alpha: 0.12) : Colors.white,
                      child: ListTile(
                        dense: true,
                        title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${item.portion} • ${item.category}'),
                        trailing: Text('${item.carbsG.toStringAsFixed(0)} g',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, color: AppColors.primaryBlue)),
                        onTap: () => setState(() {
                          _selected = item;
                          _servings = 1;
                        }),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildServingPicker() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: Text('${_selected!.name}\n${_selected!.portion}',
                style: const TextStyle(fontSize: 12)),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: _servings > 0.5 ? () => setState(() => _servings -= 0.5) : null,
          ),
          Text('${_fmtServings(_servings)}×',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: _servings < 10 ? () => setState(() => _servings += 0.5) : null,
          ),
        ],
      ),
    );
  }

  Widget _buildCustomMode() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _customNameCtrl,
          maxLines: 2,
          onChanged: (_) {
            // deskripsi berubah → hasil estimasi lama tidak berlaku lagi
            if (_customSource == 'ai') {
              setState(() {
                _customSource = 'manual';
                _aiExplanation = null;
              });
            }
          },
          decoration: InputDecoration(
            hintText: 'Makan apa? Misal: nasi setengah piring, tempe 2, sayur lodeh, es jeruk',
            fillColor: Colors.white,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _estimating ? null : _estimate,
          icon: _estimating
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.auto_awesome),
          label: Text(_estimating ? 'AiGlo lagi menghitung…' : 'Perkirakan karbo dengan AiGlo'),
        ),
        if (_aiExplanation != null && _aiExplanation!.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.smart_toy, size: 18, color: AppColors.primaryBlue),
                const SizedBox(width: 8),
                Expanded(child: Text(_aiExplanation!, style: const TextStyle(fontSize: 12))),
              ],
            ),
          ),
        const SizedBox(height: 16),
        const Text('Karbohidrat (gram)', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        TextField(
          controller: _customCarbsCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          onChanged: (_) {
            // angka diubah manual → tandai sebagai input manual
            if (_customSource == 'ai') setState(() => _customSource = 'manual');
          },
          decoration: const InputDecoration(
            hintText: 'Isi sendiri atau pakai AiGlo',
            suffixText: 'g',
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Angka karbohidrat adalah perkiraan. Untuk dosis insulin, ikuti arahan dokter.',
          style: TextStyle(fontSize: 11, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildBottomBar(double? carbs) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.2), blurRadius: 8)],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: MealType.labels.entries
                    .map((e) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(e.value),
                            selected: _mealType == e.key,
                            selectedColor: AppColors.primaryBlue.withValues(alpha: 0.2),
                            onSelected: (_) => setState(() => _mealType = e.key),
                          ),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Flexible(
                  child: TextButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.access_time, size: 18),
                    label: Text(DateFormat('d MMM, HH:mm', 'id_ID').format(_eatenAt),
                        overflow: TextOverflow.ellipsis),
                  ),
                ),
                const SizedBox(width: 8),
                Text(carbs == null ? '– g karbo' : '${carbs.toStringAsFixed(carbs % 1 == 0 ? 0 : 1)} g karbo',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Simpan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
