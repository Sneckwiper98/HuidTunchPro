import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../models/lot_model.dart';
import '../../models/lot_item_model.dart';
import '../../core/utils/uppercase_formatter.dart';
import '../../core/printer/label_format.dart';
import '../../core/database/local_database.dart';
import '../../repositories/providers.dart';
import 'huid_bulk_import_dialog.dart';
import '../print/label_preview_screen.dart';
import '../print/single_tag_widget.dart';
import '../common/branding_footer.dart';
import '../billing/party_billing_screen.dart';

class LotItemsScreen extends ConsumerStatefulWidget {
  final Lot lot;

  const LotItemsScreen({super.key, required this.lot});

  @override
  ConsumerState<LotItemsScreen> createState() => _LotItemsScreenState();
}

class _LotItemsScreenState extends ConsumerState<LotItemsScreen> {
  final _productNameController = TextEditingController(text: 'Ring');
  final _grossWtController = TextEditingController();
  final _huidController = TextEditingController();
  final _itemSearchController = TextEditingController();

  final _grossWtFocusNode = FocusNode();
  final _huidFocusNode = FocusNode();

  String _searchFilter = '';

  final List<String> _quickProductList = [
    'Ring',
    'Chain',
    'Bangle',
    'Tops',
    'Necklace',
    'Mangalsutra',
    'Pendant',
    'Bracelet',
    'Payal',
    'Coin',
    'Kada',
    'Earring',
    'Gold Ornaments',
  ];

  @override
  void dispose() {
    _productNameController.dispose();
    _grossWtController.dispose();
    _huidController.dispose();
    _itemSearchController.dispose();
    _grossWtFocusNode.dispose();
    _huidFocusNode.dispose();
    super.dispose();
  }

  Future<void> _addItem(List<LotItem> currentItems) async {
    final grossWt = double.tryParse(_grossWtController.text.trim());
    if (grossWt == null || grossWt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid Gross Weight in grams (e.g. 5.420)')),
      );
      _grossWtFocusNode.requestFocus();
      return;
    }

    final huid = _huidController.text.trim().toUpperCase();
    final nextSerial = currentItems.isEmpty ? 1 : currentItems.last.serialNo + 1;

    try {
      final repo = ref.read(lotItemRepoProvider);
      await repo.addItem(
        lotId: widget.lot.id,
        serialNo: nextSerial,
        productName: _productNameController.text.trim(),
        grossWeight: grossWt,
        huidNumber: huid.isNotEmpty ? huid : 'PENDING',
      );

      _grossWtController.clear();
      _huidController.clear();
      ref.invalidate(lotItemsFamilyProvider(widget.lot.id));
      ref.invalidate(lotsListProvider);

      // Re-focus weight input for rapid successive entry
      _grossWtFocusNode.requestFocus();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding item: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _openBulkHuidDialog(List<LotItem> items) async {
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add ornaments first before mapping HUIDs.')),
      );
      return;
    }

    final updates = await showDialog<List<Map<String, dynamic>>>(
      context: context,
      builder: (context) => HuidBulkImportDialog(existingItems: items),
    );

