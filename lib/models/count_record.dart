class VarianceReasons {
  static const List<String> presets = [
    'Barang Rusak / Expired',
    'Salah Penempatan Rak',
    'Transaksi Masuk/Keluar Belum Diinput',
    'Salah Hitung Sebelumnya',
    'Satuan (UoM) Berbeda',
    'Barang Hilang / Shrinkage',
    'Lainnya',
  ];
}

class CountRecord {
  final String syncId;
  final DateTime countedAt;
  final String countDate;
  final String sku;
  final String barcode;
  final String itemName;
  final String zone;
  final String binLocation;
  final String uom;
  final double systemQty;
  final double physicalQty;
  final double variance;
  final String status;
  final String varianceReason;
  final String notes;
  final String counterName;
  final bool isSynced;
  final DateTime? syncedAt;
  final String? syncError;

  const CountRecord({
    required this.syncId,
    required this.countedAt,
    required this.countDate,
    required this.sku,
    required this.barcode,
    required this.itemName,
    required this.zone,
    required this.binLocation,
    required this.uom,
    required this.systemQty,
    required this.physicalQty,
    required this.variance,
    required this.status,
    required this.varianceReason,
    required this.notes,
    required this.counterName,
    this.isSynced = false,
    this.syncedAt,
    this.syncError,
  });

  static double computeVariance(double physicalQty, double systemQty) {
    return physicalQty - systemQty;
  }

  static String computeStatus(double variance) {
    if (variance == 0) return 'MATCH';
    if (variance > 0) return 'SURPLUS';
    return 'SHORTAGE';
  }

  bool get hasVariance => variance != 0;

  factory CountRecord.fromJson(Map<String, dynamic> json) {
    final sys = (json['systemQty'] as num?)?.toDouble() ?? 0;
    final phy = (json['physicalQty'] as num?)?.toDouble() ?? 0;
    final varVal = (json['variance'] as num?)?.toDouble() ?? (phy - sys);
    return CountRecord(
      syncId: (json['syncId'] ?? '').toString(),
      countedAt: DateTime.tryParse((json['countedAt'] ?? '').toString()) ??
          DateTime.now(),
      countDate: (json['countDate'] ?? '').toString(),
      sku: (json['sku'] ?? '').toString(),
      barcode: (json['barcode'] ?? '').toString(),
      itemName: (json['itemName'] ?? '').toString(),
      zone: (json['zone'] ?? '').toString(),
      binLocation: (json['binLocation'] ?? '').toString(),
      uom: (json['uom'] ?? 'PCS').toString(),
      systemQty: sys,
      physicalQty: phy,
      variance: varVal,
      status: (json['status'] ?? computeStatus(varVal)).toString(),
      varianceReason: (json['varianceReason'] ?? '-').toString(),
      notes: (json['notes'] ?? '').toString(),
      counterName: (json['counterName'] ?? '').toString(),
      isSynced: json['isSynced'] == true,
      syncedAt: json['syncedAt'] != null
          ? DateTime.tryParse(json['syncedAt'].toString())
          : null,
      syncError: json['syncError']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'syncId': syncId,
      'countedAt': countedAt.toIso8601String(),
      'countDate': countDate,
      'sku': sku,
      'barcode': barcode,
      'itemName': itemName,
      'zone': zone,
      'binLocation': binLocation,
      'uom': uom,
      'systemQty': systemQty,
      'physicalQty': physicalQty,
      'variance': variance,
      'status': status,
      'varianceReason': varianceReason,
      'notes': notes,
      'counterName': counterName,
      'isSynced': isSynced,
      'syncedAt': syncedAt?.toIso8601String(),
      'syncError': syncError,
    };
  }

  Map<String, dynamic> toSheetPayload() {
    return {
      'syncId': syncId,
      'countedAt': countedAt.toIso8601String(),
      'countDate': countDate,
      'sku': sku,
      'barcode': barcode,
      'itemName': itemName,
      'zone': zone,
      'binLocation': binLocation,
      'uom': uom,
      'systemQty': systemQty,
      'physicalQty': physicalQty,
      'variance': variance,
      'status': status,
      'varianceReason': varianceReason,
      'notes': notes,
      'counterName': counterName,
    };
  }

  CountRecord copyWith({
    bool? isSynced,
    DateTime? syncedAt,
    String? syncError,
    bool clearSyncError = false,
  }) {
    return CountRecord(
      syncId: syncId,
      countedAt: countedAt,
      countDate: countDate,
      sku: sku,
      barcode: barcode,
      itemName: itemName,
      zone: zone,
      binLocation: binLocation,
      uom: uom,
      systemQty: systemQty,
      physicalQty: physicalQty,
      variance: variance,
      status: status,
      varianceReason: varianceReason,
      notes: notes,
      counterName: counterName,
      isSynced: isSynced ?? this.isSynced,
      syncedAt: syncedAt ?? this.syncedAt,
      syncError: clearSyncError ? null : (syncError ?? this.syncError),
    );
  }
}
