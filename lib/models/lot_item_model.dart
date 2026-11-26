class LotItem {
  final String id;
  final String lotId;
  final int serialNo;
  final String productName; // 'Ring', 'Chain', 'Bangle', etc.
  final double grossWeight; // in grams, e.g. 5.420
  final double? netWeight;
  final String huidNumber; // 6-character alphanumeric, e.g. 'AB12CD'
  final bool isPrinted;
  final DateTime? printedAt;
  final DateTime createdAt;

  LotItem({
    required this.id,
    required this.lotId,
    required this.serialNo,
    required this.productName,
    required this.grossWeight,
    this.netWeight,
    required this.huidNumber,
    this.isPrinted = false,
    this.printedAt,
    required this.createdAt,
  });

  factory LotItem.fromJson(Map<String, dynamic> json) {
    return LotItem(
      id: json['id'] as String,
      lotId: json['lot_id'] as String,
      serialNo: (json['serial_no'] as num?)?.toInt() ?? 1,
      productName: json['product_name'] as String? ?? '',
      grossWeight: (json['gross_weight'] as num?)?.toDouble() ?? 0.0,
      netWeight: (json['net_weight'] as num?)?.toDouble(),
      huidNumber: (json['huid_number'] as String? ?? '').trim().toUpperCase(),
      isPrinted: json['is_printed'] as bool? ?? false,
      printedAt: json['printed_at'] != null ? DateTime.tryParse(json['printed_at'].toString()) : null,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    final data = <String, dynamic>{
      'lot_id': lotId,
      'serial_no': serialNo,
      'product_name': productName,
      'gross_weight': grossWeight,
      'net_weight': netWeight,
      'huid_number': huidNumber.trim().toUpperCase(),
      'is_printed': isPrinted,
      'printed_at': printedAt?.toIso8601String(),
    };
    if (includeId) {
      data['id'] = id;
    }
    return data;
  }

  LotItem copyWith({
    String? id,
    String? lotId,
    int? serialNo,
    String? productName,
    double? grossWeight,
    double? netWeight,
    String? huidNumber,
    bool? isPrinted,
    DateTime? printedAt,
    DateTime? createdAt,
  }) {
    return LotItem(
      id: id ?? this.id,
      lotId: lotId ?? this.lotId,
      serialNo: serialNo ?? this.serialNo,
      productName: productName ?? this.productName,
      grossWeight: grossWeight ?? this.grossWeight,
      netWeight: netWeight ?? this.netWeight,
      huidNumber: huidNumber ?? this.huidNumber,
      isPrinted: isPrinted ?? this.isPrinted,
      printedAt: printedAt ?? this.printedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
