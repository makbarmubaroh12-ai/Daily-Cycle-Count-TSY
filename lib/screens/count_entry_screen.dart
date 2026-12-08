import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/count_record.dart';
import '../models/cycle_item.dart';
import '../state/cycle_count_controller.dart';
import '../utils/number_format.dart';

class CountEntryScreen extends StatefulWidget {
  final CycleCountController controller;
  final CycleItem item;

  const CountEntryScreen({
    super.key,
    required this.controller,
    required this.item,
  });

  @override
  State<CountEntryScreen> createState() => _CountEntryScreenState();
}

class _CountEntryScreenState extends State<CountEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _qtyController;
  late final TextEditingController _notesController;
  late final TextEditingController _counterController;

  String _selectedReason = VarianceReasons.presets.first;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existingToday =
        widget.controller.todayRecordBySku[widget.item.sku.toUpperCase()];
    final initialQty = existingToday?.physicalQty;
    _qtyController = TextEditingController(
      text: initialQty != null ? formatQty(initialQty) : '',
    );
    _notesController = TextEditingController(text: existingToday?.notes ?? '');
    _counterController = TextEditingController(
      text: widget.controller.settings.counterName,
    );
    if (existingToday != null &&
        VarianceReasons.presets.contains(existingToday.varianceReason)) {
      _selectedReason = existingToday.varianceReason;
    }
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _notesController.dispose();
    _counterController.dispose();
    super.dispose();
  }

  double? get _parsedQty {
    final raw = _qtyController.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    return double.tryParse(raw);
  }

  void _stepQty(double delta) {
    final current = _parsedQty ?? widget.item.systemQty;
    final next = (current + delta).clamp(0.0, 9999999.0);
    setState(() {
      _qtyController.text = formatQty(next);
    });
  }

  void _matchSystemQty() {
    setState(() {
      _qtyController.text = formatQty(widget.item.systemQty);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final physical = _parsedQty;
    if (physical == null) return;

    setState(() => _isSaving = true);

    try {
      final saved = await widget.controller.saveCount(
        item: widget.item,
        physicalQty: physical,
        varianceReason: _selectedReason,
        notes: _notesController.text,
        counterName: _counterController.text,
      );

      if (!mounted) return;
      final message = saved.isSynced
          ? 'Tersimpan & langsung sinkron ke Google Sheets!'
          : 'Tersimpan di antrean offline (akan disinkronkan saat online).';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              saved.isSynced ? const Color(0xFF0F766E) : Colors.orange.shade800,
        ),
      );
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final physical = _parsedQty;
    final variance = physical != null
        ? CountRecord.computeVariance(physical, item.systemQty)
        : null;
    final hasVariance = variance != null && variance != 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Cycle Count'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Item Info Card
              Card(
                elevation: 0,
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: Theme.of(context).dividerColor),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F766E),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.sku,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (item.binLocation.isNotEmpty)
                            Chip(
                              label: Text('${item.zone} · ${item.binLocation}'),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.itemName,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Barcode: ${item.barcode.isEmpty ? "-" : item.barcode}   •   Kategori: ${item.category.isEmpty ? "-" : item.category}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const Divider(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'System Qty (GSheet)',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Text(
                            '${formatQty(item.systemQty)} ${item.uom}',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0F766E),
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Physical Count Input
              Text(
                'Jumlah Fisik (${item.uom})',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StepperButton(
                    icon: Icons.remove,
                    onPressed: () => _stepQty(-1),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _qtyController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                      ],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: InputDecoration(
                        hintText: '0',
                        suffixText: item.uom,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Masukkan jumlah fisik';
                        }
                        final parsed =
                            double.tryParse(val.trim().replaceAll(',', '.'));
                        if (parsed == null || parsed < 0) {
                          return 'Angka tidak valid';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StepperButton(
                    icon: Icons.add,
                    onPressed: () => _stepQty(1),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _matchSystemQty,
                  icon: const Icon(Icons.done_all, size: 18),
                  label: Text(
                    'Samakan dengan System (${formatQty(item.systemQty)})',
                  ),
                ),
              ),

              // Live Variance Card
              if (variance != null) ...[
                const SizedBox(height: 8),
                _VarianceBanner(
                  variance: variance,
                  uom: item.uom,
                ),
              ],

              const SizedBox(height: 16),

              // Alasan Selisih (tampil wajib jika ada selisih)
              if (hasVariance) ...[
                DropdownButtonFormField<String>(
                  value: _selectedReason,
                  decoration: InputDecoration(
                    labelText: 'Alasan Selisih *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: VarianceReasons.presets
                      .map(
                        (reason) => DropdownMenuItem(
                          value: reason,
                          child: Text(reason),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedReason = val);
                    }
                  },
                ),
                const SizedBox(height: 14),
              ],

              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: hasVariance
                      ? 'Catatan Detail Selisih (opsional)'
                      : 'Catatan (opsional)',
                  hintText: 'Contoh: Kondisi rak rapi / 2 pcs kemasan rusak',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _counterController,
                decoration: InputDecoration(
                  labelText: 'Nama Penghitung / Operator',
                  hintText: 'Contoh: Budi',
                  prefixIcon: const Icon(Icons.person_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Nama penghitung wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _submit,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _isSaving ? 'Menyimpan...' : 'Simpan Hasil Cycle Count',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _StepperButton({
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 54,
      height: 58,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: onPressed,
        child: Icon(icon, size: 24),
      ),
    );
  }
}

class _VarianceBanner extends StatelessWidget {
  final double variance;
  final String uom;

  const _VarianceBanner({
    required this.variance,
    required this.uom,
  });

  @override
  Widget build(BuildContext context) {
    final status = CountRecord.computeStatus(variance);
    final Color bg;
    final Color fg;
    final IconData icon;
    final String label;

    if (variance == 0) {
      bg = Colors.green.shade50;
      fg = Colors.green.shade800;
      icon = Icons.check_circle_outline;
      label = 'MATCH — Jumlah fisik sesuai dengan sistem';
    } else if (variance > 0) {
      bg = Colors.blue.shade50;
      fg = Colors.blue.shade800;
      icon = Icons.trending_up;
      label = 'SURPLUS ${formatSignedVariance(variance)} $uom';
    } else {
      bg = Colors.red.shade50;
      fg = Colors.red.shade800;
      icon = Icons.warning_amber_rounded;
      label = 'SHORTAGE ${formatSignedVariance(variance)} $uom';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Status: $status',
                  style: TextStyle(color: fg.withValues(alpha: 0.85), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
