import '../core/config/supabase_config.dart';
import '../models/lot_model.dart';

class LotRepository {
  final _client = SupabaseConfig.client;

  Future<List<Lot>> getLots() async {
    final response = await _client
        .from('lots')
        .select('*, customers(name, shop_name)')
        .order('created_at', ascending: false);

    return (response as List).map((json) => Lot.fromJson(json)).toList();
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
    final response = await _client
        .from('lots')
        .insert({
          'lot_number': lotNumber.trim().toUpperCase(),
          'customer_id': customerId,
          'metal_type': metalType,
          'declared_purity': declaredPurity,
          'tested_purity': testedPurity,
          'tunch_report_no': tunchReportNo?.trim(),
          'status': 'INWARD',
          'total_pieces': 0,
          'total_gross_weight': 0.0,
          'remarks': remarks?.trim(),
        })
        .select('*, customers(name, shop_name)')
        .single();

    return Lot.fromJson(response);
  }

  Future<void> updateLotStatus(String lotId, String status) async {
    await _client.from('lots').update({'status': status}).eq('id', lotId);
  }

  Future<void> updateTunchDetails({
    required String lotId,
    required double testedPurity,
    required String tunchReportNo,
  }) async {
    await _client.from('lots').update({
      'tested_purity': testedPurity,
      'tunch_report_no': tunchReportNo.trim(),
      'status': 'TESTED',
    }).eq('id', lotId);
  }
}
