import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_settings_model.dart';
import '../../repositories/providers.dart';

class DeveloperSettingsTab extends ConsumerStatefulWidget {
  const DeveloperSettingsTab({super.key});

  @override
  ConsumerState<DeveloperSettingsTab> createState() => _DeveloperSettingsTabState();
}

class _DeveloperSettingsTabState extends ConsumerState<DeveloperSettingsTab> {
  // Master PIN Security for iSecure Systems (Default: 9326)
  final _pinController = TextEditingController();
  bool _isUnlocked = false;
  String? _pinError;

  // Client Provisioning Form Controllers
  late final TextEditingController _licensedToController;
  late final TextEditingController _licenseKeyController;
  String _licenseType = 'LIFETIME';
  late final TextEditingController _expiryDateController;
  late final TextEditingController _hwidController;
  bool _isActivated = true;

  // Feature Flags
  bool _enableSilver = true;
  bool _enableXrf = true;
  bool _enableTally = true;
  bool _enableCloud = false;
  late final TextEditingController _customCloudUrlController;
  late final TextEditingController _customCloudKeyController;

  bool _initialized = false;
  bool _isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final devAsync = ref.watch(devSettingsProvider);
      devAsync.whenData((settings) {
        _licensedToController = TextEditingController(text: settings.licensedTo);
        _licenseKeyController = TextEditingController(text: settings.licenseKey);
        _licenseType = settings.licenseType;
        _expiryDateController = TextEditingController(text: settings.expiryDate);
        _hwidController = TextEditingController(text: settings.hardwareId);
        _isActivated = settings.isActivated;

        _enableSilver = settings.enableSilverModule;
        _enableXrf = settings.enableXrfTesting;
        _enableTally = settings.enableTallyIntegration;
        _enableCloud = settings.enableSupabaseCloud;
        _customCloudUrlController = TextEditingController(text: settings.customSupabaseUrl);
        _customCloudKeyController = TextEditingController(text: settings.customSupabaseAnonKey);

        setState(() => _initialized = true);
      });
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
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

  void _verifyPin() {
    // Master Developer PIN is 9326 (iSecure Systems developer PIN)
    if (_pinController.text.trim() == '9326' || _pinController.text.trim() == 'isecure') {
      setState(() {
        _isUnlocked = true;
        _pinError = null;
      });
    } else {
      setState(() {
        _pinError = 'Incorrect Developer PIN. Access restricted to iSecure Systems.';
      });
    }
  }

  Future<void> _saveDeveloperSettings() async {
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
            content: Text('Developer License & Reseller Config Saved!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving config: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _promptFactoryReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.red, size: 28),
            SizedBox(width: 10),
            Text('Factory Reset for New Client?'),
          ],
        ),
        content: const Text(
          'This will permanently delete all test Inward Lots, Lot Items, and Jeweller directory. '
          'License settings will remain active. Use this when deploying the software to a NEW HUID Center.\n\n'
          'Are you sure you want to proceed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm Factory Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final repo = ref.read(settingsRepoProvider);
        await repo.factoryResetDatabase();
        ref.invalidate(lotsListProvider);
        ref.invalidate(customersListProvider);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Database factory-reset completed! Software is 100% clean for handover.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Reset Error: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Center(child: CircularProgressIndicator());
    }

