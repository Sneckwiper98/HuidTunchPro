import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import '../../core/theme/app_theme.dart';
import '../../models/customer_model.dart';
import '../../models/lot_model.dart';
import '../../models/invoice_model.dart';
import '../../repositories/providers.dart';
import '../../core/printer/invoice_pdf_generator.dart';
import 'generate_invoice_dialog.dart';
import '../common/branding_footer.dart';

class PartyBillingScreen extends ConsumerStatefulWidget {
  final String? initialCustomerId;

  const PartyBillingScreen({super.key, this.initialCustomerId});

  @override
  ConsumerState<PartyBillingScreen> createState() => _PartyBillingScreenState();
}

class _PartyBillingScreenState extends ConsumerState<PartyBillingScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedCustomerId = 'ALL';
  final Set<String> _selectedLotIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    if (widget.initialCustomerId != null && widget.initialCustomerId!.isNotEmpty) {
      _selectedCustomerId = widget.initialCustomerId!;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customersListProvider);
    final filterCustId = _selectedCustomerId == 'ALL' ? null : _selectedCustomerId;
    final invoicesAsync = ref.watch(invoicesListProvider(filterCustId));
    final unbilledLotsAsync = ref.watch(unbilledLotsProvider(filterCustId));
    final centerSettings = ref.watch(userSettingsProvider).valueOrNull;

    final isMobile = MediaQuery.of(context).size.width < 750;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.receipt_long, color: AppColors.primaryGold, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                isMobile ? 'Party Billing' : 'Party Billing & Tax Invoices',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: isMobile ? 15 : 18),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Billing Data',
            onPressed: () {
              ref.invalidate(invoicesListProvider);
              ref.invalidate(unbilledLotsProvider);
            },
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primaryGold,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.pending_actions), text: 'Unbilled Lots / Vouchers'),
            Tab(icon: Icon(Icons.history), text: 'Invoice History'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Filter Bar & KPI Summary
          Container(
            padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 20, vertical: isMobile ? 10 : 14),
            color: Colors.white,
            child: isMobile
                ? Column(
                    children: [
                      customersAsync.when(
                        data: (customers) {
                          return DropdownButtonFormField<String>(
                            value: _selectedCustomerId,
                            decoration: InputDecoration(
                              labelText: 'Filter by Party / Jeweller',
                              prefixIcon: const Icon(Icons.store, color: AppColors.primaryGold),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              isDense: true,
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: 'ALL',
                                child: Text('All Parties / Jewellers (Consolidated)', style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                              ...customers.map(
                                (c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Text('${c.shopName} (${c.name})'),
                                ),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _selectedCustomerId = val;
                                  _selectedLotIds.clear();
                                });
                              }
                            },
                          );
                        },
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('Error loading parties: $e'),
                      ),
                      const SizedBox(height: 8),
                      invoicesAsync.when(
                        data: (invoices) {
                          final totalBilled = invoices.fold<double>(0.0, (sum, i) => sum + i.grandTotal);
                          final totalPaid = invoices
                              .where((i) => i.paymentStatus.toUpperCase() == 'PAID')
                              .fold<double>(0.0, (sum, i) => sum + i.grandTotal);
                          final totalPending = totalBilled - totalPaid;

                          return Row(
                            children: [
                              _kpiBadge('Total Billed', '₹${totalBilled.toStringAsFixed(0)}', Colors.blue.shade800),
                              const SizedBox(width: 6),
                              _kpiBadge('Paid', '₹${totalPaid.toStringAsFixed(0)}', Colors.green.shade800),
                              const SizedBox(width: 6),
                              _kpiBadge('Pending', '₹${totalPending.toStringAsFixed(0)}', Colors.orange.shade900),
                            ],
                          );
                        },
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      // Party Selector Dropdown
                      Expanded(
                        flex: 3,
                        child: customersAsync.when(
                          data: (customers) {
                            return DropdownButtonFormField<String>(
                              value: _selectedCustomerId,
                              decoration: InputDecoration(
                                labelText: 'Filter by Party / Jeweller',
                                prefixIcon: const Icon(Icons.store, color: AppColors.primaryGold),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                isDense: true,
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: 'ALL',
                                  child: Text('All Parties / Jewellers (Consolidated)', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                                ...customers.map(
                                  (c) => DropdownMenuItem(
                                    value: c.id,
                                    child: Text('${c.shopName} (${c.name})'),
                                  ),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedCustomerId = val;
                                    _selectedLotIds.clear();
                                  });
                                }
                              },
                            );
                          },
                          loading: () => const LinearProgressIndicator(),
                          error: (e, _) => Text('Error loading parties: $e'),
                        ),
                      ),
                      const SizedBox(width: 16),

                      // KPI Stats Pill
                      Expanded(
                        flex: 4,
                        child: invoicesAsync.when(
                          data: (invoices) {
                            final totalBilled = invoices.fold<double>(0.0, (sum, i) => sum + i.grandTotal);
                            final totalPaid = invoices
                                .where((i) => i.paymentStatus.toUpperCase() == 'PAID')
                                .fold<double>(0.0, (sum, i) => sum + i.grandTotal);
                            final totalPending = totalBilled - totalPaid;

                            return Row(
                              children: [
                                _kpiBadge('Total Billed', '₹${totalBilled.toStringAsFixed(0)}', Colors.blue.shade800),
                                const SizedBox(width: 8),
                                _kpiBadge('Paid', '₹${totalPaid.toStringAsFixed(0)}', Colors.green.shade800),
                                const SizedBox(width: 8),
                                _kpiBadge('Pending', '₹${totalPending.toStringAsFixed(0)}', Colors.orange.shade900),
                              ],
                            );
                          },
                          loading: () => const SizedBox.shrink(),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ),
          ),

          const Divider(height: 1),

          // Main Tabs Body
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Unbilled Lots
                _buildUnbilledLotsTab(unbilledLotsAsync, customersAsync, isMobile: isMobile),

                // Tab 2: Invoice History
                _buildInvoiceHistoryTab(invoicesAsync, centerSettings, isMobile: isMobile),
              ],
            ),
          ),

          const BrandingFooter(),
        ],
      ),
    );
  }

  Widget _kpiBadge(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 2),
            Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildUnbilledLotsTab(
    AsyncValue<List<Lot>> unbilledLotsAsync,
    AsyncValue<List<Customer>> customersAsync, {
    required bool isMobile,
  }) {
    return unbilledLotsAsync.when(
      data: (lots) {
        if (lots.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_outline, size: 64, color: Colors.green.shade300),
                const SizedBox(height: 12),
                const Text(
                  'All vouchers have been billed!',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.bgDark),
                ),
                const SizedBox(height: 6),
                const Text(
                  'No pending unbilled inward lots found for the selected filter.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          );
        }

        final customers = customersAsync.valueOrNull ?? [];

        return Column(
          children: [
            // Selection Summary & Bill Generation Action Bar
            Container(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 20, vertical: 10),
              color: Colors.amber.shade50,
              child: isMobile
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Checkbox(
                              value: _selectedLotIds.length == lots.length && lots.isNotEmpty,
                              tristate: _selectedLotIds.isNotEmpty && _selectedLotIds.length < lots.length,
                              onChanged: (val) {
                                setState(() {
                                  if (val == true) {
                                    _selectedLotIds.addAll(lots.map((l) => l.id));
                                  } else {
                                    _selectedLotIds.clear();
                                  }
                                });
                              },
                            ),
                            Expanded(
                              child: Text(
                                'Select All (${_selectedLotIds.length}/${lots.length} selected)',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        if (_selectedLotIds.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          ElevatedButton.icon(
                            icon: const Icon(Icons.add_shopping_cart, size: 16),
                            label: Text('Generate Bill (${_selectedLotIds.length} Lots)'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.bgDark,
                              foregroundColor: AppColors.primaryGold,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            onPressed: () => _openBillDialogForSelected(lots, customers),
                          ),
                        ],
                      ],
                    )
                  : Row(
                      children: [
                        Checkbox(
                          value: _selectedLotIds.length == lots.length && lots.isNotEmpty,
                          tristate: _selectedLotIds.isNotEmpty && _selectedLotIds.length < lots.length,
                          onChanged: (val) {
                            setState(() {
                              if (val == true) {
                                _selectedLotIds.addAll(lots.map((l) => l.id));
                              } else {
                                _selectedLotIds.clear();
                              }
                            });
                          },
                        ),
                        Text(
                          'Select All (${_selectedLotIds.length} of ${lots.length} selected)',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const Spacer(),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.add_shopping_cart),
                          label: Text('Generate Bill for ${_selectedLotIds.length} Lots'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _selectedLotIds.isEmpty ? Colors.grey : AppColors.bgDark,
                            foregroundColor: AppColors.primaryGold,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                          onPressed: _selectedLotIds.isEmpty
                              ? null
                              : () => _openBillDialogForSelected(lots, customers),
                        ),
                      ],
                    ),
            ),

            // List of Unbilled Lots
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: lots.length,
                separatorBuilder: (context, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final lot = lots[index];
                  final isSelected = _selectedLotIds.contains(lot.id);
                  final customer = customers.firstWhere(
                    (c) => c.id == lot.customerId,
                    orElse: () => Customer(
                      id: lot.customerId,
                      name: 'Party',
                      shopName: 'Party Shop',
                      phone: '',
                      createdAt: DateTime.now(),
                    ),
                  );

                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? AppColors.primaryGold : Colors.grey.shade300,
                        width: isSelected ? 2 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 12, vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Checkbox(
                                value: isSelected,
                                onChanged: (val) {
                                  setState(() {
                                    if (val == true) {
                                      _selectedLotIds.add(lot.id);
                                    } else {
                                      _selectedLotIds.remove(lot.id);
                                    }
                                  });
                                },
                              ),
                              Expanded(
                                child: Row(
                                  children: [
                                    Text(
                                      lot.lotNumber,
                                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: AppColors.bgDark),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: lot.metalType == 'SILVER' ? Colors.blue.shade50 : Colors.amber.shade50,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: lot.metalType == 'SILVER' ? Colors.blue.shade200 : Colors.amber.shade300,
                                        ),
                                      ),
                                      child: Text(
                                        '${lot.metalType} (${lot.declaredPurity})',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: lot.metalType == 'SILVER' ? Colors.blue.shade900 : Colors.amber.shade900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.receipt, size: 14),
                                label: const Text('Bill', style: TextStyle(fontSize: 12)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryGold,
                                  foregroundColor: AppColors.bgDark,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                ),
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder: (context) => GenerateInvoiceDialog(
                                      customer: customer,
                                      selectedLots: [lot],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 44, bottom: 4),
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.store, size: 13, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(customer.shopName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87)),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.straighten, size: 13, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text('${lot.totalPieces} Pcs', style: const TextStyle(fontSize: 12, color: Colors.black87)),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.scale, size: 13, color: Colors.teal),
                                    const SizedBox(width: 4),
                                    Text('${lot.totalGrossWeight.toStringAsFixed(3)} g', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.teal)),
                                  ],
                                ),
                              ],
                            ),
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
      error: (e, _) => Center(child: Text('Error loading unbilled lots: $e')),
    );
  }

  Widget _buildInvoiceHistoryTab(
    AsyncValue<List<Invoice>> invoicesAsync,
    dynamic centerSettings, {
    required bool isMobile,
  }) {
    return invoicesAsync.when(
      data: (invoices) {
        if (invoices.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey.shade400),
                const SizedBox(height: 12),
                const Text(
                  'No invoices generated yet',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.bgDark),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Select unbilled lots from the first tab to generate your first party tax invoice.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: EdgeInsets.all(isMobile ? 10 : 16),
          itemCount: invoices.length,
          separatorBuilder: (context, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final inv = invoices[index];
            final isPaid = inv.paymentStatus.toUpperCase() == 'PAID';

            if (isMobile) {
              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: isPaid ? Colors.green.shade50 : Colors.red.shade50,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              isPaid ? Icons.check_circle : Icons.hourglass_top,
                              color: isPaid ? Colors.green : Colors.red,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              inv.invoiceNumber,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: AppColors.bgDark),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isPaid ? Colors.green.shade100 : Colors.red.shade100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              inv.paymentStatus.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isPaid ? Colors.green.shade900 : Colors.red.shade900,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
                            onPressed: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Delete Invoice?'),
                                  content: Text('Delete invoice ${inv.invoiceNumber}? Lots will revert to unbilled.'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                      onPressed: () => Navigator.pop(context, true),
                                      child: const Text('Delete', style: TextStyle(color: Colors.white)),
                                    ),
                                  ],
                                ),
                              );
                              if (confirm == true) {
                                await ref.read(invoiceRepoProvider).deleteInvoice(inv.id);
                                ref.invalidate(invoicesListProvider);
                                ref.invalidate(unbilledLotsProvider);
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Party: ${inv.customerShop} (${inv.customerName})',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${inv.invoiceDate.toString().split(' ')[0]} • ${inv.items.length} Lots',
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                          Text(
                            '₹${inv.grandTotal.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.darkGold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: Icon(isPaid ? Icons.undo : Icons.check_circle_outline, size: 15),
                              label: Text(isPaid ? 'Mark Pending' : 'Mark Paid', style: const TextStyle(fontSize: 12)),
                              onPressed: () async {
                                final newStatus = isPaid ? 'PENDING' : 'PAID';
                                await ref.read(invoiceRepoProvider).updatePaymentStatus(inv.id, newStatus, inv.paymentMode);
                                ref.invalidate(invoicesListProvider);
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.print, size: 15),
                              label: const Text('PDF Invoice', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue.shade700,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                final settings = centerSettings ?? ref.read(userSettingsProvider).valueOrNull;
                                final pdfBytes = await InvoicePdfGenerator.generateInvoicePdf(
                                  invoice: inv,
                                  centerSettings: settings,
                                );
                                await Printing.layoutPdf(
                                  onLayout: (format) async => pdfBytes,
                                  name: 'Invoice_${inv.invoiceNumber}',
                                );
                              },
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    // Invoice Icon & Number
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isPaid ? Colors.green.shade50 : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isPaid ? Icons.check_circle : Icons.hourglass_top,
                        color: isPaid ? Colors.green : Colors.red,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Invoice Details
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                inv.invoiceNumber,
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.bgDark),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isPaid ? Colors.green.shade100 : Colors.red.shade100,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  inv.paymentStatus.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isPaid ? Colors.green.shade900 : Colors.red.shade900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Party: ${inv.customerShop} (${inv.customerName})',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Date: ${inv.invoiceDate.toString().split(' ')[0]}  •  Mode: ${inv.paymentMode}  •  ${inv.items.length} Lots Included',
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),

                    // Amount Details
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Grand Total (with GST)', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          Text(
                            '₹${inv.grandTotal.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppColors.darkGold,
                            ),
                          ),
                          Text(
                            'Subtotal: ₹${inv.subtotal.toStringAsFixed(2)} | GST: ₹${(inv.cgstAmount + inv.sgstAmount).toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 16),

                    // Action Buttons
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Quick toggle payment status
                        IconButton(
                          icon: Icon(
                            isPaid ? Icons.undo : Icons.check_circle_outline,
                            color: isPaid ? Colors.orange : Colors.green,
                          ),
                          tooltip: isPaid ? 'Mark as Pending' : 'Mark as Paid',
                          onPressed: () async {
                            final newStatus = isPaid ? 'PENDING' : 'PAID';
                            await ref.read(invoiceRepoProvider).updatePaymentStatus(inv.id, newStatus, inv.paymentMode);
                            ref.invalidate(invoicesListProvider);
                          },
                        ),

                        // View/Print PDF Button
                        ElevatedButton.icon(
                          icon: const Icon(Icons.print, size: 16),
                          label: const Text('Tax Invoice PDF'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          ),
                          onPressed: () async {
                            final settings = centerSettings ?? ref.read(userSettingsProvider).valueOrNull;
                            final pdfBytes = await InvoicePdfGenerator.generateInvoicePdf(
                              invoice: inv,
                              centerSettings: settings,
                            );

                            await Printing.layoutPdf(
                              onLayout: (format) async => pdfBytes,
                              name: 'Invoice_${inv.invoiceNumber}',
                            );
                          },
                        ),
                        const SizedBox(width: 6),

                        // Delete Invoice
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          tooltip: 'Delete Invoice & Revert Lots',
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Delete Invoice?'),
                                content: Text('Are you sure you want to delete invoice ${inv.invoiceNumber}? Associated lots will be reverted to unbilled.'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                    onPressed: () => Navigator.pop(context, true),
                                    child: const Text('Delete', style: TextStyle(color: Colors.white)),
                                  ),
                                ],
                              ),
                            );

                            if (confirm == true) {
                              await ref.read(invoiceRepoProvider).deleteInvoice(inv.id);
                              ref.invalidate(invoicesListProvider);
                              ref.invalidate(unbilledLotsProvider);
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading invoices: $e')),
    );
  }

  void _openBillDialogForSelected(List<Lot> allLots, List<Customer> customers) {
    final selectedLots = allLots.where((l) => _selectedLotIds.contains(l.id)).toList();
    if (selectedLots.isEmpty) return;

    // Verify all selected lots belong to the same customer, or pick the first
    final firstCustomerId = selectedLots.first.customerId;
    final customer = customers.firstWhere(
      (c) => c.id == firstCustomerId,
      orElse: () => Customer(
        id: firstCustomerId,
        name: selectedLots.first.lotNumber,
        shopName: 'Jeweller Party',
        phone: '',
        createdAt: DateTime.now(),
      ),
    );

    showDialog(
      context: context,
      builder: (context) => GenerateInvoiceDialog(
        customer: customer,
        selectedLots: selectedLots,
      ),
    ).then((_) {
      setState(() => _selectedLotIds.clear());
    });
  }
}
