import 'package:sqflite/sqflite.dart';
import '../core/database/local_database.dart';
import '../models/invoice_model.dart';
import '../models/lot_model.dart';

class LocalInvoiceRepository {
  Future<Database> get _db async {
    final db = await LocalDatabase.database;
    await LocalDatabase.ensureBillingTables(db);
    return db;
  }

  /// Generates the next sequential invoice number (e.g. INV-2026-0001)
  Future<String> getNextInvoiceNumber() async {
    final db = await _db;
    final year = DateTime.now().year;
    final result = await db.rawQuery(
      'SELECT invoice_number FROM invoices WHERE invoice_number LIKE ? ORDER BY created_at DESC LIMIT 1',
      ['INV-$year-%'],
    );

    if (result.isEmpty) {
      return 'INV-$year-0001';
    }

    final lastNum = result.first['invoice_number'] as String;
    final parts = lastNum.split('-');
    if (parts.length >= 3) {
      final seq = int.tryParse(parts.last) ?? 0;
      final nextSeq = (seq + 1).toString().padLeft(4, '0');
      return 'INV-$year-$nextSeq';
    }

    return 'INV-$year-${DateTime.now().millisecondsSinceEpoch % 10000}';
  }

  /// Creates a complete Tax Invoice with line items
  Future<Invoice> createInvoice({
    required Invoice invoice,
    required List<InvoiceItem> items,
  }) async {
    final db = await _db;
    final invoiceId = invoice.id.isNotEmpty
        ? invoice.id
        : 'inv_${DateTime.now().millisecondsSinceEpoch}';

    String invoiceNumber = invoice.invoiceNumber;
    if (invoiceNumber.isEmpty) {
      invoiceNumber = await getNextInvoiceNumber();
    }

    await db.transaction((txn) async {
      // 1. Insert Invoice Header
      final invoiceData = invoice.toJson(includeId: true);
      invoiceData['id'] = invoiceId;
      invoiceData['invoice_number'] = invoiceNumber;
      await txn.insert('invoices', invoiceData, conflictAlgorithm: ConflictAlgorithm.replace);

      // 2. Insert Invoice Line Items
      for (int i = 0; i < items.length; i++) {
        final item = items[i];
        final itemId = item.id.isNotEmpty ? item.id : 'item_${invoiceId}_$i';
        final itemData = item.toJson(includeId: true);
        itemData['id'] = itemId;
        itemData['invoice_id'] = invoiceId;
        await txn.insert('invoice_items', itemData, conflictAlgorithm: ConflictAlgorithm.replace);

        // 3. Update Lot status to 'INVOICED' if associated with a lot
        if (item.lotId != null && item.lotId!.isNotEmpty) {
          await txn.update(
            'lots',
            {'status': 'INVOICED'},
            where: 'id = ?',
            whereArgs: [item.lotId],
          );
        }
      }
    });

    return (await getInvoiceById(invoiceId)) ?? invoice;
  }

  /// Retrieves an invoice by ID with its items
  Future<Invoice?> getInvoiceById(String id) async {
    final db = await _db;
    final results = await db.query('invoices', where: 'id = ?', whereArgs: [id]);
    if (results.isEmpty) return null;

    final itemResults = await db.query('invoice_items', where: 'invoice_id = ?', whereArgs: [id]);
    final items = itemResults.map((r) => InvoiceItem.fromJson(r)).toList();

    return Invoice.fromJson(results.first, items: items);
  }

  /// Fetches all generated invoices (latest first)
  Future<List<Invoice>> getAllInvoices({String? customerId}) async {
    final db = await _db;
    List<Map<String, dynamic>> results;

    if (customerId != null && customerId.isNotEmpty && customerId != 'ALL') {
      results = await db.query(
        'invoices',
        where: 'customer_id = ?',
        whereArgs: [customerId],
        orderBy: 'created_at DESC',
      );
    } else {
      results = await db.query('invoices', orderBy: 'created_at DESC');
    }

    final invoices = <Invoice>[];
    for (final row in results) {
      final invId = row['id'] as String;
      final itemResults = await db.query('invoice_items', where: 'invoice_id = ?', whereArgs: [invId]);
      final items = itemResults.map((r) => InvoiceItem.fromJson(r)).toList();
      invoices.add(Invoice.fromJson(row, items: items));
    }

    return invoices;
  }

  /// Finds unbilled lots for a customer (or all customers)
  /// An unbilled lot is one that has NOT been included in any invoice_items yet.
  Future<List<Lot>> getUnbilledLots({String? customerId}) async {
    final db = await _db;
    
    // Subquery selecting all lot_ids present in invoice_items
    String sql = '''
      SELECT l.*, c.name as customer_name, c.shop_name as customer_shop
      FROM lots l
      LEFT JOIN customers c ON l.customer_id = c.id
      WHERE l.id NOT IN (
        SELECT DISTINCT lot_id FROM invoice_items WHERE lot_id IS NOT NULL AND lot_id != ''
      )
    ''';

    List<dynamic> args = [];
    if (customerId != null && customerId.isNotEmpty && customerId != 'ALL') {
      sql += ' AND l.customer_id = ?';
      args.add(customerId);
    }

    sql += ' ORDER BY l.created_at DESC';

    final results = await db.rawQuery(sql, args);
    return results.map((r) => Lot.fromJson(r)).toList();
  }

  /// Updates payment status (e.g. 'PAID', 'PENDING') and payment mode
  Future<void> updatePaymentStatus(String invoiceId, String status, String mode) async {
    final db = await _db;
    await db.update(
      'invoices',
      {
        'payment_status': status,
        'payment_mode': mode,
      },
      where: 'id = ?',
      whereArgs: [invoiceId],
    );
  }

  /// Deletes an invoice and reverts associated lots back to 'LABEL_PRINTED'
  Future<void> deleteInvoice(String invoiceId) async {
    final db = await _db;
    final items = await db.query('invoice_items', where: 'invoice_id = ?', whereArgs: [invoiceId]);

    await db.transaction((txn) async {
      for (final item in items) {
        final lotId = item['lot_id'] as String?;
        if (lotId != null && lotId.isNotEmpty) {
          await txn.update(
            'lots',
            {'status': 'LABEL_PRINTED'},
            where: 'id = ?',
            whereArgs: [lotId],
          );
        }
      }

      await txn.delete('invoice_items', where: 'invoice_id = ?', whereArgs: [invoiceId]);
      await txn.delete('invoices', where: 'id = ?', whereArgs: [invoiceId]);
    });
  }
}