    if (updates != null && updates.isNotEmpty) {
      final repo = ref.read(lotItemRepoProvider);
      await repo.updateBulkHUIDs(updates);
      ref.invalidate(lotItemsFamilyProvider(widget.lot.id));
      ref.invalidate(lotsListProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully mapped ${updates.length} HUIDs!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _showEditItemDialog(LotItem item) async {
    final nameCtrl = TextEditingController(text: item.productName);
    final wtCtrl = TextEditingController(text: item.grossWeight.toStringAsFixed(3));
    final huidCtrl = TextEditingController(text: item.huidNumber == 'PENDING' ? '' : item.huidNumber);

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.edit, color: AppColors.darkGold, size: 20),
            const SizedBox(width: 8),
            Text('Edit Ornament #${item.serialNo}'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Ornament Type'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: wtCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Gross Weight (g)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: huidCtrl,
              maxLength: 6,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                UpperCaseTextFormatter(),
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
              ],
              decoration: const InputDecoration(
                labelText: 'HUID (6 Chars)',
                counterText: '',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.darkGold, foregroundColor: Colors.white),
            onPressed: () async {
              final newWt = double.tryParse(wtCtrl.text.trim()) ?? item.grossWeight;
              final newHuid = huidCtrl.text.trim().toUpperCase();
              final finalHuid = newHuid.isNotEmpty ? newHuid : 'PENDING';

              final repo = ref.read(lotItemRepoProvider);
              await repo.updateBulkHUIDs([
                {
                  'id': item.id,
                  'huid_number': finalHuid,
                }
              ]);

              // Update name and weight in database directly
              final db = await LocalDatabase.database;
              await db.update(
                'lot_items',
                {
                  'product_name': nameCtrl.text.trim(),
                  'gross_weight': newWt,
                },
                where: 'id = ?',
                whereArgs: [item.id],
              );

              ref.invalidate(lotItemsFamilyProvider(widget.lot.id));
              ref.invalidate(lotsListProvider);
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );

    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Item updated successfully!'), backgroundColor: Colors.green),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(lotItemsFamilyProvider(widget.lot.id));
    final userSettings = ref.watch(userSettingsProvider).valueOrNull;
    final centerName = userSettings?.centerName ?? 'Shree Ram HUID Center';
    final codeType = LabelCodeType.fromString(userSettings?.defaultCodeType);
    final widthMm = userSettings?.labelWidthMm ?? 50.0;
    final heightMm = userSettings?.labelHeightMm ?? 12.0;
    final isMobile = MediaQuery.of(context).size.width < 750;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Lot: ${widget.lot.lotNumber}',
              style: TextStyle(fontSize: isMobile ? 15 : 16, fontWeight: FontWeight.w900),
              overflow: TextOverflow.ellipsis,
            ),
            if (!isMobile)
              Text(
                '${widget.lot.customerShop ?? 'Customer'} • Lot Management Station',
                style: const TextStyle(fontSize: 12, color: Colors.white70),
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        actions: [
          if (isMobile)
            IconButton(
              icon: const Icon(Icons.receipt_long, color: AppColors.primaryGold),
              tooltip: 'Generate Bill',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => PartyBillingScreen(initialCustomerId: widget.lot.customerId),
                  ),
                );
              },
            )
          else
            ElevatedButton.icon(
              icon: const Icon(Icons.receipt_long, size: 16),
              label: const Text('Generate Bill', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGold,
                foregroundColor: AppColors.bgDark,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => PartyBillingScreen(initialCustomerId: widget.lot.customerId),
                  ),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Items',
            onPressed: () => ref.invalidate(lotItemsFamilyProvider(widget.lot.id)),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: itemsAsync.when(
              data: (items) {
                final totalWt = items.fold<double>(0.0, (sum, i) => sum + i.grossWeight);
                final printedCount = items.where((i) => i.isPrinted).length;
                final allPrinted = printedCount == items.length && items.isNotEmpty;

                // Filter items by search query if user typed anything
                final filteredItems = items.where((i) {
                  if (_searchFilter.isEmpty) return true;
                  final q = _searchFilter.toLowerCase();
                  return i.productName.toLowerCase().contains(q) ||
                      i.huidNumber.toLowerCase().contains(q) ||
                      i.serialNo.toString() == q;
                }).toList();

                return Column(
                  children: [
                    // Top Overview Metrics Bar
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 12 : 20,
                        vertical: isMobile ? 8 : 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
                      ),
                      child: isMobile
                          ? Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    _buildStatBadge(
                                      icon: Icons.diamond_outlined,
                                      label: 'Total Pcs',
                                      value: '${items.length}',
                                      color: AppColors.darkGold,
                                    ),
                                    _buildStatBadge(
                                      icon: Icons.scale_outlined,
                                      label: 'Gross Wt',
                                      value: '${totalWt.toStringAsFixed(3)} g',
                                      color: Colors.teal.shade700,
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: allPrinted ? Colors.green.shade50 : Colors.blue.shade50,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: allPrinted ? Colors.green.shade300 : Colors.blue.shade300,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            allPrinted ? Icons.check_circle : Icons.print_outlined,
                                            size: 13,
                                            color: allPrinted ? Colors.green.shade800 : Colors.blue.shade800,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '$printedCount/${items.length}',
                                            style: TextStyle(
                                              color: allPrinted ? Colors.green.shade800 : Colors.blue.shade800,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (items.length > 5) ...[
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _itemSearchController,
                                    decoration: InputDecoration(
                                      hintText: 'Filter HUID or ornament...',
                                      prefixIcon: const Icon(Icons.search, size: 16),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      suffixIcon: _searchFilter.isNotEmpty
                                          ? IconButton(
                                              icon: const Icon(Icons.clear, size: 14),
                                              onPressed: () {
                                                _itemSearchController.clear();
                                                setState(() => _searchFilter = '');
                                              },
                                            )
                                          : null,
                                    ),
                                    onChanged: (v) => setState(() => _searchFilter = v.trim()),
                                  ),
                                ],
                              ],
                            )
                          : Row(
                              children: [
                                _buildStatBadge(
                                  icon: Icons.diamond_outlined,
                                  label: 'Total Pieces',
                                  value: '${items.length} Pcs',
                                  color: AppColors.darkGold,
                                ),
                                const SizedBox(width: 20),
                                _buildStatBadge(
                                  icon: Icons.scale_outlined,
                                  label: 'Total Gross Weight',
                                  value: '${totalWt.toStringAsFixed(3)} g',
                                  color: Colors.teal.shade700,
                                ),
                                const Spacer(),

                                // Quick Search inside Lot Items
                                if (items.length > 5) ...[
                                  SizedBox(
                                    width: 220,
                                    height: 36,
                                    child: TextField(
                                      controller: _itemSearchController,
                                      decoration: InputDecoration(
                                        hintText: 'Filter HUID or item...',
                                        prefixIcon: const Icon(Icons.search, size: 16),
                                        isDense: true,
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        suffixIcon: _searchFilter.isNotEmpty
                                            ? IconButton(
                                                icon: const Icon(Icons.clear, size: 14),
                                                onPressed: () {
                                                  _itemSearchController.clear();
                                                  setState(() => _searchFilter = '');
                                                },
                                              )
                                            : null,
                                      ),
                                      onChanged: (v) => setState(() => _searchFilter = v.trim()),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                ],

                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: allPrinted ? Colors.green.shade50 : Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: allPrinted ? Colors.green.shade300 : Colors.blue.shade300,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        allPrinted ? Icons.check_circle : Icons.print_outlined,
                                        size: 15,
                                        color: allPrinted ? Colors.green.shade800 : Colors.blue.shade800,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Printed: $printedCount / ${items.length}',
                                        style: TextStyle(
                                          color: allPrinted ? Colors.green.shade800 : Colors.blue.shade800,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),

                    // Fast Input Strip for Operators
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Product dropdown with isExpanded: true
                            SizedBox(
                              width: 175,
                              child: DropdownButtonFormField<String>(
                                initialValue: _productNameController.text,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Ornament Type',
                                  prefixIcon: Icon(Icons.style, size: 18),
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                ),
                                items: _quickProductList.map((p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(p, overflow: TextOverflow.ellipsis),
                                )).toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _productNameController.text = v);
                                },
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Gross Weight input (Pressing Enter moves cursor to HUID)
                            SizedBox(
                              width: 155,
                              child: TextField(
                                controller: _grossWtController,
                                focusNode: _grossWtFocusNode,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                textInputAction: TextInputAction.next,
                                onSubmitted: (_) => _huidFocusNode.requestFocus(),
                                decoration: const InputDecoration(
                                  labelText: 'Gross Wt (g) *',
                                  hintText: '5.420',
                                  prefixIcon: Icon(Icons.scale, size: 18),
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // HUID input (Pressing Enter adds item immediately and refocuses weight!)
                            SizedBox(
                              width: 155,
                              child: TextField(
                                controller: _huidController,
                                focusNode: _huidFocusNode,
                                textCapitalization: TextCapitalization.characters,
                                maxLength: 6,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _addItem(items),
                                inputFormatters: [
                                  UpperCaseTextFormatter(),
                                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'HUID (6 Chars)',
                                  hintText: 'AB12CD',
                                  counterText: '',
                                  prefixIcon: Icon(Icons.qr_code, size: 18),
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),

                            // Add Button
                            ElevatedButton.icon(
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Add Ornament [Enter]'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.darkGold,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                              ),
                              onPressed: () => _addItem(items),
                            ),
                            const SizedBox(width: 20),

                            // Bulk Import HUID Action Button
                            OutlinedButton.icon(
                              icon: const Icon(Icons.auto_awesome, color: Colors.blueAccent),
                              label: const Text('Bulk Map HUIDs (BIS)', style: TextStyle(fontWeight: FontWeight.bold)),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                side: const BorderSide(color: Colors.blueAccent),
                              ),
                              onPressed: () => _openBulkHuidDialog(items),
                            ),
                            const SizedBox(width: 12),

                            // Print All Labels Button
                            ElevatedButton.icon(
                              icon: const Icon(Icons.print, size: 18),
                              label: Text(
                                'Preview & Print Labels (${items.length})',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade700,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                              ),
                              onPressed: items.isEmpty
                                  ? null
                                  : () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (context) => LabelPreviewScreen(
                                            lot: widget.lot,
                                            items: items,
                                          ),
                                        ),
                                      );
                                    },
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Items List View
                    Expanded(
                      child: filteredItems.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.diamond_outlined, size: 68, color: Colors.grey.shade400),
                                  const SizedBox(height: 12),
                                  Text(
                                    items.isEmpty ? 'No Ornaments Added Yet' : 'No ornaments match "$_searchFilter"',
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.bgDark),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    items.isEmpty
                                        ? 'Enter gross weight, HUID, and press [Enter] for rapid entry.'
                                        : 'Clear the search box above to show all items.',
                                    style: TextStyle(color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              padding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 12 : 20,
                                vertical: isMobile ? 10 : 16,
                              ),
                              itemCount: filteredItems.length,
                              separatorBuilder: (context, _) => SizedBox(height: isMobile ? 6 : 8),
                              itemBuilder: (context, index) {
                                final item = filteredItems[index];

                                if (isMobile) {
                                  return Card(
                                    elevation: 0.8,
                                    color: index % 2 == 0 ? Colors.white : const Color(0xFFFAFBFD),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      side: BorderSide(color: Colors.grey.shade200),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // Top Row: #Serial + Product Name + Edit & Delete
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: AppColors.bgDark,
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  '#${item.serialNo}',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  item.productName.toUpperCase(),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 13,
                                                    color: AppColors.bgDark,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              InkWell(
                                                onTap: () => _showEditItemDialog(item),
                                                child: const Padding(
                                                  padding: EdgeInsets.all(4),
                                                  child: Icon(Icons.edit_outlined, color: Colors.blueGrey, size: 18),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              InkWell(
                                                onTap: () async {
                                                  final repo = ref.read(lotItemRepoProvider);
                                                  await repo.deleteItem(item.id);
                                                  ref.invalidate(lotItemsFamilyProvider(widget.lot.id));
                                                  ref.invalidate(lotsListProvider);
                                                },
                                                child: const Padding(
                                                  padding: EdgeInsets.all(4),
                                                  child: Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          // Bottom Row: Gross Weight + HUID badge + View Tag Pill
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                children: [
                                                  const Icon(Icons.scale, size: 14, color: Colors.teal),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    '${item.grossWeight.toStringAsFixed(3)} g',
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.w800,
                                                      fontSize: 13,
                                                      color: Colors.teal,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              Row(
                                                children: [
                                                  const Text('HUID: ', style: TextStyle(color: Colors.grey, fontSize: 11)),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: item.huidNumber == 'PENDING' ? Colors.red.shade50 : AppColors.lightGold,
                                                      borderRadius: BorderRadius.circular(4),
                                                      border: Border.all(
                                                        color: item.huidNumber == 'PENDING' ? Colors.red.shade300 : AppColors.primaryGold,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      item.huidNumber,
                                                      style: TextStyle(
                                                        fontFamily: 'monospace',
                                                        fontWeight: FontWeight.w900,
                                                        fontSize: 12,
                                                        color: item.huidNumber == 'PENDING' ? Colors.red.shade800 : AppColors.darkGold,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              InkWell(
                                                onTap: () {
                                                  showDialog(
                                                    context: context,
                                                    builder: (ctx) => AlertDialog(
                                                      title: Text('#${item.serialNo} - ${item.productName}'),
                                                      content: Center(
                                                      child: SingleTagWidget(
                                                          item: item,
                                                          centerName: centerName,
                                                          codeType: codeType,
                                                          widthMm: widthMm,
                                                          heightMm: heightMm,
                                                          scale: 1.0,
                                                        ),
                                                      ),
                                                      actions: [
                                                        TextButton(
                                                          onPressed: () => Navigator.pop(ctx),
                                                          child: const Text('Close'),
                                                        ),
                                                      ],
                                                    ),
                                                  );
                                                },
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey.shade100,
                                                    borderRadius: BorderRadius.circular(6),
                                                    border: Border.all(color: Colors.grey.shade300),
                                                  ),
                                                  child: const Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(Icons.remove_red_eye, size: 12, color: AppColors.bgDark),
                                                      SizedBox(width: 4),
                                                      Text(
                                                        'Tag',
                                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.bgDark),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }

                                return Card(
                                  elevation: 0.8,
                                  color: index % 2 == 0 ? Colors.white : const Color(0xFFFAFBFD),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: BorderSide(color: Colors.grey.shade200),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                    child: Row(
                                      children: [
                                        // Serial No badge
                                        Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: AppColors.bgDark,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Center(
                                            child: Text(
                                              '#${item.serialNo}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),

                                        // Product Name
                                        Expanded(
                                          flex: 2,
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.productName.toUpperCase(),
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.bgDark),
                                              ),
                                              Text(
                                                'Item #${item.serialNo}',
                                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                                              ),
                                            ],
                                          ),
                                        ),

                                        // Gross Weight
                                        Expanded(
                                          flex: 2,
                                          child: Row(
                                            children: [
                                              const Icon(Icons.scale, size: 15, color: Colors.teal),
                                              const SizedBox(width: 6),
                                              Text(
                                                '${item.grossWeight.toStringAsFixed(3)} g',
                                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Colors.teal),
                                              ),
                                            ],
                                          ),
                                        ),

                                        // HUID Badge
                                        Expanded(
                                          flex: 2,
                                          child: Row(
                                            children: [
                                              const Text('HUID: ', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: item.huidNumber == 'PENDING' ? Colors.red.shade50 : AppColors.lightGold,
                                                  borderRadius: BorderRadius.circular(4),
                                                  border: Border.all(
                                                    color: item.huidNumber == 'PENDING' ? Colors.red.shade300 : AppColors.primaryGold,
                                                  ),
                                                ),
                                                child: Text(
                                                  item.huidNumber,
                                                  style: TextStyle(
                                                    fontFamily: 'monospace',
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 13,
                                                    color: item.huidNumber == 'PENDING' ? Colors.red.shade800 : AppColors.darkGold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),

                                        // Realistic Tag Thumbnail Preview (matches selected format & QR/Barcode)
                                        SingleTagWidget(
                                          item: item,
                                          centerName: centerName,
                                          codeType: codeType,
                                          widthMm: widthMm,
                                          heightMm: heightMm,
                                          scale: 0.65,
                                        ),
                                        const SizedBox(width: 14),

                                        // Quick Edit Button
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined, color: Colors.blueGrey, size: 20),
                                          tooltip: 'Edit Item',
                                          onPressed: () => _showEditItemDialog(item),
                                        ),

                                        // Delete Button
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                          tooltip: 'Remove Item',
                                          onPressed: () async {
                                            final repo = ref.read(lotItemRepoProvider);
                                            await repo.deleteItem(item.id);
                                            ref.invalidate(lotItemsFamilyProvider(widget.lot.id));
                                            ref.invalidate(lotsListProvider);
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
            ),
          ),

          // Persistent Footer
          const BrandingFooter(),
        ],
      ),
    );
  }

  Widget _buildStatBadge({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 11, fontWeight: FontWeight.w500),
            ),
            Text(
              value,
              style: TextStyle(fontWeight: FontWeight.w900, color: color, fontSize: 14),
            ),
          ],
        ),
      ],
    );
  }
}
