import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../models/lot_model.dart';
import '../../repositories/providers.dart';
import 'create_lot_dialog.dart';
import '../items/lot_items_screen.dart';
import '../print/label_preview_screen.dart';
import '../common/branding_footer.dart';
import '../common/about_dialog.dart';
import '../settings/supabase_setup_dialog.dart';
import '../settings/settings_screen.dart';
import 'upload_voucher_pdf_dialog.dart';
import '../billing/party_billing_screen.dart';
import '../billing/generate_invoice_dialog.dart';
import '../users/user_management_screen.dart';
import '../developer/developer_dashboard_screen.dart';
import '../auth/login_screen.dart';

class LotListScreen extends ConsumerStatefulWidget {
  const LotListScreen({super.key});

  @override
  ConsumerState<LotListScreen> createState() => _LotListScreenState();
}

class _LotListScreenState extends ConsumerState<LotListScreen> {
  final _searchController = TextEditingController();
  String _selectedFilter = 'ALL'; // 'ALL', 'GOLD', 'SILVER', 'PENDING', 'PRINTED'
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lotsAsync = ref.watch(lotsListProvider);
    final currentUser = ref.watch(authProvider).currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Slate-100 clean background
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primaryGold, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryGold.withValues(alpha: 0.35),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  AppBranding.appLogoPath,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'HUID & Tunch Print Pro',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 0.3),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'by ${AppBranding.ownerName}',
                    style: const TextStyle(fontSize: 11, color: AppColors.primaryGold, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Local Storage Active Indicator
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.shade800,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.green.shade400, width: 0.8),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle, size: 13, color: Colors.white),
                SizedBox(width: 5),
                Text(
                  'Local SQLite Offline',
                  style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),

          IconButton(
            icon: const Icon(Icons.cloud_sync_outlined),
            tooltip: 'Supabase Cloud Sync (Optional)',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const SupabaseSetupDialog(),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
            tooltip: 'Import BIS Delivery Voucher PDF',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const UploadVoucherPdfDialog(),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.receipt_long, color: AppColors.primaryGold),
            tooltip: 'Party Billing & Tax Invoices',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const PartyBillingScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings (Tally & Developer Console)',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'About iSecure Systems',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const ISecureAboutDialog(),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Lots',
            onPressed: () => ref.invalidate(lotsListProvider),
          ),
          const SizedBox(width: 4),

          // User Profile & Account Menu
          PopupMenuButton<String>(
            tooltip: 'User Account & Roles',
            icon: CircleAvatar(
              radius: 14,
              backgroundColor: currentUser?.isDeveloper == true
                  ? Colors.cyanAccent
                  : (currentUser?.isAdmin == true ? AppColors.primaryGold : Colors.blue.shade200),
              child: Icon(
                currentUser?.isDeveloper == true ? Icons.admin_panel_settings : Icons.person,
                size: 16,
                color: AppColors.bgDark,
              ),
            ),
            onSelected: (value) {
              if (value == 'users') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const UserManagementScreen()),
                );
              } else if (value == 'developer') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const DeveloperDashboardScreen()),
                );
              } else if (value == 'settings') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const SettingsScreen()),
                );
              } else if (value == 'logout') {
                ref.read(authProvider.notifier).logout();
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                );
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentUser?.displayName ?? 'Staff User',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    Text(
                      'Role: ${currentUser?.role.toUpperCase() ?? "STAFF"}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    const Divider(),
                  ],
                ),
              ),
              if (currentUser?.isAdmin == true || currentUser?.isDeveloper == true)
                const PopupMenuItem(
                  value: 'users',
                  child: Row(
                    children: [
                      Icon(Icons.manage_accounts, size: 18),
                      SizedBox(width: 8),
                      Text('Staff User Management'),
                    ],
                  ),
                ),
              if (currentUser?.isDeveloper == true)
                const PopupMenuItem(
                  value: 'developer',
                  child: Row(
                    children: [
                      Icon(Icons.shield, color: Colors.cyan, size: 18),
                      SizedBox(width: 8),
                      Text('Developer Master Dashboard'),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings, size: 18),
                    SizedBox(width: 8),
                    Text('Center Settings'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red, size: 18),
                    SizedBox(width: 8),
                    Text('Sign Out', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.extended(
            heroTag: 'btn_import_pdf',
            backgroundColor: Colors.red.shade700,
            foregroundColor: Colors.white,
            elevation: 3,
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text(
              'IMPORT VOUCHER PDF',
              style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
            ),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const UploadVoucherPdfDialog(),
              );
            },
          ),
          const SizedBox(width: 12),
          FloatingActionButton.extended(
            heroTag: 'btn_new_lot',
            backgroundColor: AppColors.darkGold,
            foregroundColor: Colors.white,
            elevation: 3,
            icon: const Icon(Icons.add_circle_outline),
            label: const Text(
              'NEW INWARD LOT',
              style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
            ),
            onPressed: () async {
              final newLot = await showDialog<Lot>(
                context: context,
                builder: (context) => const CreateLotDialog(),
              );
              if (newLot != null && context.mounted) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => LotItemsScreen(lot: newLot),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Main Body Content
          Expanded(
            child: lotsAsync.when(
              data: (lots) {
                // Apply Search & Filter
                final filteredLots = lots.where((lot) {
                  bool matchesFilter = true;
                  if (_selectedFilter == 'GOLD') {
                    matchesFilter = lot.metalType == 'GOLD';
                  } else if (_selectedFilter == 'SILVER') {
                    matchesFilter = lot.metalType == 'SILVER';
                  } else if (_selectedFilter == 'PENDING') {
                    matchesFilter = lot.status != 'LABEL_PRINTED';
                  } else if (_selectedFilter == 'PRINTED') {
                    matchesFilter = lot.status == 'LABEL_PRINTED';
                  }

                  final query = _searchQuery.toLowerCase();
                  final matchesQuery = query.isEmpty ||
                      lot.lotNumber.toLowerCase().contains(query) ||
                      (lot.customerShop ?? '').toLowerCase().contains(query) ||
                      (lot.customerName ?? '').toLowerCase().contains(query);
                  return matchesFilter && matchesQuery;
                }).toList();

                final totalPieces = lots.fold<int>(0, (sum, item) => sum + item.totalPieces);
                final totalGrossWt = lots.fold<double>(0.0, (sum, item) => sum + item.totalGrossWeight);
                final pendingPrintCount = lots.where((l) => l.status != 'LABEL_PRINTED').length;

                return Column(
                  children: [
                    // Top Metrics Overview Bar
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              _buildMetricCard(
                                title: 'Active Inward Lots',
                                value: lots.length.toString(),
                                subtitle: 'Registered Batches',
                                icon: Icons.folder_shared,
                                gradient: const [Color(0xFF2563EB), Color(0xFF3B82F6)],
                              ),
                              const SizedBox(width: 14),
                              _buildMetricCard(
                                title: 'Total Ornaments',
                                value: '$totalPieces Pcs',
                                subtitle: 'Items Received',
                                icon: Icons.diamond_outlined,
                                gradient: const [Color(0xFFD97706), Color(0xFFF59E0B)],
                              ),
                              const SizedBox(width: 14),
                              _buildMetricCard(
                                title: 'Total Gross Weight',
                                value: '${totalGrossWt.toStringAsFixed(3)} g',
                                subtitle: 'Pure Metal Inward',
                                icon: Icons.scale_outlined,
                                gradient: const [Color(0xFF059669), Color(0xFF10B981)],
                              ),
                              const SizedBox(width: 14),
                              _buildMetricCard(
                                title: 'Pending Label Print',
                                value: '$pendingPrintCount Lots',
                                subtitle: pendingPrintCount == 0 ? 'All Labels Printed!' : 'Ready for Tagging',
                                icon: Icons.print_outlined,
                                gradient: pendingPrintCount == 0
                                    ? const [Color(0xFF10B981), Color(0xFF34D399)]
                                    : const [Color(0xFFE11D48), Color(0xFFF43F5E)],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Search & Filter Row
                          Row(
                            children: [
                              // Search input
                              Expanded(
                                flex: 3,
                                child: TextField(
                                  controller: _searchController,
                                  decoration: InputDecoration(
                                    hintText: 'Search by Lot Number, Jeweller Shop, or Owner Name...',
                                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                                    suffixIcon: _searchQuery.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.clear, size: 18),
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(() => _searchQuery = '');
                                            },
                                          )
                                        : null,
                                    isDense: true,
                                    fillColor: const Color(0xFFF8FAFC),
                                  ),
                                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                                ),
                              ),
                              const SizedBox(width: 16),

                              // Work-friendly Filter Tabs
                              SegmentedButton<String>(
                                segments: const [
                                  ButtonSegment(value: 'ALL', label: Text('All Lots')),
                                  ButtonSegment(value: 'PENDING', label: Text('⏳ Pending Tags')),
                                  ButtonSegment(value: 'PRINTED', label: Text('✔ Printed')),
                                  ButtonSegment(value: 'GOLD', label: Text('Gold (AU)')),
                                  ButtonSegment(value: 'SILVER', label: Text('Silver (AG)')),
                                ],
                                selected: {_selectedFilter},
                                onSelectionChanged: (newSelection) {
                                  setState(() => _selectedFilter = newSelection.first);
                                },
                              ),
                              const SizedBox(width: 12),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.receipt_long, size: 16),
                                label: const Text('Party Billing', style: TextStyle(fontWeight: FontWeight.bold)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryGold,
                                  foregroundColor: AppColors.bgDark,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                ),
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (context) => const PartyBillingScreen()),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Lots Cards List
                    Expanded(
                      child: filteredLots.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.inventory_2_outlined, size: 68, color: Colors.grey.shade400),
                                  const SizedBox(height: 14),
                                  Text(
                                    lots.isEmpty ? 'No Inward Lots Yet' : 'No matching lots found',
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.bgDark),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    lots.isEmpty
                                        ? 'Click "+ NEW INWARD LOT" or "IMPORT VOUCHER PDF" to register your first lot.'
                                        : 'Try clearing your search query or changing filter tabs.',
                                    style: TextStyle(color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                              itemCount: filteredLots.length,
                              separatorBuilder: (context, _) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final lot = filteredLots[index];
                                return _buildLotCard(context, lot);
                              },
                            ),
                    ),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 12),
                    Text('Error: $err'),
                    ElevatedButton(
                      onPressed: () => ref.invalidate(lotsListProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // iSecure Systems Persistent Footer
          const BrandingFooter(),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required List<Color> gradient,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: gradient),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 1),
                  Text(
                    value,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.bgDark),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(subtitle, style: TextStyle(fontSize: 10, color: Colors.grey.shade500), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLotCard(BuildContext context, Lot lot) {
    final isGold = lot.metalType == 'GOLD';
    Color statusColor = Colors.blueGrey;
    String statusLabel = 'Inward Received';
    IconData statusIcon = Icons.inbox;

    if (lot.status == 'TESTED') {
      statusColor = Colors.blue.shade700;
      statusLabel = 'Tunch Tested';
      statusIcon = Icons.science;
    } else if (lot.status == 'HUID_ALLOCATED') {
      statusColor = Colors.purple.shade700;
      statusLabel = 'HUID Allocated';
      statusIcon = Icons.qr_code;
    } else if (lot.status == 'LABEL_PRINTED') {
      statusColor = Colors.green.shade700;
      statusLabel = 'Labels Printed';
      statusIcon = Icons.check_circle;
    }

    return Card(
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => LotItemsScreen(lot: lot),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
          child: Row(
            children: [
              // Metal Coin Avatar
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isGold
                        ? [const Color(0xFFFDE68A), const Color(0xFFF59E0B)]
                        : [const Color(0xFFE2E8F0), const Color(0xFF94A3B8)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isGold ? AppColors.darkGold : Colors.blueGrey.shade300,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isGold ? 'AU' : 'AG',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: isGold ? Colors.amber.shade900 : Colors.blueGrey.shade900,
                        ),
                      ),
                      Text(
                        isGold ? 'GOLD' : 'SILVER',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 8,
                          color: isGold ? Colors.amber.shade900 : Colors.blueGrey.shade900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Lot Details
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          lot.lotNumber,
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.bgDark),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(statusIcon, size: 12, color: statusColor),
                              const SizedBox(width: 4),
                              Text(
                                statusLabel,
                                style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Jeweller: ${lot.customerShop ?? 'General Client'} • Purity: ${lot.declaredPurity}'
                      '${lot.testedPurity != null ? " • XRF: ${lot.testedPurity}%" : ""}',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Weight & Pieces metrics
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${lot.totalPieces} Ornaments',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.bgDark),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${lot.totalGrossWeight.toStringAsFixed(3)} g',
                    style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.darkGold, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(width: 16),

              // Quick Action 1: Direct 1-Click Print Labels Button
              ElevatedButton.icon(
                icon: const Icon(Icons.print, size: 16),
                label: const Text('Print Labels', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: lot.status == 'LABEL_PRINTED' ? Colors.blueGrey.shade600 : Colors.green.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                onPressed: () async {
                  final items = await ref.read(lotItemRepoProvider).getItemsByLot(lot.id);
                  if (context.mounted) {
                    if (items.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('This lot has no items to print yet.')),
                      );
                      return;
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => LabelPreviewScreen(lot: lot, items: items),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(width: 8),

              // Quick Action 2: Quick Bill Button
              OutlinedButton.icon(
                icon: const Icon(Icons.receipt_long, size: 14),
                label: const Text('Bill', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.bgDark,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => PartyBillingScreen(initialCustomerId: lot.customerId),
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),

              // Quick Action 3: Open Lot Arrow Button
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.bgDark),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
