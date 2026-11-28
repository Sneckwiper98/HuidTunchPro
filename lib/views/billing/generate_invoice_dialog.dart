import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import '../../core/theme/app_theme.dart';
import '../../models/customer_model.dart';
import '../../models/lot_model.dart';
import '../../models/invoice_model.dart';
import '../../models/app_settings_model.dart';
import '../../repositories/providers.dart';
import '../../core/printer/invoice_pdf_generator.dart';

class GenerateInvoiceDialog extends ConsumerStatefulWidget {
  final Customer customer;
  final List<Lot> selectedLots;

  const GenerateInvoiceDialog({
    super.key,
    required this.customer,
    required this.selectedLots,
  });

  @override
  ConsumerState<GenerateInvoiceDialog> createState() => _GenerateInvoiceDialogState();
}

class _GenerateInvoiceDialogState extends ConsumerState<GenerateInvoiceDialog> {
  final _rateController = TextEditingController();
  final _notesController = TextEditingController();
  String _paymentMode = 'CASH';
  String _paymentStatus = 'PAID';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final defaultRate = ref.read(userSettingsProvider).valueOrNull?.hallmarkRatePerPc ?? 45.0;
    _rateController.text = defaultRate.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _rateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(userSettingsProvider).valueOrNull;
    final ratePerPc = double.tryParse(_rateController.text.trim()) ?? 45.0;

    final totalPieces = widget.selectedLots.fold<int>(0, (sum, l) => sum + l.totalPieces);
    final totalWeight = widget.selectedLots.fold<double>(0.0, (sum, l) => sum + l.totalGrossWeight);

