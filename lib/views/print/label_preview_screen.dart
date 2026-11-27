import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import '../../core/theme/app_theme.dart';
import '../../models/lot_model.dart';
import '../../models/lot_item_model.dart';
import '../../core/printer/tspl_generator.dart';
import '../../core/printer/label_pdf_generator.dart';
import '../../core/printer/windows_raw_spooler.dart';
import '../../core/printer/label_format.dart';
import '../../repositories/providers.dart';
import 'single_tag_widget.dart';
import '../common/branding_footer.dart';

class LabelPreviewScreen extends ConsumerStatefulWidget {
  final Lot lot;
  final List<LotItem> items;

  const LabelPreviewScreen({
    super.key,
    required this.lot,
    required this.items,
  });

  @override
  ConsumerState<LabelPreviewScreen> createState() => _LabelPreviewScreenState();
}

class _LabelPreviewScreenState extends ConsumerState<LabelPreviewScreen> {
  final _printerNameController = TextEditingController(text: 'TSC TE244');
  late final TextEditingController _centerNameController;
  String _printMode = 'TSPL_USB'; // 'TSPL_USB' or 'STANDARD_PDF'
  JewelryLabelPreset _selectedPreset = JewelryLabelPreset.standard50x12;
  LabelCodeType _codeType = LabelCodeType.barcode;
  bool _isPrinting = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(userSettingsProvider).valueOrNull;
    final centerName = settings?.centerName ?? 'Shree Ram HUID Center';
    _centerNameController = TextEditingController(text: centerName);

    if (settings != null) {
      _selectedPreset = JewelryLabelPreset.fromDimensions(settings.labelWidthMm, settings.labelHeightMm);
      _codeType = LabelCodeType.fromString(settings.defaultCodeType);
      if (settings.defaultPrinterName.isNotEmpty) {
        _printerNameController.text = settings.defaultPrinterName;
      }
    }

