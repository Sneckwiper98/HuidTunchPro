import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/parsers/delivery_voucher_parser.dart';
import '../../models/lot_model.dart';
import '../../models/lot_item_model.dart';
import '../../repositories/providers.dart';
import '../print/label_preview_screen.dart';

class UploadVoucherPdfDialog extends ConsumerStatefulWidget {
  const UploadVoucherPdfDialog({super.key});

  @override
  ConsumerState<UploadVoucherPdfDialog> createState() => _UploadVoucherPdfDialogState();
}

class _UploadVoucherPdfDialogState extends ConsumerState<UploadVoucherPdfDialog> {
  bool _isParsing = false;
  bool _isImporting = false;
  bool _showManualInput = false;
  String? _errorMessage;
  DeliveryVoucherParsedData? _parsedData;
  Lot? _existingLot;
  final TextEditingController _manualTextController = TextEditingController();

  @override
  void dispose() {
    _manualTextController.dispose();
    super.dispose();
  }

  Future<void> _parseManualText() async {
    final text = _manualTextController.text.trim();
    if (text.isEmpty) {
      setState(() => _errorMessage = 'Please enter or paste voucher text to parse.');
      return;
    }

    setState(() {
      _isParsing = true;
      _errorMessage = null;
    });

    try {
      final data = DeliveryVoucherParser.parsePlainText(text);
      if (data.items.isEmpty) {
        throw Exception('Could not find accepted items in the pasted text.');
      }
      final existingLot = await ref.read(lotRepoProvider).getLotByNumber(data.deliveryVoucherNo);
      setState(() {
        _parsedData = data;
        _existingLot = existingLot;
        _isParsing = false;
        _showManualInput = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to parse text: ${e.toString()}';
        _isParsing = false;
      });
    }
  }

  Future<void> _pickAndParsePdf() async {
    setState(() {
      _isParsing = true;
      _errorMessage = null;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        setState(() => _isParsing = false);
        return;
      }

      final filePlatform = result.files.first;

      DeliveryVoucherParsedData data;
      if (filePlatform.path != null) {
        data = await DeliveryVoucherParser.parsePdfFile(File(filePlatform.path!));
      } else if (filePlatform.bytes != null) {
        data = await DeliveryVoucherParser.parsePdfBytes(filePlatform.bytes!);
      } else {
        throw Exception('Unable to read selected PDF file.');
      }

      if (data.items.isEmpty) {
        throw Exception(
          'Could not find "ACCEPTED ITEMS DETAILS" in this PDF. Please verify it is an official BIS Hallmarking Delivery Voucher.',
        );
      }

      final existingLot = await ref.read(lotRepoProvider).getLotByNumber(data.deliveryVoucherNo);
      setState(() {
        _parsedData = data;
        _existingLot = existingLot;
        _isParsing = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to parse PDF: ${e.toString()}';
        _isParsing = false;
      });
    }
  }

