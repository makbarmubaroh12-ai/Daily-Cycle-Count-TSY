class CycleItem {
  final String sku;
  final String barcode;
  final String itemName;
  final String category;
  final String zone;
  final String binLocation;
  final String uom;
  final double systemQty;
  final String cycleSchedule;
  final String lastCountedAt;
  final double? lastCountQty;
  final double? lastVariance;
  final String lastCounter;

  const CycleItem({
    required this.sku,
    required this.barcode,
    required this.itemName,
    required this.category,
    required this.zone,
    required this.binLocation,
    required this.uom,
    required this.systemQty,
    this.cycleSchedule = 'Daily',
    this.lastCountedAt = '',
    this.lastCountQty,
    this.lastVariance,
    this.lastCounter = '',
  });

  factory CycleItem.fromJson(Map<String, dynamic> json) {
    return CycleItem(
      sku: (json['sku'] ?? '').toString(),
      barcode: (json['barcode'] ?? '').toString(),
      itemName: (json['itemName'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      zone: (json['zone'] ?? '').toString(),
      binLocation: (json['binLocation'] ?? '').toString(),
      uom: (json['uom'] ?? 'PCS').toString(),
      systemQty: _toDouble(json['systemQty']) ?? 0,
      cycleSchedule: (json['cycleSchedule'] ?? 'Daily').toString(),
      lastCountedAt: (json['lastCountedAt'] ?? '').toString(),
      lastCountQty: _toDouble(json['lastCountQty']),
      lastVariance: _toDouble(json['lastVariance']),
      lastCounter: (json['lastCounter'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sku': sku,
      'barcode': barcode,
      'itemName': itemName,
      'category': category,
      'zone': zone,
      'binLocation': binLocation,
      'uom': uom,
      'systemQty': systemQty,
      'cycleSchedule': cycleSchedule,
      'lastCountedAt': lastCountedAt,
      'lastCountQty': lastCountQty,
      'lastVariance': lastVariance,
      'lastCounter': lastCounter,
    };
  }

  CycleItem copyWith({
    String? sku,
    String? barcode,
    String? itemName,
    String? category,
    String? zone,
    String? binLocation,
    String? uom,
    double? systemQty,
    String? cycleSchedule,
    String? lastCountedAt,
    double? lastCountQty,
    double? lastVariance,
    String? lastCounter,
  }) {
    return CycleItem(
      sku: sku ?? this.sku,
      barcode: barcode ?? this.barcode,
      itemName: itemName ?? this.itemName,
      category: category ?? this.category,
      zone: zone ?? this.zone,
      binLocation: binLocation ?? this.binLocation,
      uom: uom ?? this.uom,
      systemQty: systemQty ?? this.systemQty,
      cycleSchedule: cycleSchedule ?? this.cycleSchedule,
      lastCountedAt: lastCountedAt ?? this.lastCountedAt,
      lastCountQty: lastCountQty ?? this.lastCountQty,
      lastVariance: lastVariance ?? this.lastVariance,
      lastCounter: lastCounter ?? this.lastCounter,
    );
  }

  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return sku.toLowerCase().contains(q) ||
        barcode.toLowerCase().contains(q) ||
        itemName.toLowerCase().contains(q) ||
        binLocation.toLowerCase().contains(q) ||
        zone.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q);
  }

  static double? _toDouble(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
