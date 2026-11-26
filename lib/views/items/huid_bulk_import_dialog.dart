import 'package:flutter/material.dart';
import '../../core/utils/uppercase_formatter.dart';
import '../../models/lot_item_model.dart';

class HuidBulkImportDialog extends StatefulWidget {
  final List<LotItem> existingItems;

  const HuidBulkImportDialog({
    super.key,
    required this.existingItems,
  });

  @override
  State<HuidBulkImportDialog> createState() => _HuidBulkImportDialogState();
}

class _HuidBulkImportDialogState extends State<HuidBulkImportDialog> {
  final _textController = TextEditingController();
  List<String> _parsedHuids = [];

  void _parseInput(String input) {
    // Splits by newline, comma, tab, or space
    final rawTokens = input
        .split(RegExp(r'[\n\r,\t\s]+'))
        .map((e) => e.trim().toUpperCase())
        .where((e) => e.isNotEmpty)
        .toList();

    setState(() {
      _parsedHuids = rawTokens;
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalItems = widget.existingItems.length;

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.content_paste_go, color: Colors.blueAccent),
          SizedBox(width: 8),
          Text('Bulk Import HUIDs (BIS / Excel)'),
        ],
      ),
      content: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Paste the 6-character HUIDs copied from BIS Portal or Excel sheet. '
                'They will be mapped sequentially to Serial No #1 to #$totalItems.',
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _textController,
                maxLines: 6,
                inputFormatters: [
                  UpperCaseTextFormatter(),
                ],
                decoration: InputDecoration(
                  hintText: 'e.g.\nAB12CD\nEF34GH\nIJ56KL\nMN78OP',
                  border: const OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                onChanged: _parseInput,
              ),
              const SizedBox(height: 12),

              // Mapping status preview
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _parsedHuids.length == totalItems
                      ? Colors.green.shade50
                      : Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _parsedHuids.length == totalItems
                        ? Colors.green.shade300
                        : Colors.amber.shade300,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _parsedHuids.length == totalItems
                          ? Icons.check_circle
                          : Icons.info_outline,
                      color: _parsedHuids.length == totalItems
                          ? Colors.green
                          : Colors.amber.shade800,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Total Ornaments in Lot: $totalItems | HUIDs Detected: ${_parsedHuids.length}'
                        '${_parsedHuids.length != totalItems ? " (Count mismatch, check entries)" : " (Perfect Match!)"}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: _parsedHuids.length == totalItems
                              ? Colors.green.shade900
                              : Colors.amber.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (_parsedHuids.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text('Sequential Mapping Preview:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 6),
                Container(
                  height: 140,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    itemCount: widget.existingItems.length,
                    separatorBuilder: (context, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = widget.existingItems[index];
                      final huid = index < _parsedHuids.length ? _parsedHuids[index] : '---';
                      final isValid = huid.length == 6;

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Text('#${item.serialNo}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(width: 12),
                            Text(item.productName),
                            const Spacer(),
                            Text(
                              huid,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                color: isValid ? Colors.black : Colors.red,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (huid != '---')
                              Icon(
                                isValid ? Icons.check : Icons.warning_amber,
                                size: 16,
                                color: isValid ? Colors.green : Colors.red,
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _parsedHuids.isEmpty
              ? null
              : () {
                  // Build updates list
                  final updates = <Map<String, dynamic>>[];
                  for (int i = 0; i < widget.existingItems.length; i++) {
                    if (i < _parsedHuids.length) {
                      updates.add({
                        'id': widget.existingItems[i].id,
                        'huid_number': _parsedHuids[i],
                      });
                    }
                  }
                  Navigator.of(context).pop(updates);
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueAccent,
            foregroundColor: Colors.white,
          ),
          child: const Text('Apply HUID Mapping'),
        ),
      ],
    );
  }
}
