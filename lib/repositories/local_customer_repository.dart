import '../core/database/local_database.dart';
import '../models/customer_model.dart';

class LocalCustomerRepository {
  Future<List<Customer>> getCustomers() async {
    final db = await LocalDatabase.database;
    final results = await db.query('customers', orderBy: 'name ASC');

    return results.map((json) {
      return Customer(
        id: json['id'] as String,
        name: json['name'] as String,
        shopName: json['shop_name'] as String,
        phone: json['phone'] as String,
        bisRegNo: json['bis_reg_no'] as String?,
        gstNo: json['gst_no'] as String?,
        address: json['address'] as String?,
        createdAt: DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now(),
      );
    }).toList();
  }

  Future<Customer> createCustomer({
    required String name,
    required String shopName,
    required String phone,
    String? bisRegNo,
    String? gstNo,
    String? address,
  }) async {
    final db = await LocalDatabase.database;
    final id = 'cust_${DateTime.now().millisecondsSinceEpoch}';
    final now = DateTime.now();

    final customer = Customer(
      id: id,
      name: name.trim(),
      shopName: shopName.trim(),
      phone: phone.trim(),
      bisRegNo: bisRegNo?.trim(),
      gstNo: gstNo?.trim(),
      address: address?.trim(),
      createdAt: now,
    );

    await db.insert('customers', {
      'id': customer.id,
      'name': customer.name,
      'shop_name': customer.shopName,
      'phone': customer.phone,
      'bis_reg_no': customer.bisRegNo,
      'gst_no': customer.gstNo,
      'address': customer.address,
      'created_at': now.toIso8601String(),
    });

    return customer;
  }
}
