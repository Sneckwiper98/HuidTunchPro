import '../../models/lot_item_model.dart';
import 'label_format.dart';

class TsplGenerator {
  /// Generates TSPL command sequence for a single jewelry tag
  /// Supports:
  /// - 4 standard sizes: 50x12mm, 60x14mm, 40x10mm, 75x10mm (or custom)
  /// - 2 code formats: Barcode (Code 128) or 2D QR Code
  /// - Payload strictly encodes ONLY [item.huidNumber]
  static String generateSingleTag(
    LotItem item, {
    String centerName = 'HUID CENTER',
    String? ornamentType,
    LabelCodeType codeType = LabelCodeType.barcode,
    double widthMm = 50.0,
    double heightMm = 12.0,
    double gapMm = 2.0,
    int copies = 1,
  }) {
    final buffer = StringBuffer();

    // 1. Setup Label Dimensions & Calibration
    buffer.writeln('SIZE ${widthMm.toStringAsFixed(1)} mm, ${heightMm.toStringAsFixed(1)} mm');
    buffer.writeln('GAP ${gapMm.toStringAsFixed(1)} mm, 0 mm');
    buffer.writeln('DIRECTION 1');
    buffer.writeln('CLS');

    final displayOrnament = JewelryLabelPreset.cleanOrnamentName(
      (ornamentType != null && ornamentType.isNotEmpty)
          ? ornamentType
          : item.productName,
    );

    final totalDotsW = (widthMm * 8).round();
    final isCompact = heightMm <= 10.5;
    final isLarge = heightMm >= 13.5;
    final isLongTail = widthMm >= 70.0;

    // 2. Left Flap: Visual Details (Center Name, Ornament Type, S.No, Gross Wt, HUID)
    final sanitizedCenter = _sanitize(centerName.toUpperCase());
    final maxCenterLen = isCompact ? 18 : (isLarge ? 26 : 22);
    final displayCenter = sanitizedCenter.length > maxCenterLen
        ? sanitizedCenter.substring(0, maxCenterLen)
        : sanitizedCenter;

    final sanitizedOrnament = _sanitize(displayOrnament.toUpperCase());
    final maxOrnLen = isCompact ? 12 : (isLarge ? 16 : 14);
    final shortOrnament = sanitizedOrnament.length > maxOrnLen
        ? sanitizedOrnament.substring(0, maxOrnLen)
        : sanitizedOrnament;

    final serialX = isCompact ? 120 : (isLarge ? 160 : 140);

    if (isCompact) {
      // 10mm height compact layout
      buffer.writeln('TEXT 10, 4, "1", 0, 1, 1, "$displayCenter"');
      buffer.writeln('TEXT 10, 20, "1", 0, 1, 1, "$shortOrnament"');
      buffer.writeln('TEXT $serialX, 20, "1", 0, 1, 1, "#${item.serialNo}"');
      buffer.writeln('TEXT 10, 36, "1", 0, 1, 1, "GW: ${item.grossWeight.toStringAsFixed(3)}g"');
      buffer.writeln('TEXT 10, 54, "1", 0, 1, 1, "HUID: ${item.huidNumber}"');
    } else if (isLarge) {
      // 14mm height spacious layout
      buffer.writeln('TEXT 10, 8, "1", 0, 1, 1, "$displayCenter"');
      buffer.writeln('TEXT 10, 30, "1", 0, 1, 1, "$shortOrnament"');
      buffer.writeln('TEXT $serialX, 30, "1", 0, 1, 1, "#${item.serialNo}"');
      buffer.writeln('TEXT 10, 52, "1", 0, 1, 1, "GW: ${item.grossWeight.toStringAsFixed(3)}g"');
      buffer.writeln('TEXT 10, 76, "2", 0, 1, 1, "HUID: ${item.huidNumber}"');
    } else {
      // 12mm standard layout
      buffer.writeln('TEXT 10, 6, "1", 0, 1, 1, "$displayCenter"');
      buffer.writeln('TEXT 10, 26, "1", 0, 1, 1, "$shortOrnament"');
      buffer.writeln('TEXT $serialX, 26, "1", 0, 1, 1, "#${item.serialNo}"');
      buffer.writeln('TEXT 10, 46, "1", 0, 1, 1, "GW: ${item.grossWeight.toStringAsFixed(3)}g"');
      buffer.writeln('TEXT 10, 66, "2", 0, 1, 1, "HUID: ${item.huidNumber}"');
    }

    // 3. Right Flap: Code (Barcode or QR Code)
    final rightFlapX = isLongTail ? (totalDotsW - 165) : (totalDotsW * 0.56).round();

    if (codeType == LabelCodeType.qrCode) {
      // QR Code (2D Matrix) - native TSPL QR command
      // QRCODE X, Y, ECC_LEVEL, cell_width, mode, rotation, [model, mask,] "content"
      final cellWidth = isCompact ? 3 : (isLarge ? 4 : 3);
      final qrY = isCompact ? 4 : 8;
      final textY = isCompact ? 58 : (isLarge ? 88 : 74);
      final qrX = rightFlapX + 15;

      buffer.writeln('QRCODE $qrX, $qrY, M, $cellWidth, A, 0, M2, S7, "${item.huidNumber}"');
      buffer.writeln('TEXT $qrX, $textY, "1", 0, 1, 1, "${item.huidNumber}"');
    } else {
      // Barcode (1D Code 128)
      // BARCODE X, Y, "128", height, human_readable(0=off, 1=bottom), rotation(0), narrow, wide, "CONTENT"
      final barcodeH = isCompact ? 30 : (isLarge ? 44 : 38);
      final barcodeY = isCompact ? 8 : 14;

      buffer.writeln('BARCODE $rightFlapX, $barcodeY, "128", $barcodeH, 1, 0, 2, 2, "${item.huidNumber}"');
    }

    // 4. Print command
    buffer.writeln('PRINT $copies, 1');

    return buffer.toString();
  }

  /// Generates bulk TSPL commands for all items in a lot
  static String generateBatchTags(
    List<LotItem> items, {
    String centerName = 'HUID CENTER',
    LabelCodeType codeType = LabelCodeType.barcode,
    double widthMm = 50.0,
    double heightMm = 12.0,
    double gapMm = 2.0,
  }) {
    final buffer = StringBuffer();
    for (final item in items) {
      buffer.write(generateSingleTag(
        item,
        centerName: centerName,
        codeType: codeType,
        widthMm: widthMm,
        heightMm: heightMm,
        gapMm: gapMm,
      ));
    }
    return buffer.toString();
  }

  static String _sanitize(String text) {
    return text.replaceAll('"', '').replaceAll("'", '');
  }
}
