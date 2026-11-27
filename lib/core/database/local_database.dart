import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class LocalDatabase {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      await _ensureAllTables(_database!);
      return _database!;
    }
    _database = await _initDatabase();
    await _ensureAllTables(_database!);
    return _database!;
  }

  static Future<Database> _initDatabase() async {
    // 1. Initialize FFI for Windows Desktop and Linux
    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    // 2. Resolve proper persistent directory on OS
    String dbPath;
    if (Platform.isWindows) {
      final docDir = await getApplicationDocumentsDirectory();
      final appFolder = Directory(p.join(docDir.path, 'HuidPrint'));
      if (!await appFolder.exists()) {
        await appFolder.create(recursive: true);
      }
      dbPath = p.join(appFolder.path, 'huid_print_local.db');
    } else {
      final defaultDatabasesPath = await getDatabasesPath();
      dbPath = p.join(defaultDatabasesPath, 'huid_print_local.db');
    }

    debugPrint('Local SQLite Database Location: $dbPath');

    return await openDatabase(
      dbPath,
      version: 3,
      onCreate: (db, version) async {
        await _ensureAllTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        await _ensureAllTables(db);
      },
      onOpen: (db) async {
        await _ensureAllTables(db);
      },
    );
  }

  /// Ensures all 7 system tables exist and default seeds are populated
  static Future<void> _ensureAllTables(Database db) async {
    // 1. Customers Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS customers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        shop_name TEXT NOT NULL,
        phone TEXT NOT NULL,
        bis_reg_no TEXT,
        gst_no TEXT,
        address TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 2. Lots Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS lots (
        id TEXT PRIMARY KEY,
        lot_number TEXT UNIQUE NOT NULL,
        customer_id TEXT NOT NULL,
        metal_type TEXT NOT NULL DEFAULT 'GOLD',
        declared_purity TEXT NOT NULL,
        tested_purity REAL,
        tunch_report_no TEXT,
        status TEXT NOT NULL DEFAULT 'INWARD',
        total_pieces INTEGER NOT NULL DEFAULT 0,
        total_gross_weight REAL NOT NULL DEFAULT 0.000,
        remarks TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (customer_id) REFERENCES customers (id) ON DELETE RESTRICT
      )
    ''');

    // 3. Lot Items Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS lot_items (
        id TEXT PRIMARY KEY,
        lot_id TEXT NOT NULL,
        serial_no INTEGER NOT NULL,
        product_name TEXT NOT NULL,
        gross_weight REAL NOT NULL,
        net_weight REAL,
        huid_number TEXT NOT NULL,
        is_printed INTEGER NOT NULL DEFAULT 0,
        printed_at TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (lot_id) REFERENCES lots (id) ON DELETE CASCADE
      )
    ''');

    // 4. App Settings Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    // 5. Invoices Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS invoices (
        id TEXT PRIMARY KEY,
        invoice_number TEXT UNIQUE NOT NULL,
        customer_id TEXT NOT NULL,
        customer_name TEXT NOT NULL,
        customer_shop TEXT NOT NULL,
        customer_gstin TEXT,
        customer_phone TEXT,
        customer_address TEXT,
        invoice_date TEXT NOT NULL,
        payment_status TEXT NOT NULL DEFAULT 'PENDING',
        payment_mode TEXT NOT NULL DEFAULT 'CASH',
        subtotal REAL NOT NULL DEFAULT 0.0,
        cgst_amount REAL NOT NULL DEFAULT 0.0,
        sgst_amount REAL NOT NULL DEFAULT 0.0,
        igst_amount REAL NOT NULL DEFAULT 0.0,
        round_off REAL NOT NULL DEFAULT 0.0,
        grand_total REAL NOT NULL DEFAULT 0.0,
        notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (customer_id) REFERENCES customers (id) ON DELETE RESTRICT
      )
    ''');

    // 6. Invoice Items Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS invoice_items (
        id TEXT PRIMARY KEY,
        invoice_id TEXT NOT NULL,
        lot_id TEXT,
        lot_number TEXT NOT NULL,
        description TEXT NOT NULL,
        metal_type TEXT NOT NULL DEFAULT 'GOLD',
        item_count INTEGER NOT NULL DEFAULT 0,
        total_weight REAL NOT NULL DEFAULT 0.0,
        rate_per_piece REAL NOT NULL DEFAULT 0.0,
        amount REAL NOT NULL DEFAULT 0.0,
        FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE CASCADE
      )
    ''');

    // 7. Users Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY,
        username TEXT UNIQUE NOT NULL,
        display_name TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'operator',
        password_hash TEXT NOT NULL,
        phone TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        last_login_at TEXT
      )
    ''');

    // Seed default sample customers if empty
    final custCountRes = await db.rawQuery('SELECT COUNT(*) as cnt FROM customers');
    final custCount = custCountRes.isNotEmpty ? (custCountRes.first['cnt'] as num).toInt() : 0;
    if (custCount == 0) {
      final now = DateTime.now().toIso8601String();
      await db.insert('customers', {
        'id': 'cust_001',
        'name': 'Ramesh Verma',
        'shop_name': 'Verma Jewellers',
        'phone': '9876543210',
        'bis_reg_no': 'BIS-JWL-MH-00124',
        'address': 'Zaveri Bazaar, Mumbai',
        'created_at': now,
      });

      await db.insert('customers', {
        'id': 'cust_002',
        'name': 'Anil Sharma',
        'shop_name': 'Shree Ram Gold Arts',
        'phone': '9822012345',
        'bis_reg_no': 'BIS-JWL-DL-00981',
        'address': 'Karol Bagh, New Delhi',
        'created_at': now,
      });
    }

    // Seed default admin, operator, and developer if empty
    final userCountRes = await db.rawQuery('SELECT COUNT(*) as cnt FROM users');
    final userCount = userCountRes.isNotEmpty ? (userCountRes.first['cnt'] as num).toInt() : 0;
    if (userCount == 0) {
      final now = DateTime.now().toIso8601String();
      await db.insert('users', {
        'id': 'usr_dev',
        'username': 'isecure',
        'display_name': 'iSecure Systems Developer',
        'role': 'developer',
        'password_hash': '9326',
        'phone': '+91 9326770568',
        'is_active': 1,
        'created_at': now,
      });

      await db.insert('users', {
        'id': 'usr_admin',
        'username': 'admin',
        'display_name': 'Center Administrator',
        'role': 'admin',
        'password_hash': 'admin123',
        'phone': '9876543210',
        'is_active': 1,
        'created_at': now,
      });

      await db.insert('users', {
        'id': 'usr_op',
        'username': 'operator',
        'display_name': 'Billing & Tag Operator',
        'role': 'operator',
        'password_hash': '1234',
        'phone': '9822012345',
        'is_active': 1,
        'created_at': now,
      });
    }
  }

  /// Backward compatibility alias
  static Future<void> ensureBillingTables(Database db) async {
    await _ensureAllTables(db);
  }
}
