import 'package:flutter_test/flutter_test.dart';
import 'package:huid_print/core/printer/tspl_generator.dart';
import 'package:huid_print/core/printer/label_pdf_generator.dart';
import 'package:huid_print/core/printer/label_format.dart';
import 'package:huid_print/models/lot_item_model.dart';

void main() {
  final testItem = LotItem(
    id: 'test_1',
    lotId: 'lot_1',
    serialNo: 1,
    productName: 'Gold Ring',
    grossWeight: 5.420,
    huidNumber: 'AB12CD',
    createdAt: DateTime.now(),
  );

  group('TsplGenerator Tests', () {
    test('Standard 50x12mm with 1D Barcode', () {
      final tspl = TsplGenerator.generateSingleTag(
        testItem,
        centerName: 'Shree Ram HUID Center',
        codeType: LabelCodeType.barcode,
        widthMm: 50.0,
        heightMm: 12.0,
      );

      expect(tspl, contains('SIZE 50.0 mm, 12.0 mm'));
      expect(tspl, contains('SHREE RAM HUID CENTER'));
      expect(tspl, contains('GOLD RING'));
      expect(tspl, contains('GW: 5.420g'));
      expect(tspl, contains('HUID: AB12CD'));
      expect(tspl, contains('BARCODE 224, 14, "128", 38, 1, 0, 2, 2, "AB12CD"'));
    });

    test('Standard 50x12mm with 2D QR Code', () {
      final tspl = TsplGenerator.generateSingleTag(
        testItem,
        centerName: 'Shree Ram HUID Center',
        codeType: LabelCodeType.qrCode,
        widthMm: 50.0,
        heightMm: 12.0,
      );

      expect(tspl, contains('SIZE 50.0 mm, 12.0 mm'));
      expect(tspl, contains('SHREE RAM HUID CENTER'));
      expect(tspl, contains('QRCODE 239, 8, M, 3, A, 0, M2, S7, "AB12CD"'));
      expect(tspl, contains('TEXT 239, 74, "1", 0, 1, 1, "AB12CD"'));
    });

    test('All 4 Presets generate valid TSPL commands', () {
      for (final preset in JewelryLabelPreset.presets) {
        final tsplBarcode = TsplGenerator.generateSingleTag(
          testItem,
          codeType: LabelCodeType.barcode,
          widthMm: preset.widthMm,
          heightMm: preset.heightMm,
        );
        expect(tsplBarcode, contains('SIZE ${preset.widthMm.toStringAsFixed(1)} mm, ${preset.heightMm.toStringAsFixed(1)} mm'));
        expect(tsplBarcode, contains('BARCODE'));

        final tsplQr = TsplGenerator.generateSingleTag(
          testItem,
          codeType: LabelCodeType.qrCode,
          widthMm: preset.widthMm,
          heightMm: preset.heightMm,
        );
        expect(tsplQr, contains('QRCODE'));
        expect(tsplQr, contains('AB12CD'));
      }
    });

    test('Cleans tag ID suffix and prints only pure item name', () {
      final itemWithTag = LotItem(
        id: 'test_tag_1',
        lotId: 'lot_1',
        serialNo: 2,
        productName: 'Gold Ornaments (PATEL 1)',
        grossWeight: 14.250,
        huidNumber: 'XY9876',
        createdAt: DateTime.now(),
      );

      expect(JewelryLabelPreset.cleanOrnamentName('Gold Ornaments (PATEL 1)'), equals('Gold Ornaments'));
      expect(JewelryLabelPreset.cleanOrnamentName('Ring (TAG-12)'), equals('Ring'));
      expect(JewelryLabelPreset.cleanOrnamentName('Chain'), equals('Chain'));

      final tspl = TsplGenerator.generateSingleTag(itemWithTag);
      expect(tspl, contains('GOLD ORNAMENTS'));
      expect(tspl, isNot(contains('(PATEL 1)')));
      expect(tspl, isNot(contains('PATEL 1')));
    });
  });

  group('LabelPdfGenerator Tests', () {
    test('Generates PDF with 1D Barcode across all 4 presets', () async {
      for (final preset in JewelryLabelPreset.presets) {
        final pdfBytes = await LabelPdfGenerator.generateBatchPdf(
          [testItem],
          centerName: 'Shree Ram HUID Center',
          codeType: LabelCodeType.barcode,
          widthMm: preset.widthMm,
          heightMm: preset.heightMm,
        );
        expect(pdfBytes, isNotEmpty);
        expect(pdfBytes.length, greaterThan(500));
      }
    });

    test('Generates PDF with 2D QR Code across all 4 presets', () async {
      for (final preset in JewelryLabelPreset.presets) {
        final pdfBytes = await LabelPdfGenerator.generateBatchPdf(
          [testItem],
          centerName: 'Shree Ram HUID Center',
          codeType: LabelCodeType.qrCode,
          widthMm: preset.widthMm,
          heightMm: preset.heightMm,
        );
        expect(pdfBytes, isNotEmpty);
        expect(pdfBytes.length, greaterThan(500));
      }
    });
  });
}
