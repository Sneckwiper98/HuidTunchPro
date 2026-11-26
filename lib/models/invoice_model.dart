class InvoiceItem {
  final String id;
  final String invoiceId;
  final String? lotId;
  final String lotNumber;
  final String description;
  final String metalType; // 'GOLD' or 'SILVER'
  final int itemCount;
  final double totalWeight;
  final double ratePerPiece;
  final double amount;

  InvoiceItem({
    required this.id,
    required this.invoiceId,
    this.lotId,
    required this.lotNumber,
    required this.description,
    this.metalType = 'GOLD',
    required this.itemCount,
    required this.totalWeight,
    required this.ratePerPiece,
    required this.amount,
  });

  factory InvoiceItem.fromJson(Map<String, dynamic> json) {
    return InvoiceItem(
      id: json['id'] as String,
      invoiceId: json['invoice_id'] as String? ?? '',
      lotId: json['lot_id'] as String?,
      lotNumber: json['lot_number'] as String? ?? '',
      description: json['description'] as String? ?? 'HUID Label Print & Hallmarking Charges',
      metalType: json['metal_type'] as String? ?? 'GOLD',
      itemCount: (json['item_count'] as num?)?.toInt() ?? 0,
      totalWeight: (json['total_weight'] as num?)?.toDouble() ?? 0.0,
      ratePerPiece: (json['rate_per_piece'] as num?)?.toDouble() ?? 0.0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    final data = <String, dynamic>{
      'invoice_id': invoiceId,
      'lot_id': lotId,
      'lot_number': lotNumber,
      'description': description,
      'metal_type': metalType,
      'item_count': itemCount,
      'total_weight': totalWeight,
      'rate_per_piece': ratePerPiece,
      'amount': amount,
    };
    if (includeId) {
      data['id'] = id;
    }
    return data;
  }
}

class Invoice {
  final String id;
  final String invoiceNumber;
  final String customerId;
  final String customerName;
  final String customerShop;
  final String? customerGstin;
  final String? customerPhone;
  final String? customerAddress;
  final DateTime invoiceDate;
  final String paymentStatus; // 'PAID', 'PENDING'
  final String paymentMode; // 'CASH', 'UPI', 'BANK_TRANSFER'
  final double subtotal;
  final double cgstAmount;
  final double sgstAmount;
  final double igstAmount;
  final double roundOff;
  final double grandTotal;
  final String? notes;
  final List<InvoiceItem> items;
  final DateTime createdAt;

  Invoice({
    required this.id,
    required this.invoiceNumber,
    required this.customerId,
    required this.customerName,
    required this.customerShop,
    this.customerGstin,
    this.customerPhone,
    this.customerAddress,
    required this.invoiceDate,
    this.paymentStatus = 'PENDING',
    this.paymentMode = 'CASH',
    required this.subtotal,
    required this.cgstAmount,
    required this.sgstAmount,
    this.igstAmount = 0.0,
    this.roundOff = 0.0,
    required this.grandTotal,
    this.notes,
    this.items = const [],
    required this.createdAt,
  });

  factory Invoice.fromJson(Map<String, dynamic> json, {List<InvoiceItem> items = const []}) {
    return Invoice(
      id: json['id'] as String,
      invoiceNumber: json['invoice_number'] as String? ?? '',
      customerId: json['customer_id'] as String? ?? '',
      customerName: json['customer_name'] as String? ?? '',
      customerShop: json['customer_shop'] as String? ?? '',
      customerGstin: json['customer_gstin'] as String?,
      customerPhone: json['customer_phone'] as String?,
      customerAddress: json['customer_address'] as String?,
      invoiceDate: DateTime.tryParse(json['invoice_date']?.toString() ?? '') ?? DateTime.now(),
      paymentStatus: json['payment_status'] as String? ?? 'PENDING',
      paymentMode: json['payment_mode'] as String? ?? 'CASH',
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      cgstAmount: (json['cgst_amount'] as num?)?.toDouble() ?? 0.0,
      sgstAmount: (json['sgst_amount'] as num?)?.toDouble() ?? 0.0,
      igstAmount: (json['igst_amount'] as num?)?.toDouble() ?? 0.0,
      roundOff: (json['round_off'] as num?)?.toDouble() ?? 0.0,
      grandTotal: (json['grand_total'] as num?)?.toDouble() ?? 0.0,
      notes: json['notes'] as String?,
      items: items,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    final data = <String, dynamic>{
      'invoice_number': invoiceNumber,
      'customer_id': customerId,
      'customer_name': customerName,
      'customer_shop': customerShop,
      'customer_gstin': customerGstin,
      'customer_phone': customerPhone,
      'customer_address': customerAddress,
      'invoice_date': invoiceDate.toIso8601String(),
      'payment_status': paymentStatus,
      'payment_mode': paymentMode,
      'subtotal': subtotal,
      'cgst_amount': cgstAmount,
      'sgst_amount': sgstAmount,
      'igst_amount': igstAmount,
      'round_off': roundOff,
      'grand_total': grandTotal,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
    if (includeId) {
      data['id'] = id;
    }
    return data;
  }
}
