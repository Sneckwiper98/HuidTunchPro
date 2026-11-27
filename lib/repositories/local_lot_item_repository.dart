import '../core/database/local_database.dart';
import '../models/lot_item_model.dart';

class LocalLotItemRepository {
  Future<List<LotItem>> getItemsByLot(String lotId) async {
    final db = await LocalDatabase.database;
    final results = await db.query(
      'lot_items',
      where: 'lot_id = ?',
      whereArgs: [lotId],
      orderBy: 'serial_no ASC',
    );

    return results.map((row) {
      return LotItem(
        id: row['id'] as String,
        lotId: row['lot_id'] as String,
        serialNo: (row['serial_no'] as num?)?.toInt() ?? 1,
        productName: row['product_name'] as String? ?? '',
        grossWeight: (row['gross_weight'] as num?)?.toDouble() ?? 0.0,
        netWeight: (row['net_weight'] as num?)?.toDouble(),
        huidNumber: (row['huid_number'] as String? ?? '').trim().toUpperCase(),
        isPrinted: (row['is_printed'] as int? ?? 0) == 1,
        printedAt: row['printed_at'] != null ? DateTime.tryParse(row['printed_at'].toString()) : null,
        createdAt: DateTime.tryParse(row['created_at'].toString()) ?? DateTime.now(),
      );
    }).toList();
  }

  Future<LotItem> addItem({
    required String lotId,
    required int serialNo,
    required String productName,
    required double grossWeight,
    double? netWeight,
    required String huidNumber,
  }) async {
    final db = await LocalDatabase.database;
    final id = 'item_${DateTime.now().millisecondsSinceEpoch}_$serialNo';
    final now = DateTime.now();

    final item = LotItem(
      id: id,
      lotId: lotId,
      serialNo: serialNo,
      productName: productName.trim(),
      grossWeight: grossWeight,
      netWeight: netWeight,
      huidNumber: huidNumber.trim().toUpperCase(),
      createdAt: now,
    );

    await db.insert('lot_items', {
      'id': item.id,
      'lot_id': item.lotId,
      'serial_no': item.serialNo,
      'product_name': item.productName,
      'gross_weight': item.grossWeight,
      'net_weight': item.netWeight,
      'huid_number': item.huidNumber,
      'is_printed': 0,
      'created_at': now.toIso8601String(),
    });

    await _recalculateLotStats(lotId);
    return item;
  }

  Future<void> updateBulkHUIDs(List<Map<String, dynamic>> updates) async {
    final db = await LocalDatabase.database;
    final batch = db.batch();

    for (final update in updates) {
      batch.update(
        'lot_items',
        {'huid_number': update['huid_number'].toString().trim().toUpperCase()},
        where: 'id = ?',
        whereArgs: [update['id']],
      );
    }

    await batch.commit(noResult: true);
  }

  Future<void> markItemsPrinted(List<String> itemIds) async {
    if (itemIds.isEmpty) return;
    final db = await LocalDatabase.database;
    final now = DateTime.now().toIso8601String();

    final batch = db.batch();
    for (final id in itemIds) {
      batch.update(
        'lot_items',
        {
          'is_printed': 1,
          'printed_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> deleteItem(String itemId) async {
    final db = await LocalDatabase.database;
    final itemRes = await db.query('lot_items', columns: ['lot_id'], where: 'id = ?', whereArgs: [itemId]);
    if (itemRes.isEmpty) return;
    final lotId = itemRes.first['lot_id'] as String;

    await db.delete('lot_items', where: 'id = ?', whereArgs: [itemId]);
    await _recalculateLotStats(lotId);
  }

  /// Deletes all items belonging to a lot (used when re-importing/refreshing a voucher)
  Future<void> deleteItemsByLotId(String lotId) async {
    final db = await LocalDatabase.database;
    await db.delete('lot_items', where: 'lot_id = ?', whereArgs: [lotId]);
    await _recalculateLotStats(lotId);
  }

  Future<void> _recalculateLotStats(String lotId) async {
    final db = await LocalDatabase.database;
    final stats = await db.rawQuery('''
      SELECT 
        COUNT(*) as total_pieces,
        SUM(gross_weight) as total_gross_weight
      FROM lot_items
      WHERE lot_id = ?
    ''', [lotId]);

    final totalPieces = (stats.first['total_pieces'] as num?)?.toInt() ?? 0;
    final totalWeight = (stats.first['total_gross_weight'] as num?)?.toDouble() ?? 0.0;

    await db.update(
      'lots',
      {
        'total_pieces': totalPieces,
        'total_gross_weight': totalWeight,
      },
      where: 'id = ?',
      whereArgs: [lotId],
    );
  }
}
