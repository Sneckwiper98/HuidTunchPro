import '../core/config/supabase_config.dart';
import '../models/customer_model.dart';

class CustomerRepository {
  final _client = SupabaseConfig.client;

  Future<List<Customer>> getCustomers() async {
    final response = await _client
        .from('customers')
        .select()
        .order('name', ascending: true);

    return (response as List).map((json) => Customer.fromJson(json)).toList();
  }

  Future<Customer> createCustomer({
    required String name,
    required String shopName,
    required String phone,
    String? bisRegNo,
    String? gstNo,
    String? address,
  }) async {
    final response = await _client
        .from('customers')
        .insert({
          'name': name.trim(),
          'shop_name': shopName.trim(),
          'phone': phone.trim(),
          'bis_reg_no': bisRegNo?.trim(),
          'gst_no': gstNo?.trim(),
          'address': address?.trim(),
        })
        .select()
        .single();

    return Customer.fromJson(response);
  }
}
