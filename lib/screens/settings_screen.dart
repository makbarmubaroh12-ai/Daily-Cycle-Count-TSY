import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../state/cycle_count_controller.dart';

class SettingsScreen extends StatefulWidget {
  final CycleCountController controller;

  const SettingsScreen({
    super.key,
    required this.controller,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlController;
  late final TextEditingController _apiKeyController;
  late final TextEditingController _counterNameController;
  late bool _autoSync;
  bool _isTesting = false;
  String? _testResultMessage;
  bool _testSuccess = false;

  @override
  void initState() {
    super.initState();
    final s = widget.controller.settings;
    _urlController = TextEditingController(text: s.webAppUrl);
    _apiKeyController = TextEditingController(text: s.apiKey);
    _counterNameController = TextEditingController(text: s.counterName);
    _autoSync = s.autoSyncWhenOnline;
  }

  @override
  void dispose() {
    _urlController.dispose();
    _apiKeyController.dispose();
    _counterNameController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    final updated = widget.controller.settings.copyWith(
      webAppUrl: _urlController.text.trim(),
      apiKey: _apiKeyController.text.trim(),
      counterName: _counterNameController.text.trim(),
      autoSyncWhenOnline: _autoSync,
    );
    await widget.controller.updateSettings(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pengaturan berhasil disimpan.'),
        backgroundColor: Color(0xFF0F766E),
      ),
    );
  }

  Future<void> _testConnection() async {
    setState(() {
      _isTesting = true;
      _testResultMessage = null;
    });
    try {
      await _saveSettings();
      final res = await widget.controller.testSheetConnection(
        _urlController.text.trim(),
        _apiKeyController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _testSuccess = true;
        _testResultMessage =
            'Terhubung ke "${res.spreadsheetName}" (${res.itemCount} item di Master_Items).';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _testSuccess = false;
        _testResultMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _isTesting = false);
      }
    }
  }

  Future<void> _pullMasterItems() async {
    await _saveSettings();
    final ok = await widget.controller.pullItemsFromSheet();
    if (!mounted) return;
    final msg = ok
        ? (widget.controller.lastSuccessMessage ?? 'Berhasil menarik item.')
        : (widget.controller.lastError ?? 'Gagal menarik item.');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: ok ? const Color(0xFF0F766E) : Colors.red.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lastPull = widget.controller.settings.lastPullAt;
    final lastPullLabel = lastPull != null
        ? DateFormat('dd MMM yyyy HH:mm').format(lastPull)
        : 'Belum pernah';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
      children: [
        Text(
          'Koneksi Google Sheets',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _urlController,
          keyboardType: TextInputType.url,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'Google Apps Script Web App URL',
            hintText: 'https://script.google.com/macros/s/.../exec',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _apiKeyController,
          decoration: InputDecoration(
            labelText: 'API Key / Secret (Opsional)',
            hintText: 'Kosongkan jika API_SECRET di Code.gs kosong',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _counterNameController,
          decoration: InputDecoration(
            labelText: 'Nama Operator / Penghitung Default',
            hintText: 'Contoh: Budi',
            prefixIcon: const Icon(Icons.person_outline),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Auto-Sync saat Online'),
          subtitle: const Text(
            'Otomatis mengirim antrean offline ke Google Sheets begitu sinyal kembali.',
          ),
          value: _autoSync,
          onChanged: (val) => setState(() => _autoSync = val),
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isTesting ? null : _testConnection,
                icon: _isTesting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.wifi_tethering),
                label: const Text('Tes Koneksi'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _saveSettings,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Simpan'),
              ),
            ),
          ],
        ),

        if (_testResultMessage != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _testSuccess ? Colors.green.shade50 : Colors.red.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _testSuccess
                    ? Colors.green.shade300
                    : Colors.red.shade300,
              ),
            ),
            child: Text(
              _testResultMessage!,
              style: TextStyle(
                color: _testSuccess
                    ? Colors.green.shade900
                    : Colors.red.shade900,
                fontSize: 13,
              ),
            ),
          ),
        ],

        const Divider(height: 32),

        Text(
          'Data Master & Offline Cache',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'Terakhir tarik data dari GSheet: $lastPullLabel',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: widget.controller.isPulling ? null : _pullMasterItems,
          icon: const Icon(Icons.cloud_download_outlined),
          label: const Text('Tarik Master Item dari Google Sheets'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            await widget.controller.loadDemoItems();
            if (!mounted) return;
            messenger.showSnackBar(
              const SnackBar(content: Text('6 item contoh dimuat.')),
            );
          },
          icon: const Icon(Icons.science_outlined),
          label: const Text('Muat Data Contoh Lokal'),
        ),

        const Divider(height: 32),
        Card(
          elevation: 0,
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
          child: const Padding(
            padding: EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Panduan Singkat Setup Google Sheets',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6),
                Text(
                  '1. Buat Google Sheet baru → Extensions → Apps Script.\n'
                  '2. Paste isi file google_apps_script/Code.gs.\n'
                  '3. Jalankan fungsi setupTemplateSheets() sekali.\n'
                  '4. Deploy → New deployment → Web app (Execute as: Me, Who has access: Anyone).\n'
                  '5. Tempel Web App URL di atas, lalu tekan Tes Koneksi.',
                  style: TextStyle(fontSize: 12, height: 1.45),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