    // Lock Screen if not authenticated with Master Developer PIN
    if (!_isUnlocked) {
      return Center(
        child: Container(
          width: 440,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.bgDark,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.8), width: 1.5),
                ),
                child: const Icon(Icons.admin_panel_settings, color: Colors.cyanAccent, size: 30),
              ),
              const SizedBox(height: 16),
              const Text(
                'Developer & Reseller Console',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.bgDark),
              ),
              const SizedBox(height: 4),
              Text(
                'Proprietary deployment panel for ${AppBranding.ownerName}. Enter Master PIN to access client licensing and feature locks.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _pinController,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Master Developer PIN',
                  hintText: 'Enter 4-digit PIN',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                onSubmitted: (_) => _verifyPin(),
              ),
              if (_pinError != null) ...[
                const SizedBox(height: 8),
                Text(_pinError!, style: const TextStyle(color: Colors.red, fontSize: 11)),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.lock_open),
                  label: const Text('Unlock Developer Console', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.bgDark,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _verifyPin,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Default Master PIN: 9326 (From official contact)',
                style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
      );
    }

    // Unlocked Developer Panel
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        // Top Developer Status Banner
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.bgDark, Color(0xFF1E293B)],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.cyanAccent),
                ),
                child: ClipOval(
                  child: Image.asset(AppBranding.developerLogoPath, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'iSecure Systems • Center Provisioning Console',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    Text(
                      'Configure client licensing, feature entitlements, or deploy this software to another HUID Center.',
                      style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.lock, color: Colors.white70),
                tooltip: 'Lock Console',
                onPressed: () => setState(() => _isUnlocked = false),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Section 1: Client Center License Provisioning
        _buildSectionCard(
          title: 'Client Center Licensing & Activation',
          subtitle: 'Generate and lock licenses for the buyer center',
          icon: Icons.vpn_key,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _licensedToController,
                      decoration: const InputDecoration(
                        labelText: 'Licensed Center Name *',
                        hintText: 'e.g. Mahalakshmi Hallmarking Center',
                        prefixIcon: Icon(Icons.store),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 1,
                    child: DropdownButtonFormField<String>(
                      initialValue: _licenseType,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'License Tier',
                        prefixIcon: Icon(Icons.military_tech),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'LIFETIME', child: Text('Lifetime Enterprise')),
                        DropdownMenuItem(value: 'ANNUAL', child: Text('Annual Subscription (1 Year)')),
                        DropdownMenuItem(value: 'TRIAL', child: Text('30-Days Trial')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _licenseType = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _licenseKeyController,
                      decoration: const InputDecoration(
                        labelText: 'Generated License Key *',
                        hintText: 'IS-HUID-2026-XXXX-LIFETIME',
                        prefixIcon: Icon(Icons.key),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      controller: _expiryDateController,
                      decoration: const InputDecoration(
                        labelText: 'License Expiry Date',
                        hintText: 'YYYY-MM-DD',
                        prefixIcon: Icon(Icons.event),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _hwidController,
                      decoration: const InputDecoration(
                        labelText: 'Machine Hardware ID Lock (HWID)',
                        prefixIcon: Icon(Icons.computer),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Row(
                    children: [
                      const Text('License Activated: ', style: TextStyle(fontWeight: FontWeight.bold)),
                      Switch(
                        value: _isActivated,
                        activeThumbColor: Colors.green,
                        onChanged: (val) => setState(() => _isActivated = val),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Section 2: Feature Toggles (Sell Different Tiers to Clients)
        _buildSectionCard(
          title: 'Feature Entitlement Locks (Feature Flags)',
          subtitle: 'Enable or disable specific modules based on client plan/quotation',
          icon: Icons.tune,
          child: Column(
            children: [
              _buildFeatureSwitch(
                title: 'Silver Hallmarking Module',
                subtitle: 'Allows receiving, testing, and tag printing for Silver (925/999) ornaments',
                value: _enableSilver,
                onChanged: (v) => setState(() => _enableSilver = v),
              ),
              const Divider(height: 16),
              _buildFeatureSwitch(
                title: 'Tunch / XRF Assaying Lab Module',
                subtitle: 'Enables purity testing records, XRF % logging, and assay voucher generation',
                value: _enableXrf,
                onChanged: (v) => setState(() => _enableXrf = v),
              ),
              const Divider(height: 16),
              _buildFeatureSwitch(
                title: 'Tally Prime Auto-Sync Integration',
                subtitle: 'Enables automatic posting of sales & testing bills into client Tally Prime',
                value: _enableTally,
                onChanged: (v) => setState(() => _enableTally = v),
              ),
              const Divider(height: 16),
              _buildFeatureSwitch(
                title: 'Multi-Terminal Cloud Supabase Sync',
                subtitle: 'Allows client to connect multiple counters (Reception PC, Laser Room PC, Mobile App)',
                value: _enableCloud,
                onChanged: (v) => setState(() => _enableCloud = v),
              ),
              if (_enableCloud) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _customCloudUrlController,
                  decoration: const InputDecoration(
                    labelText: 'Client Dedicated Supabase Project URL',
                    hintText: 'https://clienthuidcenter.supabase.co',
                    prefixIcon: Icon(Icons.cloud_queue),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _customCloudKeyController,
                  decoration: const InputDecoration(
                    labelText: 'Client Anon Public Key',
                    prefixIcon: Icon(Icons.vpn_key),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Section 3: New Deployment & Factory Reset
        _buildSectionCard(
          title: 'New Client Handover & Maintenance Actions',
          subtitle: 'Wipe all test vouchers before shipping software to a new client center',
          icon: Icons.cleaning_services,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Factory Reset Database:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(
                      'Wipes all test lots, ornaments, and customer data. Keeps license and settings clean.',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.delete_forever),
                label: const Text('Factory Reset for New Client'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                ),
                onPressed: _promptFactoryReset,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Save Developer Settings Button
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            icon: _isSaving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.security, size: 20),
            label: Text(
              _isSaving ? 'Updating Licensing...' : 'SAVE & APPLY CLIENT PROVISIONING CONFIG',
              style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.bgDark,
              foregroundColor: Colors.cyanAccent,
            ),
            onPressed: _isSaving ? null : _saveDeveloperSettings,
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildFeatureSwitch({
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
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ],
          ),
        ),
        Switch(
          value: value,
          activeThumbColor: Colors.cyanAccent,
          activeTrackColor: AppColors.bgDark,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.bgDark,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.cyanAccent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.bgDark)),
                    Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
