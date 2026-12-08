import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../state/cycle_count_controller.dart';
import '../utils/number_format.dart';

class SyncQueueScreen extends StatelessWidget {
  final CycleCountController controller;

  const SyncQueueScreen({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final pending = controller.pendingSyncRecords;
    final allRecords = controller.records;
    final timeFormat = DateFormat('dd MMM HH:mm');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // Sync Banner Card
        Card(
          elevation: 0,
          color: pending.isEmpty
              ? Colors.green.shade50
              : Colors.orange.shade50,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: pending.isEmpty
                  ? Colors.green.shade200
                  : Colors.orange.shade300,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      pending.isEmpty
                          ? Icons.cloud_done
                          : Icons.cloud_upload_outlined,
                      color: pending.isEmpty
                          ? Colors.green.shade800
                          : Colors.orange.shade800,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        pending.isEmpty
                            ? 'Semua Hitungan Sudah Tersinkron'
                            : '${pending.length} Hitungan Menunggu Sync ke GSheet',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: pending.isEmpty
                              ? Colors.green.shade900
                              : Colors.orange.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  controller.isOnline
                      ? 'Status koneksi: Online'
                      : 'Status koneksi: Offline — data aman tersimpan di HP',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (pending.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: controller.isSyncing
                          ? null
                          : () => _triggerSync(context),
                      icon: controller.isSyncing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.sync),
                      label: Text(
                        controller.isSyncing
                            ? 'Mengirim ke Google Sheets...'
                            : 'Sync ${pending.length} Data Sekarang',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Riwayat Hitungan (${allRecords.length})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            if (allRecords.any((r) => r.isSynced))
              TextButton(
                onPressed: () => controller.clearSyncedHistory(),
                child: const Text('Hapus yang Tersinkron'),
              ),
          ],
        ),
        const SizedBox(height: 8),

        if (allRecords.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(
              child: Text('Belum ada riwayat cycle count.'),
            ),
          )
        else
          ...allRecords.map((rec) {
            final Color varColor = rec.variance == 0
                ? Colors.green.shade700
                : (rec.variance > 0
                    ? Colors.blue.shade700
                    : Colors.red.shade700);
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          rec.sku,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            timeFormat.format(rec.countedAt),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: rec.isSynced
                                ? Colors.green.shade50
                                : Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                rec.isSynced
                                    ? Icons.cloud_done
                                    : Icons.schedule,
                                size: 13,
                                color: rec.isSynced
                                    ? Colors.green.shade800
                                    : Colors.orange.shade800,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                rec.isSynced ? 'Synced' : 'Pending',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: rec.isSynced
                                      ? Colors.green.shade800
                                      : Colors.orange.shade800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      rec.itemName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          'Sys: ${formatQty(rec.systemQty)}  •  Fisik: ${formatQty(rec.physicalQty)} ${rec.uom}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const Spacer(),
                        Text(
                          'Selisih: ${formatSignedVariance(rec.variance)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: varColor,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    if (rec.hasVariance) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Alasan: ${rec.varianceReason}${rec.notes.isNotEmpty ? " (${rec.notes})" : ""}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    if (!rec.isSynced && rec.syncError != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Info: ${rec.syncError}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Future<void> _triggerSync(BuildContext context) async {
    final ok = await controller.syncPendingRecords();
    if (!context.mounted) return;
    final msg = ok
        ? (controller.lastSuccessMessage ?? 'Sync berhasil.')
        : (controller.lastError ?? 'Sync gagal.');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: ok ? const Color(0xFF0F766E) : Colors.red.shade700,
      ),
    );
  }
}
