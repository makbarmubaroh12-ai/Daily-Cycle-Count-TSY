import 'package:flutter/material.dart';
import '../models/count_record.dart';
import '../models/cycle_item.dart';
import '../state/cycle_count_controller.dart';
import '../utils/number_format.dart';
import 'count_entry_screen.dart';
import 'scanner_screen.dart';

class CycleTasksScreen extends StatelessWidget {
  final CycleCountController controller;
  final VoidCallback onOpenSettings;

  const CycleTasksScreen({
    super.key,
    required this.controller,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final stats = controller.stats;
    final items = controller.filteredItems;
    final todayMap = controller.todayRecordBySku;

    return RefreshIndicator(
      onRefresh: () => controller.pullItemsFromSheet(),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!controller.isOnline)
                    _AlertStrip(
                      icon: Icons.cloud_off,
                      color: Colors.orange.shade800,
                      background: Colors.orange.shade50,
                      text:
                          'Mode Offline aktif — hasil hitungan disimpan di perangkat dan akan disinkronkan saat sinyal kembali.',
                    ),
                  if (!controller.settings.isConfigured)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: _AlertStrip(
                        icon: Icons.link_off,
                        color: Colors.teal.shade900,
                        background: Colors.teal.shade50,
                        text:
                            'Google Sheets belum terhubung. Anda bisa muat data contoh atau hubungkan URL di Settings.',
                        actionLabel: 'Settings',
                        onAction: onOpenSettings,
                      ),
                    ),
                  const SizedBox(height: 8),
                  _DashboardSummaryCard(stats: stats),
                  const SizedBox(height: 12),

                  // Search & Zone Filter
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          onChanged: controller.setSearchQuery,
                          decoration: InputDecoration(
                            hintText: 'Cari SKU, nama, rak, barcode...',
                            prefixIcon: const Icon(Icons.search),
                            isDense: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'Tarik Data Terbaru dari GSheet',
                        onPressed: controller.isPulling
                            ? null
                            : () => _pullWithFeedback(context),
                        icon: controller.isPulling
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.cloud_download_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Zone selector
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: controller.zones.map((zone) {
                        final selected = controller.selectedZone == zone;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(zone),
                            selected: selected,
                            onSelected: (_) => controller.setZoneFilter(zone),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Status Filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ItemStatusFilter.values.map((filter) {
                        final selected = controller.statusFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            label: Text(filter.label),
                            selected: selected,
                            onSelected: (_) =>
                                controller.setStatusFilter(filter),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (controller.items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyMasterView(
                isConfigured: controller.settings.isConfigured,
                onLoadDemo: () => controller.loadDemoItems(),
                onPullSheet: () => _pullWithFeedback(context),
                onOpenSettings: onOpenSettings,
              ),
            )
          else if (items.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Tidak ada item yang cocok dengan filter saat ini.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final todayRec = todayMap[item.sku.toUpperCase()];
                  return _CycleItemCard(
                    item: item,
                    todayRecord: todayRec,
                    onTap: () => _openCountScreen(context, item),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _pullWithFeedback(BuildContext context) async {
    final ok = await controller.pullItemsFromSheet();
    if (!context.mounted) return;
    final msg = ok
        ? (controller.lastSuccessMessage ?? 'Data berhasil diperbarui.')
        : (controller.lastError ?? 'Gagal mengambil data.');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: ok ? const Color(0xFF0F766E) : Colors.red.shade700,
      ),
    );
  }

  Future<void> _openCountScreen(BuildContext context, CycleItem item) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CountEntryScreen(
          controller: controller,
          item: item,
        ),
      ),
    );
  }
}

class _DashboardSummaryCard extends StatelessWidget {
  final DashboardStats stats;

  const _DashboardSummaryCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final pct = (stats.completionRate * 100).round();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF115E59)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Progress Cycle Count Hari Ini',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              Text(
                '$pct%',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: stats.completionRate,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF5EEAD4)),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _StatPill(label: 'Total', value: '${stats.totalItems}'),
              _StatPill(label: 'Selesai', value: '${stats.countedToday}'),
              _StatPill(label: 'Sisa', value: '${stats.pendingToday}'),
              _StatPill(label: 'Selisih', value: '${stats.varianceToday}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;

  const _StatPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _CycleItemCard extends StatelessWidget {
  final CycleItem item;
  final CountRecord? todayRecord;
  final VoidCallback onTap;

  const _CycleItemCard({
    required this.item,
    required this.todayRecord,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final rec = todayRecord;
    final Color statusColor;
    final String statusText;

    if (rec == null) {
      statusColor = Colors.grey.shade700;
      statusText = 'BELUM DIHITUNG';
    } else if (!rec.hasVariance) {
      statusColor = Colors.green.shade700;
      statusText = 'MATCH';
    } else if (rec.variance > 0) {
      statusColor = Colors.blue.shade700;
      statusText = 'SURPLUS ${formatSignedVariance(rec.variance)}';
    } else {
      statusColor = Colors.red.shade700;
      statusText = 'SHORTAGE ${formatSignedVariance(rec.variance)}';
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    item.sku,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F766E),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (item.binLocation.isNotEmpty || item.zone.isNotEmpty)
                    Expanded(
                      child: Text(
                        '${item.zone} · ${item.binLocation}',
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    )
                  else
                    const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                item.itemName,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'System: ${formatQty(item.systemQty)} ${item.uom}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (rec != null)
                    Row(
                      children: [
                        Text(
                          'Fisik: ${formatQty(rec.physicalQty)} ${item.uom}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          rec.isSynced
                              ? Icons.cloud_done_outlined
                              : Icons.cloud_upload_outlined,
                          size: 16,
                          color: rec.isSynced
                              ? Colors.green.shade700
                              : Colors.orange.shade700,
                        ),
                      ],
                    )
                  else
                    const Text(
                      'Tap untuk hitung →',
                      style: TextStyle(
                        color: Color(0xFF0F766E),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlertStrip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _AlertStrip({
    required this.icon,
    required this.color,
    required this.background,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontSize: 12),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

class _EmptyMasterView extends StatelessWidget {
  final bool isConfigured;
  final VoidCallback onLoadDemo;
  final VoidCallback onPullSheet;
  final VoidCallback onOpenSettings;

  const _EmptyMasterView({
    required this.isConfigured,
    required this.onLoadDemo,
    required this.onPullSheet,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 14),
            const Text(
              'Belum Ada Master Item',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              isConfigured
                  ? 'Tarik daftar item harian dari Google Sheets Anda untuk mulai cycle count.'
                  : 'Hubungkan Google Sheets Web App URL di menu Settings, atau muat data contoh untuk mencoba fitur aplikasi.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            if (isConfigured)
              FilledButton.icon(
                onPressed: onPullSheet,
                icon: const Icon(Icons.cloud_download),
                label: const Text('Tarik dari Google Sheets'),
              )
            else
              FilledButton.icon(
                onPressed: onOpenSettings,
                icon: const Icon(Icons.settings),
                label: const Text('Hubungkan Google Sheets'),
              ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onLoadDemo,
              icon: const Icon(Icons.science_outlined),
              label: const Text('Muat Data Contoh (6 Item)'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> openBarcodeScanner(
  BuildContext context,
  CycleCountController controller,
) async {
  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ScannerScreen(controller: controller),
    ),
  );
}
