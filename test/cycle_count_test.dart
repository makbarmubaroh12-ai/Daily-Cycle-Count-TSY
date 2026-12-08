import 'package:daily_cycle_count_app/models/count_record.dart';
import 'package:daily_cycle_count_app/models/cycle_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CountRecord variance & status', () {
    test('computes MATCH when physical equals system', () {
      final variance = CountRecord.computeVariance(100, 100);
      expect(variance, 0);
      expect(CountRecord.computeStatus(variance), 'MATCH');
    });

    test('computes SURPLUS when physical exceeds system', () {
      final variance = CountRecord.computeVariance(105, 100);
      expect(variance, 5);
      expect(CountRecord.computeStatus(variance), 'SURPLUS');
    });

    test('computes SHORTAGE when physical is less than system', () {
      final variance = CountRecord.computeVariance(94, 100);
      expect(variance, -6);
      expect(CountRecord.computeStatus(variance), 'SHORTAGE');
    });
  });

  group('CycleItem search & serialization', () {
    const item = CycleItem(
      sku: 'SKU-001',
      barcode: '8991002101011',
      itemName: 'Baut Hex M8 x 30mm',
      category: 'Fastener',
      zone: 'Zone A',
      binLocation: 'A-01-01',
      uom: 'PCS',
      systemQty: 150,
    );

    test('matches query by sku, barcode, name, or bin', () {
      expect(item.matchesQuery('sku-001'), isTrue);
      expect(item.matchesQuery('8991002'), isTrue);
      expect(item.matchesQuery('baut hex'), isTrue);
      expect(item.matchesQuery('a-01-01'), isTrue);
      expect(item.matchesQuery('tidak-ada'), isFalse);
    });

    test('round-trips JSON cleanly', () {
      final restored = CycleItem.fromJson(item.toJson());
      expect(restored.sku, item.sku);
      expect(restored.barcode, item.barcode);
      expect(restored.systemQty, item.systemQty);
      expect(restored.binLocation, item.binLocation);
    });
  });
}
