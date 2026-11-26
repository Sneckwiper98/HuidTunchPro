import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_settings_model.dart';
import '../../repositories/providers.dart';
import '../lots/lot_list_screen.dart';
import '../auth/login_screen.dart';
import '../users/user_management_screen.dart';
import '../common/branding_footer.dart';

class DeveloperDashboardScreen extends ConsumerStatefulWidget {
  const DeveloperDashboardScreen({super.key});

  @override
  ConsumerState<DeveloperDashboardScreen> createState() => _DeveloperDashboardScreenState();
}

class _DeveloperDashboardScreenState extends ConsumerState<DeveloperDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Controllers
  late TextEditingController _licensedToController;
  late TextEditingController _licenseKeyController;
  late TextEditingController _expiryDateController;
  late TextEditingController _hwidController;
  late TextEditingController _customCloudUrlController;
  late TextEditingController _customCloudKeyController;

  String _licenseType = 'LIFETIME';
  bool _isActivated = true;
  bool _enableSilver = true;
  bool _enableXrf = true;
  bool _enableTally = true;
  bool _enableCloud = false;

  bool _initialized = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final devAsync = ref.watch(devSettingsProvider);
      devAsync.whenData((settings) {
        _licensedToController = TextEditingController(text: settings.licensedTo);
        _licenseKeyController = TextEditingController(text: settings.licenseKey);
        _expiryDateController = TextEditingController(text: settings.expiryDate);
        _hwidController = TextEditingController(text: settings.hardwareId);
        _customCloudUrlController = TextEditingController(text: settings.customSupabaseUrl);
        _customCloudKeyController = TextEditingController(text: settings.customSupabaseAnonKey);

        _licenseType = settings.licenseType;
        _isActivated = settings.isActivated;
        _enableSilver = settings.enableSilverModule;
        _enableXrf = settings.enableXrfTesting;
        _enableTally = settings.enableTallyIntegration;
        _enableCloud = settings.enableSupabaseCloud;

        setState(() => _initialized = true);
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    if (_initialized) {
      _licensedToController.dispose();
      _licenseKeyController.dispose();
      _expiryDateController.dispose();
      _hwidController.dispose();
      _customCloudUrlController.dispose();
      _customCloudKeyController.dispose();
    }
    super.dispose();
  }

  String _generateRandomLicenseKey() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    String block() => List.generate(4, (_) => chars[random.nextInt(chars.length)]).join();
    final year = DateTime.now().year;
    return 'IS-$year-${block()}-${block()}-LIFETIME';
  }

  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);
    try {
      final updated = DeveloperLicenseSettings(
        licensedTo: _licensedToController.text.trim(),
        licenseKey: _licenseKeyController.text.trim(),
        licenseType: _licenseType,
        expiryDate: _expiryDateController.text.trim(),
        isActivated: _isActivated,
        hardwareId: _hwidController.text.trim(),
        enableSilverModule: _enableSilver,
        enableXrfTesting: _enableXrf,
        enableTallyIntegration: _enableTally,
        enableSupabaseCloud: _enableCloud,
        customSupabaseUrl: _customCloudUrlController.text.trim(),
        customSupabaseAnonKey: _customCloudKeyController.text.trim(),
      );

      final repo = ref.read(settingsRepoProvider);
      await repo.saveDeveloperSettings(updated);
      ref.invalidate(devSettingsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Client License & Entitlement Configuration Saved!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _factoryReset() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.red),
            SizedBox(width: 10),
            Text('Factory Reset for New Client Handover?'),
          ],
        ),
        content: const Text(
          'This will permanently wipe all test Inward Lots, Lot Items, Invoices, and Customers. '
          'Client License and Developer credentials will remain intact.\n\n'
          'Use this right before delivering the software to a new HUID center.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm Factory Reset'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await ref.read(settingsRepoProvider).factoryResetDatabase();
      ref.invalidate(lotsListProvider);
      ref.invalidate(customersListProvider);
      ref.invalidate(invoicesListProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Database reset completed! Ready for new client deployment.'), backgroundColor: Colors.green),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final lotsAsync = ref.watch(lotsListProvider);
    final usersAsync = ref.watch(usersListProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A), // Dark developer console theme
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.cyanAccent, width: 1.5),
              ),
              child: ClipOval(
                child: Image.asset(AppBranding.developerLogoPath, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'DEVELOPER MASTER DASHBOARD',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 0.8, color: Colors.white),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.cyan.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.cyanAccent, width: 0.8),
                      ),
                      child: const Text(
                        'SUPER ADMIN',
                        style: TextStyle(color: Colors.cyanAccent, fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                Text(
                  '${AppBranding.ownerName} • Multi-Center Reselling & License Provisioning',
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Switch to Client App View
          ElevatedButton.icon(
            icon: const Icon(Icons.storefront, size: 16),
            label: const Text('Open HUID Software (Center View)'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGold,
              foregroundColor: AppColors.bgDark,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const LotListScreen()),
              );
            },
          ),
          const SizedBox(width: 10),

          // Logout
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white70),
            tooltip: 'Logout Developer',
            onPressed: () {
              ref.read(authProvider.notifier).logout();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
            },
          ),
          const SizedBox(width: 12),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.cyanAccent,
          indicatorWeight: 3,
          labelColor: Colors.cyanAccent,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(icon: Icon(Icons.vpn_key), text: 'Licensing & Client Activation'),
            Tab(icon: Icon(Icons.tune), text: 'Feature Entitlements'),
            Tab(icon: Icon(Icons.manage_accounts), text: 'Staff Users & Maintenance'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Top KPI Metric Ribbon
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            color: const Color(0xFF1E293B),
            child: Row(
              children: [
                _metricCard(
                  'Client Center',
                  _licensedToController.text,
                  'Active Client',
                  Icons.store,
                  Colors.amber,
                ),
                const SizedBox(width: 14),
                _metricCard(
                  'License Status',
                  _isActivated ? 'ACTIVATED' : 'SUSPENDED',
                  'Tier: $_licenseType',
                  Icons.verified,
                  _isActivated ? Colors.greenAccent : Colors.redAccent,
                ),
                const SizedBox(width: 14),
                _metricCard(
                  'Total Inward Batches',
                  lotsAsync.valueOrNull?.length.toString() ?? '0',
                  'Lots Processed',
                  Icons.folder_shared,
                  Colors.blueAccent,
                ),
                const SizedBox(width: 14),
                _metricCard(
                  'Total Staff Users',
                  usersAsync.valueOrNull?.length.toString() ?? '3',
                  'Accounts Created',
                  Icons.group,
                  Colors.purpleAccent,
                ),
              ],
            ),
          ),

          // TabBar Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Licensing & Client Activation
                _buildLicensingTab(),

                // Tab 2: Feature Entitlements
                _buildFeaturesTab(),

                // Tab 3: Staff Users & Maintenance
                _buildMaintenanceTab(),
              ],
            ),
          ),

          const BrandingFooter(),
        ],
      ),
    );
  }

  Widget _metricCard(String title, String value, String sub, IconData icon, Color accent) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: accent.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: accent, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 10, color: Colors.white60)),
                  Text(
                    value,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: accent),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(sub, style: const TextStyle(fontSize: 10, color: Colors.white38)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLicensingTab() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _sectionBox(
          title: 'Client Center License Provisioning',
          subtitle: 'Generate and lock licenses for the buyer center',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _darkTextField(
                      controller: _licensedToController,
                      label: 'Client Center Name (Licensed Entity) *',
                      hint: 'e.g. Mahalakshmi Hallmarking Center',
                      icon: Icons.store,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      value: _licenseType,
                      dropdownColor: const Color(0xFF1E293B),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'License Tier',
                        labelStyle: TextStyle(color: Colors.white70),
                        prefixIcon: Icon(Icons.military_tech, color: Colors.cyanAccent),
                        enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                        focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.cyanAccent)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'LIFETIME', child: Text('Lifetime Enterprise (Permanent)')),
                        DropdownMenuItem(value: 'ANNUAL', child: Text('Annual Subscription (1 Year)')),
                        DropdownMenuItem(value: 'TRIAL', child: Text('30-Days Trial Evaluation')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _licenseType = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _darkTextField(
                      controller: _licenseKeyController,
                      label: 'Unique License Key *',
                      hint: 'IS-2026-XXXX-XXXX-LIFETIME',
                      icon: Icons.key,
                      suffixWidget: IconButton(
                        icon: const Icon(Icons.refresh, color: Colors.cyanAccent),
                        tooltip: 'Generate New Key',
                        onPressed: () {
                          setState(() {
                            _licenseKeyController.text = _generateRandomLicenseKey();
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 2,
                    child: _darkTextField(
                      controller: _expiryDateController,
                      label: 'License Expiry Date',
                      hint: 'YYYY-MM-DD (e.g. 2099-12-31)',
                      icon: Icons.event,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _darkTextField(
                      controller: _hwidController,
                      label: 'Machine Hardware Lock (HWID)',
                      hint: 'HWID-WIN-9326-SECURE',
                      icon: Icons.computer,
                    ),
                  ),
                  const SizedBox(width: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _isActivated ? Colors.greenAccent : Colors.redAccent),
                    ),
                    child: Row(
                      children: [
                        Text(
                          _isActivated ? 'License ACTIVE' : 'License SUSPENDED',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _isActivated ? Colors.greenAccent : Colors.redAccent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Switch(
                          value: _isActivated,
                          activeThumbColor: Colors.greenAccent,
                          onChanged: (val) => setState(() => _isActivated = val),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _saveButton(),
      ],
    );
  }

  Widget _buildFeaturesTab() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _sectionBox(
          title: 'Client Feature Entitlement Locks (Feature Flags)',
          subtitle: 'Enable or disable specific modules based on client plan/quotation',
          child: Column(
            children: [
              _featureSwitch(
                title: 'Silver Hallmarking Module',
                subtitle: 'Allows receiving, testing, and tag printing for Silver (925/999) ornaments',
                value: _enableSilver,
                onChanged: (v) => setState(() => _enableSilver = v),
              ),
              const Divider(color: Colors.white12, height: 24),
              _featureSwitch(
                title: 'Tunch / XRF Assaying Lab Module',
                subtitle: 'Enables purity testing records, XRF % logging, and assay voucher generation',
                value: _enableXrf,
                onChanged: (v) => setState(() => _enableXrf = v),
              ),
              const Divider(color: Colors.white12, height: 24),
              _featureSwitch(
                title: 'Tally Prime Auto-Sync Integration',
                subtitle: 'Enables automatic XML posting of sales bills & testing fees into Tally Prime',
                value: _enableTally,
                onChanged: (v) => setState(() => _enableTally = v),
              ),
              const Divider(color: Colors.white12, height: 24),
              _featureSwitch(
                title: 'Multi-Terminal Cloud Supabase Sync',
                subtitle: 'Enables multi-counter network sync (Reception, Laser room, Android app)',
                value: _enableCloud,
                onChanged: (v) => setState(() => _enableCloud = v),
              ),
              if (_enableCloud) ...[
                const SizedBox(height: 16),
                _darkTextField(
                  controller: _customCloudUrlController,
                  label: 'Client Dedicated Supabase Project URL',
                  hint: 'https://client-center.supabase.co',
                  icon: Icons.cloud_queue,
                ),
                const SizedBox(height: 12),
                _darkTextField(
                  controller: _customCloudKeyController,
                  label: 'Client Supabase Anon Public Key',
                  hint: 'eyJhbGciOi...',
                  icon: Icons.vpn_key,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        _saveButton(),
      ],
    );
  }

  Widget _buildMaintenanceTab() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        // User Management Quick Access
        _sectionBox(
          title: 'Staff Accounts & Access Control',
          subtitle: 'Create and configure staff accounts for this center',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Center Staff & Admin Accounts', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15)),
                  SizedBox(height: 4),
                  Text('Create operators, billing clerks, or manager accounts with role-based permissions.', style: TextStyle(color: Colors.white60, fontSize: 12)),
                ],
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.people),
                label: const Text('Manage & Create Users'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGold,
                  foregroundColor: AppColors.bgDark,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const UserManagementScreen()),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Factory Reset & Handover Box
        _sectionBox(
          title: 'Client Handover & Database Maintenance',
          subtitle: 'Actions for handing over software to a new center',
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Factory Reset Database (New Client Handover)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    SizedBox(height: 4),
                    Text(
                      'Deletes all test lots, voucher history, and demo jeweller parties. Keeps licensing intact.',
                      style: TextStyle(fontSize: 12, color: Colors.white60),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.delete_forever),
                label: const Text('Factory Reset Database'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                ),
                onPressed: _factoryReset,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Developer Contact Info
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.headset_mic, color: Colors.cyanAccent, size: 36),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${AppBranding.ownerName} Developer Support',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Direct Developer Helpline: ${AppBranding.contactNumber}  |  Email: ${AppBranding.email}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionBox({required String title, required String subtitle, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.white60)),
          const SizedBox(height: 16),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _featureSwitch({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white)),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.white60)),
            ],
          ),
        ),
        Switch(
          value: value,
          activeThumbColor: Colors.cyanAccent,
          activeTrackColor: const Color(0xFF0F172A),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _darkTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffixWidget,
  }) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white30),
        prefixIcon: Icon(icon, color: Colors.cyanAccent),
        suffixIcon: suffixWidget,
        enabledBorder: const OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
        focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Colors.cyanAccent)),
        filled: true,
        fillColor: const Color(0xFF0F172A),
      ),
    );
  }

  Widget _saveButton() {
    return SizedBox(
      height: 48,
      child: ElevatedButton.icon(
        icon: _isSaving
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
            : const Icon(Icons.save),
        label: Text(
          _isSaving ? 'Applying Changes...' : 'SAVE & APPLY LICENSING CONFIGURATION',
          style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.cyanAccent,
          foregroundColor: const Color(0xFF0F172A),
        ),
        onPressed: _isSaving ? null : _saveSettings,
      ),
    );
  }
}
