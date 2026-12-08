import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import '../models/count_record.dart';
import '../models/cycle_item.dart';

class LocalStorageService {
  static const String _itemsKey = 'dcc_master_items_v1';
  static const String _recordsKey = 'dcc_count_records_v1';
  static const String _settingsKey = 'dcc_settings_v1';

  Future<List<CycleItem>> loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_itemsKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => CycleItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveItems(List<CycleItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_itemsKey, encoded);
  }

  Future<List<CountRecord>> loadRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_recordsKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => CountRecord.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveRecords(List<CountRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(records.map((e) => e.toJson()).toList());
    await prefs.setString(_recordsKey, encoded);
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return AppSettings.fromJson(decoded);
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  static List<CycleItem> sampleDemoItems() {
    return const [
      CycleItem(
        sku: 'SKU-001',
        barcode: '8991002101011',
        itemName: 'Baut Hex M8 x 30mm',
        category: 'Fastener',
        zone: 'Zone A',
        binLocation: 'A-01-01',
        uom: 'PCS',
        systemQty: 150,
      ),
      CycleItem(
        sku: 'SKU-002',
        barcode: '8991002101028',
        itemName: 'Mur M8 Stainless',
        category: 'Fastener',
        zone: 'Zone A',
        binLocation: 'A-01-02',
        uom: 'PCS',
        systemQty: 200,
      ),
      CycleItem(
        sku: 'SKU-003',
        barcode: '8991002102018',
        itemName: 'Kardus Packing 40x30x20',
        category: 'Packaging',
        zone: 'Zone B',
        binLocation: 'B-02-01',
        uom: 'PCS',
        systemQty: 75,
      ),
      CycleItem(
        sku: 'SKU-004',
        barcode: '8991002102025',
        itemName: 'Lakban Bening 48mm',
        category: 'Packaging',
        zone: 'Zone B',
        binLocation: 'B-02-03',
        uom: 'ROLL',
        systemQty: 48,
      ),
      CycleItem(
        sku: 'SKU-005',
        barcode: '8991002103015',
        itemName: 'Sarung Tangan Safety',
        category: 'Safety',
        zone: 'Zone C',
        binLocation: 'C-01-04',
        uom: 'PAIR',
        systemQty: 30,
      ),
      CycleItem(
        sku: 'SKU-006',
        barcode: '8991002103022',
        itemName: 'Helm Proyek Putih',
        category: 'Safety',
        zone: 'Zone C',
        binLocation: 'C-01-05',
        uom: 'PCS',
        systemQty: 12,
      ),
    ];
  }
}
