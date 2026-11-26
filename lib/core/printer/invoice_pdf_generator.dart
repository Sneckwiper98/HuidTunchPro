import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../models/invoice_model.dart';
import '../../models/app_settings_model.dart';

class InvoicePdfGenerator {
  /// Generates a standard A4 GST Tax Invoice PDF document for a party / jeweler
  static Future<Uint8List> generateInvoicePdf({
    required Invoice invoice,
    required UserCenterSettings centerSettings,
  }) async {
    final pdf = pw.Document();

    final dateFormat = DateFormat('dd-MM-yyyy');
    final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: 'Rs. ');

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // 1. Center Header
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400, width: 1),
                  borderRadius: pw.BorderRadius.circular(6),
                  color: PdfColors.grey100,
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      flex: 3,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            centerSettings.centerName.toUpperCase(),
                            style: pw.TextStyle(
                              fontSize: 16,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.black,
                            ),
                          ),
                          pw.SizedBox(height: 3),
                          pw.Text(
                            'BIS Recognized Assaying & Hallmarking Centre',
                            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey800),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text('AHC Code: ${centerSettings.ahcCode}  |  GSTIN: ${centerSettings.gstin}',
                              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800)),
                          pw.Text('${centerSettings.address}',
                              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                          pw.Text('Phone: ${centerSettings.phone}  |  Email: ${centerSettings.email}',
                              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                        ],
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: pw.BoxDecoration(
                              color: PdfColors.amber800,
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Text(
                              'TAX INVOICE',
                              style: pw.TextStyle(
                                fontSize: 13,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.white,
                              ),
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text('(Original for Recipient)',
                              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
                          pw.SizedBox(height: 6),
                          pw.Text('Invoice No: ${invoice.invoiceNumber}',
                              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                          pw.Text('Date: ${dateFormat.format(invoice.invoiceDate)}',
                              style: const pw.TextStyle(fontSize: 10)),
                          pw.Container(
                            margin: const pw.EdgeInsets.only(top: 4),
                            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: pw.BoxDecoration(
                              color: invoice.paymentStatus.toUpperCase() == 'PAID'
                                  ? PdfColors.green100
                                  : PdfColors.red100,
                              borderRadius: pw.BorderRadius.circular(3),
                              border: pw.Border.all(
                                color: invoice.paymentStatus.toUpperCase() == 'PAID'
                                    ? PdfColors.green700
                                    : PdfColors.red700,
                                width: 0.5,
                              ),
                            ),
                            child: pw.Text(
                              'STATUS: ${invoice.paymentStatus.toUpperCase()}',
                              style: pw.TextStyle(
                                fontSize: 9,
                                fontWeight: pw.FontWeight.bold,
                                color: invoice.paymentStatus.toUpperCase() == 'PAID'
                                    ? PdfColors.green900
                                    : PdfColors.red900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 12),

              // 2. Billed To (Jeweler Details) Box
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(5),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('BILLED TO (JEWELER / PARTY):',
                              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            invoice.customerShop.isNotEmpty ? invoice.customerShop : invoice.customerName,
                            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                          ),
                          if (invoice.customerName.isNotEmpty && invoice.customerName != invoice.customerShop)
                            pw.Text('Proprietor: ${invoice.customerName}', style: const pw.TextStyle(fontSize: 9)),
                          if (invoice.customerAddress != null && invoice.customerAddress!.isNotEmpty)
                            pw.Text('Address: ${invoice.customerAddress}', style: const pw.TextStyle(fontSize: 9)),
                          if (invoice.customerPhone != null && invoice.customerPhone!.isNotEmpty)
                            pw.Text('Phone: ${invoice.customerPhone}', style: const pw.TextStyle(fontSize: 9)),
                          if (invoice.customerGstin != null && invoice.customerGstin!.isNotEmpty)
                            pw.Text('GSTIN / BIS Reg: ${invoice.customerGstin}',
                                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                        ],
                      ),
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.only(left: 16),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('Place of Supply: Intra-state (9% + 9%)',
                              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                          pw.Text('Payment Mode: ${invoice.paymentMode}',
                              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                          pw.Text('Reverse Charge: NO',
                              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 12),

              // 3. Line Items Table
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.8),
                columnWidths: {
                  0: const pw.FixedColumnWidth(28), // S.No
                  1: const pw.FixedColumnWidth(75), // Lot/Voucher No
                  2: const pw.FlexColumnWidth(3), // Description
                  3: const pw.FixedColumnWidth(45), // Metal
                  4: const pw.FixedColumnWidth(38), // Pcs
                  5: const pw.FixedColumnWidth(55), // Gross Wt (g)
                  6: const pw.FixedColumnWidth(55), // Rate (Rs)
                  7: const pw.FixedColumnWidth(65), // Total (Rs)
                },
                children: [
                  // Table Header
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      _cell('S#', isHeader: true, align: pw.TextAlign.center),
                      _cell('Voucher / Lot', isHeader: true),
                      _cell('Item Description & Job Work', isHeader: true),
                      _cell('Metal', isHeader: true, align: pw.TextAlign.center),
                      _cell('Pcs', isHeader: true, align: pw.TextAlign.center),
                      _cell('Gross Wt', isHeader: true, align: pw.TextAlign.right),
                      _cell('Rate/Pc', isHeader: true, align: pw.TextAlign.right),
                      _cell('Amount', isHeader: true, align: pw.TextAlign.right),
                    ],
                  ),
                  // Table Rows
                  ...invoice.items.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final item = entry.value;
                    return pw.TableRow(
                      children: [
                        _cell('$idx', align: pw.TextAlign.center),
                        _cell(item.lotNumber),
                        _cell(item.description),
                        _cell(item.metalType, align: pw.TextAlign.center),
                        _cell('${item.itemCount}', align: pw.TextAlign.center),
                        _cell('${item.totalWeight.toStringAsFixed(3)}g', align: pw.TextAlign.right),
                        _cell(item.ratePerPiece.toStringAsFixed(2), align: pw.TextAlign.right),
                        _cell(item.amount.toStringAsFixed(2), align: pw.TextAlign.right),
                      ],
                    );
                  }),
                ],
              ),

              pw.SizedBox(height: 8),

              // 4. Totals & Tax Calculation Breakdown
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Amount in Words & Notes
                  pw.Expanded(
                    flex: 3,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(
                          padding: const pw.EdgeInsets.all(8),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey100,
                            border: pw.Border.all(color: PdfColors.grey300),
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                'Amount in Words:',
                                style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700),
                              ),
                              pw.SizedBox(height: 2),
                              pw.Text(
                                _numberToWords(invoice.grandTotal.round()),
                                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                        if (invoice.notes != null && invoice.notes!.isNotEmpty) ...[
                          pw.SizedBox(height: 6),
                          pw.Text('Notes: ${invoice.notes}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                        ],
                        pw.SizedBox(height: 12),
                        pw.Text('Terms & Conditions:', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                        pw.Text('1. Goods received for hallmarking/tagging as per BIS guidelines.', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                        pw.Text('2. All disputes subject to local jurisdiction.', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                      ],
                    ),
                  ),

                  pw.SizedBox(width: 16),

                  // Numeric Tax Calculation Table
                  pw.Expanded(
                    flex: 2,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(8),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Column(
                        children: [
                          _calcRow('Subtotal (Taxable):', currencyFormat.format(invoice.subtotal)),
                          _calcRow('CGST @ 9%:', currencyFormat.format(invoice.cgstAmount)),
                          _calcRow('SGST @ 9%:', currencyFormat.format(invoice.sgstAmount)),
                          if (invoice.roundOff != 0)
                            _calcRow('Round Off:', currencyFormat.format(invoice.roundOff)),
                          pw.Divider(color: PdfColors.grey400, height: 8),
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('Grand Total:', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                              pw.Text(
                                currencyFormat.format(invoice.grandTotal),
                                style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.amber900),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              pw.Spacer(),

              // 5. Signatures and Footer
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Customer Signature', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                      pw.SizedBox(height: 24),
                      pw.Container(width: 140, height: 0.8, color: PdfColors.grey400),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('For ${centerSettings.centerName}',
                          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 28),
                      pw.Container(width: 150, height: 0.8, color: PdfColors.grey400),
                      pw.SizedBox(height: 2),
                      pw.Text('Authorized Signatory', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 12),
              pw.Divider(color: PdfColors.grey300),
              pw.Center(
                child: pw.Text(
                  'This is a Computer Generated Invoice. Generated via HUID & Tunch Print Pro (iSecure Systems)',
                  style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600),
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _cell(
    String text, {
    bool isHeader = false,
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: isHeader ? 8.5 : 8,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: isHeader ? PdfColors.black : PdfColors.grey900,
        ),
      ),
    );
  }

  static pw.Widget _calcRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
          pw.Text(value, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
  }

  /// Converts positive integer amount to Indian English Words (Rupees)
  static String _numberToWords(int number) {
    if (number == 0) return 'Rupees Zero Only';

    final units = [
      '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine',
      'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen',
      'Seventeen', 'Eighteen', 'Nineteen'
    ];

    final tens = [
      '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety'
    ];

    String convertLessThanThousand(int n) {
      if (n == 0) return '';
      if (n < 20) return '${units[n]} ';
      if (n < 100) return '${tens[n ~/ 10]} ${units[n % 10]} '.trim() + ' ';
      return '${units[n ~/ 100]} Hundred ${convertLessThanThousand(n % 100)}'.trim() + ' ';
    }

    String result = '';
    int crore = number ~/ 10000000;
    int remCrore = number % 10000000;
    int lakh = remCrore ~/ 100000;
    int remLakh = remCrore % 100000;
    int thousand = remLakh ~/ 1000;
    int remThousand = remLakh % 1000;

    if (crore > 0) result += '${convertLessThanThousand(crore)}Crore ';
    if (lakh > 0) result += '${convertLessThanThousand(lakh)}Lakh ';
    if (thousand > 0) result += '${convertLessThanThousand(thousand)}Thousand ';
    if (remThousand > 0) result += convertLessThanThousand(remThousand);

    return 'Rupees ${result.trim()} Only';
  }
}
