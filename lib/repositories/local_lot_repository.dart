import '../core/database/local_database.dart';
import '../models/lot_model.dart';

class LocalLotRepository {
  Future<List<Lot>> getLots() async {
    final db = await LocalDatabase.database;
    final query = '''
      SELECT 
        l.*,
        c.name AS customer_name,
        c.shop_name AS customer_shop
      FROM lots l
      LEFT JOIN customers c ON l.customer_id = c.id
      ORDER BY l.created_at DESC
    ''';

    final results = await db.rawQuery(query);

    return results.map((row) {
      return Lot(
        id: row['id'] as String,
        lotNumber: row['lot_number'] as String,
        customerId: row['customer_id'] as String,
        customerName: row['customer_name'] as String?,
        customerShop: row['customer_shop'] as String?,
        metalType: row['metal_type'] as String? ?? 'GOLD',
        declaredPurity: row['declared_purity'] as String? ?? '22K (916)',
        testedPurity: (row['tested_purity'] as num?)?.toDouble(),
        tunchReportNo: row['tunch_report_no'] as String?,
        status: row['status'] as String? ?? 'INWARD',
        totalPieces: (row['total_pieces'] as num?)?.toInt() ?? 0,
        totalGrossWeight: (row['total_gross_weight'] as num?)?.toDouble() ?? 0.0,
        remarks: row['remarks'] as String?,
        createdAt: DateTime.tryParse(row['created_at'].toString()) ?? DateTime.now(),
      );
    }).toList();
  }

  Future<Lot?> getLotByNumber(String lotNumber) async {
    final db = await LocalDatabase.database;
    final results = await db.rawQuery('''
      SELECT 
        l.*,
        c.name AS customer_name,
        c.shop_name AS customer_shop
      FROM lots l
      LEFT JOIN customers c ON l.customer_id = c.id
      WHERE l.lot_number = ?
      LIMIT 1
    ''', [lotNumber.trim().toUpperCase()]);

    if (results.isEmpty) return null;
    final row = results.first;
    return Lot(
      id: row['id'] as String,
      lotNumber: row['lot_number'] as String,
      customerId: row['customer_id'] as String,
      customerName: row['customer_name'] as String?,
      customerShop: row['customer_shop'] as String?,
      metalType: row['metal_type'] as String? ?? 'GOLD',
      declaredPurity: row['declared_purity'] as String? ?? '22K (916)',
      testedPurity: (row['tested_purity'] as num?)?.toDouble(),
      tunchReportNo: row['tunch_report_no'] as String?,
      status: row['status'] as String? ?? 'INWARD',
      totalPieces: (row['total_pieces'] as num?)?.toInt() ?? 0,
      totalGrossWeight: (row['total_gross_weight'] as num?)?.toDouble() ?? 0.0,
      remarks: row['remarks'] as String?,
      createdAt: DateTime.tryParse(row['created_at'].toString()) ?? DateTime.now(),
    );
  }

  Future<Lot> updateLotDetails({
    required String id,
    required String customerId,
    required String metalType,
    required String declaredPurity,
    double? testedPurity,
    String? tunchReportNo,
    String? remarks,
  }) async {
    final db = await LocalDatabase.database;
    await db.update(
      'lots',
      {
        'customer_id': customerId,
        'metal_type': metalType,
        'declared_purity': declaredPurity,
        if (testedPurity != null) 'tested_purity': testedPurity,
        if (tunchReportNo != null) 'tunch_report_no': tunchReportNo.trim(),
        if (remarks != null) 'remarks': remarks.trim(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    final results = await db.rawQuery('''
      SELECT 
        l.*,
        c.name AS customer_name,
        c.shop_name AS customer_shop
      FROM lots l
      LEFT JOIN customers c ON l.customer_id = c.id
      WHERE l.id = ?
    ''', [id]);

    final row = results.first;
    return Lot(
      id: id,
      lotNumber: row['lot_number'] as String,
      customerId: row['customer_id'] as String,
      customerName: row['customer_name'] as String?,
      customerShop: row['customer_shop'] as String?,
      metalType: row['metal_type'] as String? ?? 'GOLD',
      declaredPurity: row['declared_purity'] as String? ?? '22K (916)',
      testedPurity: (row['tested_purity'] as num?)?.toDouble(),
      tunchReportNo: row['tunch_report_no'] as String?,
      status: row['status'] as String? ?? 'INWARD',
      totalPieces: (row['total_pieces'] as num?)?.toInt() ?? 0,
      totalGrossWeight: (row['total_gross_weight'] as num?)?.toDouble() ?? 0.0,
      remarks: row['remarks'] as String?,
      createdAt: DateTime.tryParse(row['created_at'].toString()) ?? DateTime.now(),
    );
  }

  Future<Lot> createLot({
    required String lotNumber,
    required String customerId,
    required String metalType,
    required String declaredPurity,
    double? testedPurity,
    String? tunchReportNo,
    String? remarks,
  }) async {
    final cleanLotNo = lotNumber.trim().toUpperCase();

    // Check if lot already exists to prevent UNIQUE constraint failure
    final existing = await getLotByNumber(cleanLotNo);
    if (existing != null) {
      return await updateLotDetails(
        id: existing.id,
        customerId: customerId,
        metalType: metalType,
        declaredPurity: declaredPurity,
        testedPurity: testedPurity,
        tunchReportNo: tunchReportNo,
        remarks: remarks,
      );
    }

    final db = await LocalDatabase.database;
    final id = 'lot_${DateTime.now().millisecondsSinceEpoch}';
    final now = DateTime.now();

    await db.insert('lots', {
      'id': id,
      'lot_number': cleanLotNo,
      'customer_id': customerId,
      'metal_type': metalType,
      'declared_purity': declaredPurity,
      'tested_purity': testedPurity,
      'tunch_report_no': tunchReportNo?.trim(),
      'status': 'INWARD',
      'total_pieces': 0,
      'total_gross_weight': 0.0,
      'remarks': remarks?.trim(),
      'created_at': now.toIso8601String(),
    });

    // Fetch created lot with customer information
    final results = await db.rawQuery('''
      SELECT 
        l.*,
        c.name AS customer_name,
        c.shop_name AS customer_shop
      FROM lots l
      LEFT JOIN customers c ON l.customer_id = c.id
      WHERE l.id = ?
    ''', [id]);

    final row = results.first;
    return Lot(
      id: id,
      lotNumber: row['lot_number'] as String,
      customerId: row['customer_id'] as String,
      customerName: row['customer_name'] as String?,
      customerShop: row['customer_shop'] as String?,
      metalType: row['metal_type'] as String? ?? 'GOLD',
      declaredPurity: row['declared_purity'] as String? ?? '22K (916)',
      testedPurity: (row['tested_purity'] as num?)?.toDouble(),
      tunchReportNo: row['tunch_report_no'] as String?,
      status: row['status'] as String? ?? 'INWARD',
      totalPieces: 0,
      totalGrossWeight: 0.0,
      remarks: row['remarks'] as String?,
      createdAt: now,
    );
  }

  Future<void> updateLotStatus(String lotId, String status) async {
    final db = await LocalDatabase.database;
    await db.update(
      'lots',
      {'status': status},
      where: 'id = ?',
      whereArgs: [lotId],
    );
  }
}