  Future<void> _executeImport({required bool directPrint}) async {
    if (_parsedData == null || _parsedData!.items.isEmpty) return;

    setState(() => _isImporting = true);

    try {
      final data = _parsedData!;
      final custRepo = ref.read(customerRepoProvider);
      final lotRepo = ref.read(lotRepoProvider);
      final itemRepo = ref.read(lotItemRepoProvider);

      // 1. Find or create Customer for this Jeweler
      final existingCusts = await custRepo.getCustomers();
      String customerId;
      final match = existingCusts.where((c) {
        return c.shopName.toLowerCase() == data.jewelerName.toLowerCase() ||
            c.name.toLowerCase() == data.jewelerName.toLowerCase();
      }).toList();

      if (match.isNotEmpty) {
        customerId = match.first.id;
      } else {
        final newCust = await custRepo.createCustomer(
          name: data.jewelerName,
          shopName: data.jewelerName,
          phone: '',
          address: 'Imported from BIS Voucher ${data.deliveryVoucherNo}',
        );
        customerId = newCust.id;
        ref.invalidate(customersListProvider);
      }

      // 2. Create or Update Lot Voucher (Gracefully handles existing voucher without crashing)
      final existingLot = await lotRepo.getLotByNumber(data.deliveryVoucherNo);
      final bool wasExisting = existingLot != null;
      final Lot lot;

      if (wasExisting) {
        lot = await lotRepo.updateLotDetails(
          id: existingLot.id,
          customerId: customerId,
          metalType: data.materialCategory,
          declaredPurity: data.materialCategory == 'GOLD' ? '22K (916)' : 'Silver 925',
          remarks: 'Auto-imported from BIS Delivery Voucher (${data.dateTimeVoucher})',
        );
        // Clear previous items so fresh items with pure Item names are saved
        await itemRepo.deleteItemsByLotId(lot.id);
      } else {
        lot = await lotRepo.createLot(
          lotNumber: data.deliveryVoucherNo,
          customerId: customerId,
          metalType: data.materialCategory,
          declaredPurity: data.materialCategory == 'GOLD' ? '22K (916)' : 'Silver 925',
          remarks: 'Auto-imported from BIS Delivery Voucher (${data.dateTimeVoucher})',
        );
      }

      // 3. Insert All Accepted Items (Item name saved cleanly without Tag ID)
      final createdItems = <LotItem>[];
      for (final item in data.items) {
        final ornamentName = item.itemName.trim().isNotEmpty ? item.itemName.trim() : 'Gold Ornaments';

        final created = await itemRepo.addItem(
          lotId: lot.id,
          serialNo: item.sNo,
          productName: ornamentName,
          grossWeight: item.weight,
          huidNumber: item.huid,
        );
        createdItems.add(created);
      }

      ref.invalidate(lotsListProvider);
      ref.invalidate(lotItemsFamilyProvider(lot.id));

      if (mounted) {
        Navigator.of(context).pop();

        if (directPrint) {
          // Open Label Preview & Print Screen directly
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => LabelPreviewScreen(
                lot: lot,
                items: createdItems,
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                wasExisting
                    ? 'Voucher ${data.deliveryVoucherNo} updated with ${data.items.length} items!'
                    : 'Voucher ${data.deliveryVoucherNo} imported with ${data.items.length} items!',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
        width: isMobile ? screenWidth * 0.96 : 820,
        height: isMobile ? screenHeight * 0.94 : 680,
        padding: EdgeInsets.all(isMobile ? 14 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: const Icon(Icons.picture_as_pdf, color: Colors.red, size: 24),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Import BIS Hallmarking Delivery Voucher PDF',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.bgDark),
                    ),
                    Text(
                      'Upload delivery voucher PDF to automatically capture Jeweller, Voucher No, HUIDs, and Weights',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),

            // Upload Box or Parsed Summary
            if (_parsedData == null) ...[
              // Toggle between PDF Upload and Paste Text
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('📄 Upload PDF Voucher'),
                    selected: !_showManualInput,
                    onSelected: (val) {
                      if (val) setState(() => _showManualInput = false);
                    },
                  ),
                  const SizedBox(width: 12),
                  ChoiceChip(
                    label: const Text('📋 Paste Voucher Text'),
                    selected: _showManualInput,
                    onSelected: (val) {
                      if (val) setState(() => _showManualInput = true);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Expanded(
                child: Center(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.blue.shade200, width: 1.5),
                    ),
                    child: _showManualInput
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Paste Delivery Voucher Raw / OCR Text',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.bgDark),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Paste text copied from BIS portal invoice or scanned text to extract details automatically:',
                                style: TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: TextField(
                                  controller: _manualTextController,
                                  maxLines: null,
                                  expands: true,
                                  decoration: InputDecoration(
                                    hintText: 'Paste BIS voucher text here...\n(Contains Jeweler Name, Delivery Voucher, Accepted Items Details table)',
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    filled: true,
                                    fillColor: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton(
                                    onPressed: () => _manualTextController.clear(),
                                    child: const Text('Clear'),
                                  ),
                                  const SizedBox(width: 12),
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.bolt),
                                    label: const Text('Parse Pasted Text', style: TextStyle(fontWeight: FontWeight.bold)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primaryGold,
                                      foregroundColor: AppColors.bgDark,
                                    ),
                                    onPressed: _parseManualText,
                                  ),
                                ],
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.upload_file, size: 40, color: Colors.blueAccent),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Select BIS Delivery Voucher PDF',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.bgDark),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Supports official BIS e-governance vouchers (standard text & scanned/vector PDFs via built-in Windows OCR)',
                                style: TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                              const SizedBox(height: 24),
                              SizedBox(
                                height: 48,
                                child: ElevatedButton.icon(
                                  icon: _isParsing
                                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                      : const Icon(Icons.folder_open),
                                  label: Text(_isParsing ? 'Processing & OCR Reading PDF...' : 'Choose PDF File'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue.shade700,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 24),
                                  ),
                                  onPressed: _isParsing ? null : _pickAndParsePdf,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red, fontSize: 13, fontWeight: FontWeight.w500),
                          softWrap: true,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 16, color: Colors.red),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => setState(() => _errorMessage = null),
                      ),
                    ],
                  ),
                ),
              ],
            ] else ...[
              // Extracted Headers Card
              Container(
                padding: EdgeInsets.all(isMobile ? 10 : 16),
                decoration: BoxDecoration(
                  color: AppColors.lightGold,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.5)),
                ),
                child: isMobile
                    ? Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Jeweler Name:', style: TextStyle(fontSize: 10, color: Colors.grey)),
                                    Text(
                                      _parsedData!.jewelerName,
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.bgDark),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Voucher No:', style: TextStyle(fontSize: 10, color: Colors.grey)),
                                    Text(
                                      _parsedData!.deliveryVoucherNo,
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkGold),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(
                                'Category: ${_parsedData!.materialCategory}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                              const Spacer(),
                              Text(
                                'Date: ${_parsedData!.dateTimeVoucher}',
                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Jeweler Name:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                Text(
                                  _parsedData!.jewelerName,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.bgDark),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Delivery Voucher No:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                Text(
                                  _parsedData!.deliveryVoucherNo,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.darkGold),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            flex: 1,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Category:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                Text(
                                  _parsedData!.materialCategory,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Voucher Date:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                Text(
                                  _parsedData!.dateTimeVoucher,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),

              // Summary Stats
              Row(
                children: [
                  Text(
                    'Accepted Items Details (${_parsedData!.items.length} Articles)',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const Spacer(),
                  Text(
                    'Total Gross Wt: ${_parsedData!.totalCalculatedWeight.toStringAsFixed(3)} g',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: AppColors.darkGold),
                  ),
                  const SizedBox(width: 12),
                  TextButton.icon(
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Change PDF'),
                    onPressed: _pickAndParsePdf,
                  ),
                ],
              ),
              const SizedBox(height: 8),

              if (_existingLot != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 18, color: Colors.amber.shade900),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Note: Voucher #${_parsedData!.deliveryVoucherNo} is already registered. Saving will update the lot and refresh its ${_parsedData!.items.length} items with clean Item names.',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.amber.shade900),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],

              // Parsed Table View
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: _parsedData!.items.length,
                    separatorBuilder: (context, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = _parsedData!.items[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: Colors.grey.shade200,
                              child: Text('${item.sNo}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    item.itemName.trim().isNotEmpty ? item.itemName.trim() : 'Gold Ornaments',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  if (item.tagId.isNotEmpty)
                                    Text(
                                      'Tag ID: ${item.tagId}',
                                      style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                                    ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Row(
                                children: [
                                  const Text('HUID: ', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                  Text(
                                    item.huid,
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                      color: AppColors.darkGold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Weight: ${item.weight.toStringAsFixed(3)} g',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                            ),
                            const Icon(Icons.check_circle, size: 16, color: Colors.green),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Bottom Actions
              isMobile
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ElevatedButton.icon(
                          icon: _isImporting
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.print, size: 18),
                          label: Text(
                            _existingLot != null ? 'Update & Print Labels' : 'Create & Print Labels',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          onPressed: _isImporting ? null : () => _executeImport(directPrint: true),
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
                              icon: const Icon(Icons.save_alt, size: 16),
                              label: Text(_existingLot != null ? 'Update Only' : 'Save Only', style: const TextStyle(fontSize: 12)),
                              onPressed: _isImporting ? null : () => _executeImport(directPrint: false),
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
                          icon: const Icon(Icons.save_alt),
                          label: Text(_existingLot != null ? 'Update Inward Lot' : 'Save Inward Lot Only'),
                          onPressed: _isImporting ? null : () => _executeImport(directPrint: false),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          icon: _isImporting
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.print),
                          label: Text(
                            _existingLot != null ? 'Update Lot & Print Labels Directly' : 'Create Lot & Print Labels Directly',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          ),
                          onPressed: _isImporting ? null : () => _executeImport(directPrint: true),
                        ),
                      ],
                    ),
            ],
          ],
        ),
      ),
    );
  }
}