    final subtotal = totalPieces * ratePerPc;
    final gstRate = (settings?.gstPercentage ?? 18.0) / 100.0;
    final halfGst = gstRate / 2.0;
    final cgst = subtotal * halfGst;
    final sgst = subtotal * halfGst;
    final rawTotal = subtotal + cgst + sgst;
    final grandTotal = rawTotal.roundToDouble();
    final roundOff = grandTotal - rawTotal;

    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isMobile = screenWidth < 750;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 10 : 40,
        vertical: isMobile ? 12 : 24,
      ),
      child: Container(
        width: isMobile ? screenWidth * 0.96 : 780,
        height: isMobile ? screenHeight * 0.94 : 640,
        padding: EdgeInsets.all(isMobile ? 14 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.receipt_long, color: AppColors.darkGold, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Generate GST Tax Invoice',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.bgDark),
                      ),
                      Text(
                        'Party: ${widget.customer.shopName}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Content Body
            Expanded(
              child: isMobile
                  ? SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${widget.selectedLots.length} Lots Selected',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.bgDark),
                                ),
                                Text(
                                  '$totalPieces Pcs • ${totalWeight.toStringAsFixed(3)} g',
                                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.darkGold, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          _buildBillingForm(
                            subtotal: subtotal,
                            cgst: cgst,
                            sgst: sgst,
                            roundOff: roundOff,
                            grandTotal: grandTotal,
                          ),
                        ],
                      ),
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Column: Selected Lots List
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Selected Lots for Billing (${widget.selectedLots.length})',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              const SizedBox(height: 8),
                              Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.grey.shade300),
                                  ),
                                  child: ListView.separated(
                                    padding: const EdgeInsets.all(8),
                                    itemCount: widget.selectedLots.length,
                                    separatorBuilder: (context, _) => const Divider(height: 1),
                                    itemBuilder: (context, index) {
                                      final lot = widget.selectedLots[index];
                                      return ListTile(
                                        dense: true,
                                        leading: CircleAvatar(
                                          radius: 12,
                                          backgroundColor: lot.metalType == 'SILVER'
                                              ? Colors.blueGrey.shade100
                                              : AppColors.lightGold,
                                          child: Text(
                                            '${index + 1}',
                                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        title: Text(
                                          lot.lotNumber,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                        subtitle: Text(
                                          '${lot.metalType} (${lot.declaredPurity}) • ${lot.totalPieces} Pcs',
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                        trailing: Text(
                                          '${lot.totalGrossWeight.toStringAsFixed(3)} g',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.darkGold),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Total Articles & Wt:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                                    Text(
                                      '$totalPieces Pcs | ${totalWeight.toStringAsFixed(3)} g',
                                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: AppColors.darkGold),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),

                        // Right Column: Form
                        Expanded(
                          flex: 4,
                          child: SingleChildScrollView(
                            child: _buildBillingForm(
                              subtotal: subtotal,
                              cgst: cgst,
                              sgst: sgst,
                              roundOff: roundOff,
                              grandTotal: grandTotal,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),

            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Actions
            isMobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton.icon(
                        icon: _isSaving
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.print, size: 18),
                        label: const Text('Save & Print Tax Invoice', style: TextStyle(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: _isSaving ? null : () => _saveAndOptionallyPrint(printDirect: true),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Cancel'),
                          ),
                          const Spacer(),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.save, size: 16),
                            label: const Text('Save Only', style: TextStyle(fontSize: 12)),
                            onPressed: _isSaving ? null : () => _saveAndOptionallyPrint(printDirect: false),
                          ),
                        ],
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        icon: _isSaving
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.save),
                        label: const Text('Save Invoice Only'),
                        onPressed: _isSaving ? null : () => _saveAndOptionallyPrint(printDirect: false),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        icon: _isSaving
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.print),
                        label: const Text('Save & Print Tax Invoice', style: TextStyle(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                        onPressed: _isSaving ? null : () => _saveAndOptionallyPrint(printDirect: true),
                      ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildBillingForm({
    required double subtotal,
    required double cgst,
    required double sgst,
    required double roundOff,
    required double grandTotal,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Rate input
        TextFormField(
          controller: _rateController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Hallmark / Label Rate per Pc (₹)',
            prefixIcon: Icon(Icons.currency_rupee, size: 16),
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onChanged: (val) => setState(() {}),
        ),
        const SizedBox(height: 12),

        // Payment Mode
        DropdownButtonFormField<String>(
          value: _paymentMode,
          decoration: const InputDecoration(
            labelText: 'Payment Mode',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: 'CASH', child: Text('Cash')),
            DropdownMenuItem(value: 'UPI', child: Text('UPI / QR')),
            DropdownMenuItem(value: 'BANK_TRANSFER', child: Text('Bank Transfer (NEFT/RTGS)')),
          ],
          onChanged: (val) => setState(() => _paymentMode = val ?? 'CASH'),
        ),
        const SizedBox(height: 12),

        // Payment Status
        DropdownButtonFormField<String>(
          value: _paymentStatus,
          decoration: const InputDecoration(
            labelText: 'Payment Status',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: 'PAID', child: Text('PAID (Received)')),
            DropdownMenuItem(value: 'PENDING', child: Text('PENDING (Outstanding)')),
          ],
          onChanged: (val) => setState(() => _paymentStatus = val ?? 'PAID'),
        ),
        const SizedBox(height: 12),

        // Remarks/Notes
        TextFormField(
          controller: _notesController,
          decoration: const InputDecoration(
            labelText: 'Notes (Optional)',
            hintText: 'e.g. Paid via GooglePay',
            isDense: true,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),

        // Calculation Summary Card
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.lightGold,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.5)),
          ),
          child: Column(
            children: [
              _summaryRow('Subtotal (Taxable):', '₹${subtotal.toStringAsFixed(2)}'),
              const SizedBox(height: 4),
              _summaryRow('CGST @ 9%:', '₹${cgst.toStringAsFixed(2)}'),
              const SizedBox(height: 4),
              _summaryRow('SGST @ 9%:', '₹${sgst.toStringAsFixed(2)}'),
              if (roundOff != 0) ...[
                const SizedBox(height: 4),
                _summaryRow('Round Off:', '₹${roundOff.toStringAsFixed(2)}'),
              ],
              const Divider(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Grand Total:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  Text(
                    '₹${grandTotal.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.darkGold),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        Text(value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Future<void> _saveAndOptionallyPrint({required bool printDirect}) async {
    final ratePerPc = double.tryParse(_rateController.text.trim()) ?? 45.0;
    if (ratePerPc <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid rate per piece.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final invoiceRepo = ref.read(invoiceRepoProvider);
      final centerSettings = ref.read(userSettingsProvider).valueOrNull ?? UserCenterSettings();

      final totalPieces = widget.selectedLots.fold<int>(0, (sum, l) => sum + l.totalPieces);
      final subtotal = totalPieces * ratePerPc;
      final gstRate = (centerSettings.gstPercentage) / 100.0;
      final halfGst = gstRate / 2.0;
      final cgst = subtotal * halfGst;
      final sgst = subtotal * halfGst;
      final rawTotal = subtotal + cgst + sgst;
      final grandTotal = rawTotal.roundToDouble();
      final roundOff = grandTotal - rawTotal;

      final invoiceNumber = await invoiceRepo.getNextInvoiceNumber();

      // Build Invoice items from selected lots
      final items = <InvoiceItem>[];
      for (final lot in widget.selectedLots) {
        items.add(InvoiceItem(
          id: '',
          invoiceId: '',
          lotId: lot.id,
          lotNumber: lot.lotNumber,
          description: 'HUID Label Print & Hallmarking (${lot.declaredPurity})',
          metalType: lot.metalType,
          itemCount: lot.totalPieces,
          totalWeight: lot.totalGrossWeight,
          ratePerPiece: ratePerPc,
          amount: lot.totalPieces * ratePerPc,
        ));
      }

      final newInvoice = Invoice(
        id: '',
        invoiceNumber: invoiceNumber,
        customerId: widget.customer.id,
        customerName: widget.customer.name,
        customerShop: widget.customer.shopName,
        customerGstin: widget.customer.gstNo ?? widget.customer.bisRegNo,
        customerPhone: widget.customer.phone,
        customerAddress: widget.customer.address,
        invoiceDate: DateTime.now(),
        paymentStatus: _paymentStatus,
        paymentMode: _paymentMode,
        subtotal: subtotal,
        cgstAmount: cgst,
        sgstAmount: sgst,
        roundOff: roundOff,
        grandTotal: grandTotal,
        notes: _notesController.text.trim(),
        items: items,
        createdAt: DateTime.now(),
      );

      final createdInvoice = await invoiceRepo.createInvoice(
        invoice: newInvoice,
        items: items,
      );

      // Invalidate providers
      ref.invalidate(invoicesListProvider);
      ref.invalidate(unbilledLotsProvider);
      ref.invalidate(lotsListProvider);

      if (mounted) {
        Navigator.of(context).pop(createdInvoice);

        if (printDirect) {
          final pdfBytes = await InvoicePdfGenerator.generateInvoicePdf(
            invoice: createdInvoice,
            centerSettings: centerSettings,
          );

          await Printing.layoutPdf(
            onLayout: (format) async => pdfBytes,
            name: 'Tax_Invoice_${createdInvoice.invoiceNumber}',
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Tax Invoice ${createdInvoice.invoiceNumber} created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating invoice: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}
