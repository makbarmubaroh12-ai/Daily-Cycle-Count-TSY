import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../models/app_settings.dart';
import '../models/count_record.dart';
import '../models/cycle_item.dart';
import '../services/google_sheets_service.dart';
import '../services/local_storage_service.dart';

enum ItemStatusFilter {
  all('Semua'),
  pending('Belum Dihitung'),
  counted('Sudah Dihitung'),
  variance('Ada Selisih');

  final String label;
  const ItemStatusFilter(this.label);
}

class DashboardStats {
  final int totalItems;
  final int countedToday;
  final int pendingToday;
  final int varianceToday;
  final int pendingSyncCount;

  const DashboardStats({
    required this.totalItems,
    required this.countedToday,
    required this.pendingToday,
    required this.varianceToday,
    required this.pendingSyncCount,
  });

  double get completionRate =>
      totalItems == 0 ? 0 : countedToday / totalItems;
}

class CycleCountController extends ChangeNotifier {
  final LocalStorageService _storage;
  final GoogleSheetsService _sheets;
  final Connectivity _connectivity;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  List<CycleItem> _items = [];
  List<CountRecord> _records = [];
  AppSettings _settings = const AppSettings();

  bool _isInitialized = false;
  bool _isOnline = true;
  bool _isPulling = false;
  bool _isSyncing = false;
  String? _lastError;
  String? _lastSuccessMessage;

  String _selectedZone = 'Semua Zona';
  ItemStatusFilter _statusFilter = ItemStatusFilter.all;
  String _searchQuery = '';

  CycleCountController({
    LocalStorageService? storage,
    GoogleSheetsService? sheets,
    Connectivity? connectivity,
  })  : _storage = storage ?? LocalStorageService(),
        _sheets = sheets ?? GoogleSheetsService(),
        _connectivity = connectivity ?? Connectivity();

  List<CycleItem> get items => _items;
  List<CountRecord> get records => _records;
  AppSettings get settings => _settings;

  bool get isInitialized => _isInitialized;
  bool get isOnline => _isOnline;
  bool get isPulling => _isPulling;
  bool get isSyncing => _isSyncing;
  String? get lastError => _lastError;
  String? get lastSuccessMessage => _lastSuccessMessage;

  String get selectedZone => _selectedZone;
  ItemStatusFilter get statusFilter => _statusFilter;
  String get searchQuery => _searchQuery;

  String get todayDateStr => DateFormat('yyyy-MM-dd').format(DateTime.now());

  List<String> get zones {
    final set = <String>{};
    for (final item in _items) {
      if (item.zone.trim().isNotEmpty) {
        set.add(item.zone.trim());
      }
    }
    final list = set.toList()..sort();
    return ['Semua Zona', ...list];
  }

  List<CountRecord> get pendingSyncRecords =>
      _records.where((r) => !r.isSynced).toList();

  List<CountRecord> get todayRecords =>
      _records.where((r) => r.countDate == todayDateStr).toList();

  /// Peta SKU -> record terbaru hari ini
  Map<String, CountRecord> get todayRecordBySku {
    final map = <String, CountRecord>{};
    for (final r in _records) {
      if (r.countDate == todayDateStr) {
        final key = r.sku.toUpperCase();
        final existing = map[key];
        if (existing == null || r.countedAt.isAfter(existing.countedAt)) {
          map[key] = r;
        }
      }
    }
    return map;
  }

  DashboardStats get stats {
    final todayMap = todayRecordBySku;
    int counted = 0;
    int variance = 0;
    for (final item in _items) {
      final rec = todayMap[item.sku.toUpperCase()];
      if (rec != null) {
        counted++;
        if (rec.hasVariance) variance++;
      }
    }
    return DashboardStats(
      totalItems: _items.length,
      countedToday: counted,
      pendingToday: (_items.length - counted).clamp(0, _items.length),
      varianceToday: variance,
      pendingSyncCount: pendingSyncRecords.length,
    );
  }

