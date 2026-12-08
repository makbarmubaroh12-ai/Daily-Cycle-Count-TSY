import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../state/cycle_count_controller.dart';
import 'count_entry_screen.dart';

class ScannerScreen extends StatefulWidget {
  final CycleCountController controller;

  const ScannerScreen({
    super.key,
    required this.controller,
  });

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final TextEditingController _manualCodeController = TextEditingController();

  bool _isProcessing = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _scannerController.dispose();
    _manualCodeController.dispose();
    super.dispose();
  }

  Future<void> _handleCode(String code) async {
    if (_isProcessing) return;
    final clean = code.trim();
    if (clean.isEmpty) return;

    setState(() => _isProcessing = true);
    await _scannerController.stop();

    final item = widget.controller.findItemByCode(clean);
    if (!mounted) return;

    if (item != null) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => CountEntryScreen(
            controller: widget.controller,
            item: item,
          ),
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Item Tidak Ditemukan'),
        content: Text(
          'Kode "$clean" tidak cocok dengan SKU atau Barcode di Master Item lokal.\n\n'
          'Pastikan data Master Item sudah ditarik dari Google Sheets.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Scan Ulang'),
          ),
        ],
      ),
    );

    if (mounted) {
      setState(() => _isProcessing = false);
      await _scannerController.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Barcode / QR'),
        actions: [
          IconButton(
            tooltip: 'Lampu Flash',
            icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off),
            onPressed: () async {
              await _scannerController.toggleTorch();
              setState(() => _torchOn = !_torchOn);
            },
          ),
          IconButton(
            tooltip: 'Ganti Kamera',
            icon: const Icon(Icons.cameraswitch_outlined),
            onPressed: () => _scannerController.switchCamera(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _scannerController,
                  onDetect: (capture) {
                    final barcodes = capture.barcodes;
                    if (barcodes.isEmpty) return;
                    final raw = barcodes.first.rawValue;
                    if (raw != null && raw.isNotEmpty) {
                      _handleCode(raw);
                    }
                  },
                ),
                IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 260,
                      height: 170,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFF2DD4BF),
                          width: 3,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 16,
                  left: 24,
                  right: 24,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Arahkan kamera ke Barcode atau QR Code barang / rak',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _manualCodeController,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Atau ketik SKU / Barcode manual...',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onSubmitted: _handleCode,
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: () => _handleCode(_manualCodeController.text),
                  child: const Text('Cari'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
