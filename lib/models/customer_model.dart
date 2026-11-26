class Customer {
  final String id;
  final String name;
  final String shopName;
  final String phone;
  final String? bisRegNo;
  final String? gstNo;
  final String? address;
  final DateTime createdAt;

  Customer({
    required this.id,
    required this.name,
    required this.shopName,
    required this.phone,
    this.bisRegNo,
    this.gstNo,
    this.address,
    required this.createdAt,
  });

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      shopName: json['shop_name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      bisRegNo: json['bis_reg_no'] as String?,
      gstNo: json['gst_no'] as String?,
      address: json['address'] as String?,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    final data = <String, dynamic>{
      'name': name,
      'shop_name': shopName,
      'phone': phone,
      'bis_reg_no': bisRegNo,
      'gst_no': gstNo,
      'address': address,
    };
    if (includeId) {
      data['id'] = id;
    }
    return data;
  }
}