  List<CycleItem> get filteredItems {
    final todayMap = todayRecordBySku;
    return _items.where((item) {
      if (_selectedZone != 'Semua Zona' && item.zone != _selectedZone) {
        return false;
      }
      if (!item.matchesQuery(_searchQuery)) {
        return false;
      }
      final todayRec = todayMap[item.sku.toUpperCase()];
      switch (_statusFilter) {
        case ItemStatusFilter.all:
          return true;
        case ItemStatusFilter.pending:
          return todayRec == null;
        case ItemStatusFilter.counted:
          return todayRec != null;
        case ItemStatusFilter.variance:
          return todayRec != null && todayRec.hasVariance;
      }
    }).toList();
  }

  Future<void> init() async {
    _settings = await _storage.loadSettings();
    _items = await _storage.loadItems();
    _records = await _storage.loadRecords();
    _records.sort((a, b) => b.countedAt.compareTo(a.countedAt));

    final initialConn = await _connectivity.checkConnectivity();
    _isOnline = _hasNetwork(initialConn);

    _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
      final nowOnline = _hasNetwork(results);
      final becameOnline = !_isOnline && nowOnline;
      _isOnline = nowOnline;
      notifyListeners();

      if (becameOnline &&
          _settings.autoSyncWhenOnline &&
          _settings.isConfigured &&
          pendingSyncRecords.isNotEmpty) {
        unawaited(syncPendingRecords());
      }
    });

    _isInitialized = true;
    notifyListeners();
  }

  bool _hasNetwork(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  void setZoneFilter(String zone) {
    _selectedZone = zone;
    notifyListeners();
  }

  void setStatusFilter(ItemStatusFilter filter) {
    _statusFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearMessages() {
    _lastError = null;
    _lastSuccessMessage = null;
    notifyListeners();
  }

  CycleItem? findItemByCode(String code) {
    final normalized = code.trim().toLowerCase();
    if (normalized.isEmpty) return null;

    for (final item in _items) {
      if (item.barcode.trim().toLowerCase() == normalized ||
          item.sku.trim().toLowerCase() == normalized) {
        return item;
      }
    }
    return null;
  }

  Future<void> loadDemoItems() async {
    _items = LocalStorageService.sampleDemoItems();
    await _storage.saveItems(_items);
    _lastError = null;
    _lastSuccessMessage = 'Data contoh (${_items.length} item) berhasil dimuat.';
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings newSettings) async {
    _settings = newSettings;
    await _storage.saveSettings(_settings);
    notifyListeners();
  }

  Future<PingResult> testSheetConnection(String url, String apiKey) async {
    return _sheets.testConnection(url, apiKey: apiKey);
  }

  Future<bool> pullItemsFromSheet() async {
    if (!_settings.isConfigured) {
      _lastError = 'Web App URL Google Sheets belum diatur di menu Settings.';
      notifyListeners();
      return false;
    }
    if (!_isOnline) {
      _lastError =
          'Perangkat sedang offline. Menampilkan data cache lokal terakhir.';
      notifyListeners();
      return false;
    }

    _isPulling = true;
    _lastError = null;
    _lastSuccessMessage = null;
    notifyListeners();

    try {
      final fetched = await _sheets.fetchMasterItems(
        _settings.webAppUrl,
        apiKey: _settings.apiKey,
      );
      _items = fetched;
      await _storage.saveItems(_items);

      _settings = _settings.copyWith(lastPullAt: DateTime.now());
      await _storage.saveSettings(_settings);

      _lastSuccessMessage =
          'Berhasil menarik ${_items.length} item dari Google Sheets.';
      return true;
    } catch (e) {
      _lastError = e.toString();
      return false;
    } finally {
      _isPulling = false;
      notifyListeners();
    }
  }

  Future<CountRecord> saveCount({
    required CycleItem item,
    required double physicalQty,
    required String varianceReason,
    required String notes,
    required String counterName,
  }) async {
    final now = DateTime.now();
    final variance = CountRecord.computeVariance(physicalQty, item.systemQty);
    final status = CountRecord.computeStatus(variance);
    final cleanCounter = counterName.trim().isNotEmpty
        ? counterName.trim()
        : (_settings.counterName.trim().isNotEmpty
            ? _settings.counterName.trim()
            : 'Operator');

    final syncId =
        '${item.sku}-${now.microsecondsSinceEpoch}-${_records.length}';

    final record = CountRecord(
      syncId: syncId,
      countedAt: now,
      countDate: DateFormat('yyyy-MM-dd').format(now),
      sku: item.sku,
      barcode: item.barcode,
      itemName: item.itemName,
      zone: item.zone,
      binLocation: item.binLocation,
      uom: item.uom,
      systemQty: item.systemQty,
      physicalQty: physicalQty,
      variance: variance,
      status: status,
      varianceReason: variance == 0 ? '-' : varianceReason,
      notes: notes.trim(),
      counterName: cleanCounter,
      isSynced: false,
    );

    _records.insert(0, record);
    await _storage.saveRecords(_records);

    // Update juga ringkasan lokal pada item master
    final idx = _items.indexWhere(
      (i) => i.sku.toUpperCase() == item.sku.toUpperCase(),
    );
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(
        lastCountedAt: now.toIso8601String(),
        lastCountQty: physicalQty,
        lastVariance: variance,
        lastCounter: cleanCounter,
      );
      await _storage.saveItems(_items);
    }

    // Simpan nama counter terbaru sebagai default jika belum ada
    if (_settings.counterName != cleanCounter) {
      _settings = _settings.copyWith(counterName: cleanCounter);
      await _storage.saveSettings(_settings);
    }

    notifyListeners();

    // Auto-sync jika online dan sudah dikonfigurasi
    if (_isOnline &&
        _settings.isConfigured &&
        _settings.autoSyncWhenOnline) {
      await syncPendingRecords();
      final updated = _records.firstWhere(
        (r) => r.syncId == syncId,
        orElse: () => record,
      );
      return updated;
    }

    return record;
  }

  Future<bool> syncPendingRecords() async {
    final pending = pendingSyncRecords;
    if (pending.isEmpty) {
      _lastSuccessMessage = 'Semua data sudah tersinkronisasi.';
      notifyListeners();
      return true;
    }

    if (!_settings.isConfigured) {
      _lastError =
          'Disimpan offline (${pending.length} antrean). Atur Web App URL di Settings untuk sync ke Google Sheets.';
      notifyListeners();
      return false;
    }

    if (!_isOnline) {
      _lastError =
          'Sedang offline. ${pending.length} hasil hitungan disimpan di antrean lokal.';
      notifyListeners();
      return false;
    }

    if (_isSyncing) return false;

    _isSyncing = true;
    _lastError = null;
    _lastSuccessMessage = null;
    notifyListeners();

    try {
      final result = await _sheets.submitCounts(
        _settings.webAppUrl,
        pending,
        apiKey: _settings.apiKey,
      );

      final syncedSet = result.syncedIds.toSet();
      final syncedTime = DateTime.now();

      _records = _records.map((r) {
        if (syncedSet.contains(r.syncId)) {
          return r.copyWith(
            isSynced: true,
            syncedAt: syncedTime,
            clearSyncError: true,
          );
        }
        return r;
      }).toList();

      await _storage.saveRecords(_records);
      _lastSuccessMessage =
          'Sync berhasil: ${result.insertedCount} baris dikirim ke Google Sheets'
          '${result.skippedDuplicates > 0 ? ' (${result.skippedDuplicates} duplikat dilewati)' : ''}.';
      return true;
    } catch (e) {
      final errMsg = e.toString();
      _records = _records.map((r) {
        if (!r.isSynced) {
          return r.copyWith(syncError: errMsg);
        }
        return r;
      }).toList();
      await _storage.saveRecords(_records);
      _lastError = errMsg;
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> clearSyncedHistory() async {
    _records.removeWhere((r) => r.isSynced);
    await _storage.saveRecords(_records);
    notifyListeners();
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}
