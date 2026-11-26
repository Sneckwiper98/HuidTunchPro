import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:huid_print/core/parsers/delivery_voucher_parser.dart';

void main() {
  test('Test DeliveryVoucherParser.parsePdfFile on C:\\Users\\Admin\\Desktop\\sample.pdf', () async {
    final file = File(r'C:\Users\Admin\Desktop\sample.pdf');
    expect(await file.exists(), isTrue, reason: 'sample.pdf should exist on Desktop');

    print('Starting parsePdfFile on sample.pdf...');
    final data = await DeliveryVoucherParser.parsePdfFile(file);

    print('=== PARSED DELIVERY VOUCHER RESULTS ===');
    print('Jeweler Name: ${data.jewelerName}');
    print('Delivery Voucher No: ${data.deliveryVoucherNo}');
    print('Material Category: ${data.materialCategory}');
    print('Voucher Date: ${data.dateTimeVoucher}');
    print('Total Items Count: ${data.items.length}');
    print('Total Calculated Weight: ${data.totalCalculatedWeight.toStringAsFixed(3)} g');
    print('-----------------------------------------');

    for (final item in data.items) {
      print('SNo ${item.sNo}: ${item.itemName} | HUID: ${item.huid} | Tag: ${item.tagId} | Wt: ${item.weight} g');
    }

    expect(data.deliveryVoucherNo, contains('128477915'));
    expect(data.materialCategory, 'GOLD');
    expect(data.items.length, greaterThanOrEqualTo(18));
    expect(data.items.any((i) => i.huid == '7J78VU'), isTrue);
    expect(data.items.any((i) => i.huid == 'GKX4ZF'), isTrue);
  });
}
