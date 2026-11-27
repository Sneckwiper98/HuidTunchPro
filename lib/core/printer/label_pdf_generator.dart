import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../models/lot_item_model.dart';
import 'label_format.dart';

class LabelPdfGenerator {
  /// Generates a PDF designed specifically for thermal jewelry label rolls
  /// Supports:
  /// - 4 standard sizes (50x12mm, 60x14mm, 40x10mm, 75x10mm)
  /// - Both 1D Barcode (Code 128) and 2D QR Code
  /// - Barcode & QR code strictly encode ONLY [item.huidNumber]
  static Future<Uint8List> generateBatchPdf(
    List<LotItem> items, {
    String centerName = 'HUID CENTER',
    LabelCodeType codeType = LabelCodeType.barcode,
    double widthMm = 50.0,
    double heightMm = 12.0,
  }) async {
    final doc = pw.Document();

    final pageFormat = PdfPageFormat(
      widthMm * PdfPageFormat.mm,
      heightMm * PdfPageFormat.mm,
      marginAll: 0.6 * PdfPageFormat.mm,
    );

    final isCompact = heightMm <= 10.5;
    final isLarge = heightMm >= 13.5;
    final isLongTail = widthMm >= 70.0;

    for (final item in items) {
      final displayOrnament = JewelryLabelPreset.cleanOrnamentName(item.productName).toUpperCase();
      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          build: (pw.Context context) {
            return pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                // Left Flap: Details (Center Name, Ornament Type, S.No, Gross Wt, HUID Text)
                pw.Expanded(
                  flex: isLongTail ? 4 : 5,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
                    children: [
                      // Center Name Header
                      pw.Text(
                        centerName.toUpperCase(),
                        style: pw.TextStyle(
                          fontSize: isCompact ? 4.2 : (isLarge ? 5.4 : 4.8),
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blueGrey800,
                        ),
                        maxLines: 1,
                      ),
                      // Ornament Type & Serial No
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Expanded(
                            child: pw.Text(
                              displayOrnament,
                              style: pw.TextStyle(
                                fontSize: isCompact ? 5.2 : (isLarge ? 6.5 : 5.8),
                                fontWeight: pw.FontWeight.bold,
                              ),
                              maxLines: 1,
                            ),
                          ),
                          pw.Text(
                            '#${item.serialNo}',
                            style: pw.TextStyle(
                              fontSize: isCompact ? 4.8 : (isLarge ? 6.0 : 5.5),
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      // Gross Weight
                      pw.Text(
                        'GW: ${item.grossWeight.toStringAsFixed(3)} g',
                        style: pw.TextStyle(
                          fontSize: isCompact ? 5.0 : (isLarge ? 6.0 : 5.5),
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      // HUID Number
                      pw.Text(
                        'HUID: ${item.huidNumber}',
                        style: pw.TextStyle(
                          fontSize: isCompact ? 5.2 : (isLarge ? 6.5 : 6.0),
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.amber900,
                        ),
                      ),
                    ],
                  ),
                ),

                // Center Gap / Tail spacing
                pw.SizedBox(
                  width: isLongTail ? 22 * PdfPageFormat.mm : 3 * PdfPageFormat.mm,
                ),

                // Right Flap: Barcode or QR Code
                // CRITICAL: Payload strictly encodes item.huidNumber
                pw.Expanded(
                  flex: isLongTail ? 4 : 5,
                  child: pw.Column(
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    children: [
                      pw.Container(
                        height: isCompact ? 16 : (isLarge ? 22 : 18),
                        child: pw.BarcodeWidget(
                          barcode: codeType == LabelCodeType.qrCode
                              ? pw.Barcode.qrCode()
                              : pw.Barcode.code128(),
                          data: item.huidNumber.isNotEmpty ? item.huidNumber : 'EMPTY',
                          drawText: false,
                        ),
                      ),
                      pw.SizedBox(height: 1),
                      pw.Text(
                        item.huidNumber,
                        style: pw.TextStyle(
                          fontSize: isCompact ? 4.8 : (isLarge ? 6.0 : 5.5),
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    return doc.save();
  }
}