    if (!Platform.isWindows) {
      _printMode = 'STANDARD_PDF';
    }
  }

  @override
  void dispose() {
    _printerNameController.dispose();
    _centerNameController.dispose();
    super.dispose();
  }

  Future<void> _handlePrint() async {
    setState(() => _isPrinting = true);

    try {
      final centerName = _centerNameController.text.trim();
      if (_printMode == 'TSPL_USB' && Platform.isWindows) {
        // Direct TSPL Raw Command via Win32 Spooler
        final tsplData = TsplGenerator.generateBatchTags(
          widget.items,
          centerName: centerName,
          codeType: _codeType,
          widthMm: _selectedPreset.widthMm,
          heightMm: _selectedPreset.heightMm,
          gapMm: _selectedPreset.gapMm,
        );
        final success = WindowsRawSpooler.printRawData(
          printerName: _printerNameController.text.trim(),
          rawCommandData: tsplData,
          documentName: 'HUID_${widget.lot.lotNumber}',
        );

        if (!success) {
          throw Exception(
            'Could not communicate with printer "${_printerNameController.text}". '
            'Please verify printer is USB connected & turned on, or switch to "Standard System Print (PDF)".',
          );
        }
      } else {
        // Standard PDF Print (Cross-Platform Windows, Android, Mac)
        final pdfBytes = await LabelPdfGenerator.generateBatchPdf(
          widget.items,
          centerName: centerName,
          codeType: _codeType,
          widthMm: _selectedPreset.widthMm,
          heightMm: _selectedPreset.heightMm,
        );
        await Printing.layoutPdf(
          onLayout: (_) => pdfBytes,
          name: 'HUID_Labels_${widget.lot.lotNumber}',
        );
      }

      // Mark all printed items in local/remote database
      final itemRepo = ref.read(lotItemRepoProvider);
      final itemIds = widget.items.map((e) => e.id).toList();
      await itemRepo.markItemsPrinted(itemIds);

      // Update Lot status to LABEL_PRINTED
      final lotRepo = ref.read(lotRepoProvider);
      await lotRepo.updateLotStatus(widget.lot.id, 'LABEL_PRINTED');

      ref.invalidate(lotItemsFamilyProvider(widget.lot.id));
      ref.invalidate(lotsListProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Labels printed and recorded in database successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Print Error: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPrinting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.print, color: AppColors.primaryGold, size: 22),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Thermal Jewelry Tag Print Station',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                Text(
                  'Lot: ${widget.lot.lotNumber} • ${widget.items.length} Ornaments • ${_selectedPreset.shortLabel}',
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                // Left Configuration Sidebar
                Container(
                  width: 375,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(right: BorderSide(color: Colors.grey.shade200)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 6,
                        offset: const Offset(2, 0),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Thermal Printer Settings',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.bgDark),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Supports TSC TE244, Zebra, Citizen & thermal roll printers',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 16),

                        // 1. Label Size Format Preset Selector
                        const Text(
                          'LABEL SIZE FORMAT (4 RETAIL PRESETS)',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blueGrey, letterSpacing: 0.5),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<JewelryLabelPreset>(
                          value: _selectedPreset,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            prefixIcon: Icon(Icons.aspect_ratio, size: 20),
                          ),
                          items: JewelryLabelPreset.presets.map((preset) => DropdownMenuItem(
                            value: preset,
                            child: Text(
                              preset.name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          )).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedPreset = val);
                          },
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _selectedPreset.description,
                          style: const TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
                        ),
                        const SizedBox(height: 14),

                        // 2. Code Type Selector: 1D Barcode vs 2D QR Code
                        const Text(
                          'CODE ENCODING FORMAT',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blueGrey, letterSpacing: 0.5),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: ChoiceChip(
                                avatar: Icon(
                                  Icons.barcode_reader,
                                  size: 18,
                                  color: _codeType == LabelCodeType.barcode ? Colors.white : Colors.black87,
                                ),
                                label: const Text('1D Barcode'),
                                selected: _codeType == LabelCodeType.barcode,
                                selectedColor: AppColors.darkGold,
                                labelStyle: TextStyle(
                                  color: _codeType == LabelCodeType.barcode ? Colors.white : Colors.black87,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                                onSelected: (selected) {
                                  if (selected) setState(() => _codeType = LabelCodeType.barcode);
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ChoiceChip(
                                avatar: Icon(
                                  Icons.qr_code_2,
                                  size: 18,
                                  color: _codeType == LabelCodeType.qrCode ? Colors.white : Colors.black87,
                                ),
                                label: const Text('2D QR Code'),
                                selected: _codeType == LabelCodeType.qrCode,
                                selectedColor: Colors.blue.shade700,
                                labelStyle: TextStyle(
                                  color: _codeType == LabelCodeType.qrCode ? Colors.white : Colors.black87,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                                onSelected: (selected) {
                                  if (selected) setState(() => _codeType = LabelCodeType.qrCode);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // 3. Print Mode Selection
                        DropdownButtonFormField<String>(
                          initialValue: _printMode,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Print Engine',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          items: [
                            if (Platform.isWindows)
                              const DropdownMenuItem(
                                value: 'TSPL_USB',
                                child: Text('Direct TSPL (TSC / Zebra USB)'),
                              ),
                            const DropdownMenuItem(
                              value: 'STANDARD_PDF',
                              child: Text('Standard System Print (PDF)'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _printMode = val);
                          },
                        ),
                        const SizedBox(height: 14),

                        // 4. HUID Center Name on Label
                        TextField(
                          controller: _centerNameController,
                          decoration: const InputDecoration(
                            labelText: 'HUID Center Name (On Label)',
                            hintText: 'e.g. Shree Ram HUID Center',
                            prefixIcon: Icon(Icons.verified, color: AppColors.primaryGold, size: 18),
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 14),

                        if (_printMode == 'TSPL_USB') ...[
                          TextField(
                            controller: _printerNameController,
                            decoration: const InputDecoration(
                              labelText: 'Printer Name (Windows Spooler)',
                              hintText: 'e.g. TSC TE244, Zebra ZD220',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '* TSPL command sends micro-second vector commands for razor-sharp barcodes & QR codes.',
                            style: TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],

                        const SizedBox(height: 14),
                        const Divider(),
                        const SizedBox(height: 10),

                        // Scanning Guarantee Card
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.blue.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    _codeType == LabelCodeType.qrCode ? Icons.qr_code_2 : Icons.qr_code_scanner,
                                    size: 18,
                                    color: Colors.blue.shade800,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _codeType == LabelCodeType.qrCode
                                        ? '2D QR Code Scan Guarantee'
                                        : 'Barcode Scan Payload Guarantee',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blue.shade900),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _codeType == LabelCodeType.qrCode
                                    ? 'QR code strictly encodes the 6-character HUID. Any 2D barcode gun or smartphone camera will instantly read strictly the HUID number.'
                                    : 'Code 128 barcode strictly encodes the 6-character HUID. Any retail scanner gun will output ONLY the HUID number on scan.',
                                style: const TextStyle(fontSize: 11, height: 1.35),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Print Summary Card
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.lightGold,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.5)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Labels to Print:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                  Text(_codeType.displayName, style: const TextStyle(fontSize: 11, color: Colors.black87)),
                                ],
                              ),
                              Text(
                                '${widget.items.length} Tags',
                                style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.darkGold, fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Big Action Button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            icon: _isPrinting
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.print, size: 22),
                            label: Text(
                              _isPrinting ? 'Printing...' : 'PRINT ALL ${widget.items.length} LABELS',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade700,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: _isPrinting ? null : _handlePrint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Right Label Previews Canvas
                Expanded(
                  child: Container(
                    color: const Color(0xFFF1F5F9),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Dumbbell Jewelry Tag Layout Previews',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.bgDark),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _codeType == LabelCodeType.qrCode ? Icons.qr_code_2 : Icons.barcode_reader,
                                    size: 15,
                                    color: AppColors.darkGold,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${_selectedPreset.name} • ${_codeType.displayName}',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        Expanded(
                          child: GridView.builder(
                            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: _selectedPreset.widthMm >= 70 ? 460 : 410,
                              mainAxisExtent: _selectedPreset.heightMm >= 13.5 ? 155 : 145,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                            ),
                            itemCount: widget.items.length,
                            itemBuilder: (context, index) {
                              final item = widget.items[index];
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'Item #${item.serialNo}: ${JewelryLabelPreset.cleanOrnamentName(item.productName).toUpperCase()}',
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blueGrey),
                                      ),
                                      const Spacer(),
                                      Text(
                                        '${item.grossWeight.toStringAsFixed(3)} g',
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.darkGold),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  SingleTagWidget(
                                    item: item,
                                    centerName: _centerNameController.text.trim(),
                                    codeType: _codeType,
                                    widthMm: _selectedPreset.widthMm,
                                    heightMm: _selectedPreset.heightMm,
                                    scale: 0.98,
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Persistent Footer
          const BrandingFooter(),
        ],
      ),
    );
  }
}
