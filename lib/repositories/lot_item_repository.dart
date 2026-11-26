import '../core/config/supabase_config.dart';
import '../models/lot_item_model.dart';

class LotItemRepository {
  final _client = SupabaseConfig.client;

  Future<List<LotItem>> getItemsByLot(String lotId) async {
    final response = await _client
        .from('lot_items')
        .select()
        .eq('lot_id', lotId)
        .order('serial_no', ascending: true);

    return (response as List).map((json) => LotItem.fromJson(json)).toList();
  }

  Future<LotItem> addItem({
    required String lotId,
    required int serialNo,
    required String productName,
    required double grossWeight,
    double? netWeight,
    required String huidNumber,
  }) async {
    final response = await _client
        .from('lot_items')
        .insert({
          'lot_id': lotId,
          'serial_no': serialNo,
          'product_name': productName.trim(),
          'gross_weight': grossWeight,
          'net_weight': netWeight,
          'huid_number': huidNumber.trim().toUpperCase(),
        })
        .select()
        .single();

    return LotItem.fromJson(response);
  }

  Future<void> bulkAddItems(List<Map<String, dynamic>> items) async {
    if (items.isEmpty) return;
    await _client.from('lot_items').insert(items);
  }

  Future<void> updateItemHUID({
    required String itemId,
    required String huidNumber,
  }) async {
    await _client.from('lot_items').update({
      'huid_number': huidNumber.trim().toUpperCase(),
    }).eq('id', itemId);
  }

  Future<void> updateBulkHUIDs(List<Map<String, dynamic>> updates) async {
    for (final update in updates) {
      await _client
          .from('lot_items')
          .update({'huid_number': update['huid_number'].toString().trim().toUpperCase()})
          .eq('id', update['id']);
    }
  }

  Future<void> markItemsPrinted(List<String> itemIds) async {
    if (itemIds.isEmpty) return;
    await _client.from('lot_items').update({
      'is_printed': true,
      'printed_at': DateTime.now().toIso8601String(),
    }).inFilter('id', itemIds);
  }

  Future<void> deleteItem(String itemId) async {
    await _client.from('lot_items').delete().eq('id', itemId);
  }
}
