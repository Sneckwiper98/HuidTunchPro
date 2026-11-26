import 'package:flutter_test/flutter_test.dart';
import 'package:huid_print/core/parsers/delivery_voucher_parser.dart';

void main() {
  test('DeliveryVoucherParser parses official BIS Delivery Voucher text', () {
    const sampleVoucherText = '''
DELIVERY VOUCHER
REQUEST NO : 119758002 JOB NO : 129276335
DELIVERY VOUCHER : 128477915 LICENSE NO : 7673389
LICENSE VALIDITY : 2023-11-20 GST NUMBER : NA
MATERIAL CATEGORY : Gold PAN NUMBER : NA
JEWELER NAME : PATEL JEWELLERS PRIVATE LIMITED
JEWELER ADDRESS : SHOP NO. 34, SAHAYOG NAGAR, JOSHI ALI
DATE & TIME OF VOUCHER : 2026-11-09
AHC NAME : SHRI SADGURU HALLMARKING CENTER
AHC Recognition Number : WRO/RAHC/R-400873
AHC ADDRESS : SHOP NO.28, SURMALHAR CHS, PLOT NO.43, SECTOR 36,K

ARTICLES WEIGHT
TOTAL ARTICLES SENT BY JEWELER : 19
TOTAL ARTICLES RECIEVED BY AHC : 19
TOTAL WEIGHT DECLARED BY JEWELER : 105.28 gms
TOTAL NET WEIGHT DECLARED BY JEWELER : 0.0 gms
WEIGHT OBSERVED BY AHC : 105.28 gms

ACCEPTED ITEMS DETAILS
SNo. Item Quantity HUID Tag Id Weight of Article(in grams)
1 Gold Ornaments 1 7J78VU PATEL 1 3.82
2 Gold Ornaments 1 14S2HP PATEL 2 5.09
3 Gold Ornaments 1 QLFL4Z PATEL 3 2.12
4 Gold Ornaments 1 2ATS8U PATEL 4 2.07
5 Gold Ornaments 1 THECWJ PATEL 5 2.16
6 Gold Ornaments 1 FRWZT6 PATEL 6 2.16
7 Gold Ornaments 1 UII83S PATEL 7 5.25
8 Gold Ornaments 1 7KGIQS PATEL 8 4.0
9 Gold Ornaments 1 1W5KX8 PATEL 9 5.31
10 Gold Ornaments 1 7PAJB5 PATEL 18 7.01
11 Gold Ornaments 1 6CR4LX PATEL 10 5.0
12 Gold Ornaments 1 S2INMU PATEL 11 2.62
13 Gold Ornaments 1 M8PZG9 PATEL 12 3.65
14 Gold Ornaments 1 1XUTT3 PATEL 13 5.06
15 Gold Ornaments 1 WJPZLN PATEL 14 10.0
16 Gold Ornaments 1 R51RKF PATEL 15 10.29
17 Gold Ornaments 1 E8LRAQ PATEL 16 10.7
18 Gold Ornaments 1 BA1D1H PATEL 17 11.08
19 Gold Ornaments 1 GKX4ZF PATEL 19 7.02

REJECTED ITEMS DETAILS
SNo. No. Of Units Item
''';

    final parsed = DeliveryVoucherParser.parsePlainText(sampleVoucherText);

    expect(parsed.jewelerName, equals('PATEL JEWELLERS PRIVATE LIMITED'));
    expect(parsed.deliveryVoucherNo, equals('128477915'));
    expect(parsed.materialCategory, equals('GOLD'));
    expect(parsed.dateTimeVoucher, equals('2026-11-09'));
    expect(parsed.items.length, equals(19));

    // First item
    expect(parsed.items[0].sNo, equals(1));
    expect(parsed.items[0].huid, equals('7J78VU'));
    expect(parsed.items[0].tagId, equals('PATEL 1'));
    expect(parsed.items[0].weight, equals(3.82));

    // 19th item
    expect(parsed.items[18].sNo, equals(19));
    expect(parsed.items[18].huid, equals('GKX4ZF'));
    expect(parsed.items[18].tagId, equals('PATEL 19'));
    expect(parsed.items[18].weight, equals(7.02));

    // Total accepted items weight
    expect(parsed.totalCalculatedWeight, closeTo(104.41, 0.01));
  });
}
