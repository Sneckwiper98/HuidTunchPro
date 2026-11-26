import 'package:flutter_test/flutter_test.dart';
import 'package:huid_print/models/invoice_model.dart';
import 'package:huid_print/models/app_settings_model.dart';
import 'package:huid_print/core/printer/invoice_pdf_generator.dart';

void main() {
  group('Invoice Model & Tax Calculations', () {
    test('InvoiceItem serializes and deserializes accurately', () {
      final item = InvoiceItem(
        id: 'item_001',
        invoiceId: 'inv_001',
        lotId: 'lot_001',
        lotNumber: 'LOT-2026-99',
        description: 'HUID Hallmarking Charges 22K',
        metalType: 'GOLD',
        itemCount: 10,
        totalWeight: 45.500,
        ratePerPiece: 45.0,
        amount: 450.0,
      );

      final json = item.toJson();
      final restored = InvoiceItem.fromJson(json);

      expect(restored.id, 'item_001');
      expect(restored.lotNumber, 'LOT-2026-99');
      expect(restored.itemCount, 10);
      expect(restored.totalWeight, 45.500);
      expect(restored.ratePerPiece, 45.0);
      expect(restored.amount, 450.0);
    });

    test('Invoice model with GST tax breakdown calculations', () {
      const totalPieces = 20;
      const rate = 45.0;
      final subtotal = totalPieces * rate; // 900.0
      final cgst = subtotal * 0.09; // 81.0
      final sgst = subtotal * 0.09; // 81.0
      final grandTotal = subtotal + cgst + sgst; // 1062.0

      final invoice = Invoice(
        id: 'inv_100',
        invoiceNumber: 'INV-2026-0001',
        customerId: 'cust_001',
        customerName: 'Ramesh Verma',
        customerShop: 'Verma Jewellers',
        customerGstin: '27AABCU9603R1ZM',
        customerPhone: '9876543210',
        customerAddress: 'Zaveri Bazaar, Mumbai',
        invoiceDate: DateTime(2026, 11, 26),
        paymentStatus: 'PAID',
        paymentMode: 'UPI',
        subtotal: subtotal,
        cgstAmount: cgst,
        sgstAmount: sgst,
        roundOff: 0.0,
        grandTotal: grandTotal,
        items: [
          InvoiceItem(
            id: 'item_1',
            invoiceId: 'inv_100',
            lotId: 'lot_100',
            lotNumber: 'LOT-2026-001',
            description: 'HUID Tagging & Hallmarking',
            metalType: 'GOLD',
            itemCount: 20,
            totalWeight: 84.200,
            ratePerPiece: 45.0,
            amount: 900.0,
          ),
        ],
        createdAt: DateTime(2026, 11, 26),
      );

      expect(invoice.subtotal, 900.0);
      expect(invoice.cgstAmount, 81.0);
      expect(invoice.sgstAmount, 81.0);
      expect(invoice.grandTotal, 1062.0);
      expect(invoice.paymentStatus, 'PAID');
      expect(invoice.paymentMode, 'UPI');

      final json = invoice.toJson();
      final restored = Invoice.fromJson(json, items: invoice.items);

      expect(restored.invoiceNumber, 'INV-2026-0001');
      expect(restored.grandTotal, 1062.0);
      expect(restored.items.length, 1);
    });

    test('InvoicePdfGenerator creates valid GST Tax Invoice PDF', () async {
      final centerSettings = UserCenterSettings(
        centerName: 'Shree Ram Gold & Silver HUID Center',
        ahcCode: 'AHC-MH-2024-0091',
        gstin: '27AAAAA0000A1Z5',
        phone: '9876543210',
        address: 'Shop 12, Gold Souk, Zaveri Bazaar, Mumbai',
        hallmarkRatePerPc: 45.0,
        gstPercentage: 18.0,
      );

      final invoice = Invoice(
        id: 'inv_test',
        invoiceNumber: 'INV-2026-0042',
        customerId: 'cust_001',
        customerName: 'Verma Jewellers',
        customerShop: 'Verma Jewellers Pvt Ltd',
        customerGstin: '27AABCU9603R1ZM',
        customerPhone: '9876543210',
        customerAddress: 'Zaveri Bazaar, Mumbai',
        invoiceDate: DateTime(2026, 11, 26),
        paymentStatus: 'PAID',
        paymentMode: 'CASH',
        subtotal: 450.0,
        cgstAmount: 40.5,
        sgstAmount: 40.5,
        roundOff: 0.0,
        grandTotal: 531.0,
        items: [
          InvoiceItem(
            id: 'it_1',
            invoiceId: 'inv_test',
            lotId: 'lot_1',
            lotNumber: 'DEL-VOUCH-7881',
            description: 'HUID Label Print & Hallmarking (22K 916)',
            metalType: 'GOLD',
            itemCount: 10,
            totalWeight: 38.450,
            ratePerPiece: 45.0,
            amount: 450.0,
          ),
        ],
        createdAt: DateTime.now(),
      );

      final pdfBytes = await InvoicePdfGenerator.generateInvoicePdf(
        invoice: invoice,
        centerSettings: centerSettings,
      );

      expect(pdfBytes, isNotNull);
      expect(pdfBytes.length, greaterThan(1000));
    });
  });
}
