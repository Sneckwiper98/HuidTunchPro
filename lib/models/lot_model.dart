class Lot {
  final String id;
  final String lotNumber;
  final String customerId;
  final String? customerName;
  final String? customerShop;
  final String metalType; // 'GOLD' or 'SILVER'
  final String declaredPurity; // '22K (916)', '18K (750)', etc.
  final double? testedPurity; // XRF result percentage
  final String? tunchReportNo;
  final String status; // 'INWARD', 'TESTED', 'HUID_ALLOCATED', 'LABEL_PRINTED', 'DELIVERED'
  final int totalPieces;
  final double totalGrossWeight;
  final String? remarks;
  final DateTime createdAt;

  Lot({
    required this.id,
    required this.lotNumber,
    required this.customerId,
    this.customerName,
    this.customerShop,
    required this.metalType,
    required this.declaredPurity,
    this.testedPurity,
    this.tunchReportNo,
    required this.status,
    required this.totalPieces,
    required this.totalGrossWeight,
    this.remarks,
    required this.createdAt,
  });

  factory Lot.fromJson(Map<String, dynamic> json) {
    final customer = json['customers'] as Map<String, dynamic>?;
    return Lot(
      id: json['id'] as String,
      lotNumber: json['lot_number'] as String? ?? '',
      customerId: json['customer_id'] as String? ?? '',
      customerName: customer?['name'] as String?,
      customerShop: customer?['shop_name'] as String?,
      metalType: json['metal_type'] as String? ?? 'GOLD',
      declaredPurity: json['declared_purity'] as String? ?? '22K (916)',
      testedPurity: (json['tested_purity'] as num?)?.toDouble(),
      tunchReportNo: json['tunch_report_no'] as String?,
      status: json['status'] as String? ?? 'INWARD',
      totalPieces: (json['total_pieces'] as num?)?.toInt() ?? 0,
      totalGrossWeight: (json['total_gross_weight'] as num?)?.toDouble() ?? 0.0,
      remarks: json['remarks'] as String?,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    final data = <String, dynamic>{
      'lot_number': lotNumber,
      'customer_id': customerId,
      'metal_type': metalType,
      'declared_purity': declaredPurity,
      'tested_purity': testedPurity,
      'tunch_report_no': tunchReportNo,
      'status': status,
      'total_pieces': totalPieces,
      'total_gross_weight': totalGrossWeight,
      'remarks': remarks,
    };
    if (includeId) {
      data['id'] = id;
    }
    return data;
  }
}
