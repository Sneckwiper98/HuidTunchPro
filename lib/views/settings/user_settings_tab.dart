import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_settings_model.dart';
import '../../core/printer/label_format.dart';
import '../../repositories/providers.dart';

class UserSettingsTab extends ConsumerStatefulWidget {
  const UserSettingsTab({super.key});

  @override
  ConsumerState<UserSettingsTab> createState() => _UserSettingsTabState();
}

class _UserSettingsTabState extends ConsumerState<UserSettingsTab> {
  final _formKey = GlobalKey<FormState>();

  // Center Details
  late final TextEditingController _centerNameController;
  late final TextEditingController _ahcCodeController;
  late final TextEditingController _gstinController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;

  // Tally Accounting
  bool _tallyEnabled = true;
  late final TextEditingController _tallyHostController;
  late final TextEditingController _tallyPortController;
  late final TextEditingController _salesLedgerController;
  late final TextEditingController _testingLedgerController;
  late final TextEditingController _cgstLedgerController;
  late final TextEditingController _sgstLedgerController;

  // Pricing & Hardware
  late final TextEditingController _hallmarkRateController;
  late final TextEditingController _gstPercentController;
  late final TextEditingController _defaultPrinterController;
  JewelryLabelPreset _selectedPreset = JewelryLabelPreset.standard50x12;
  LabelCodeType _defaultCodeType = LabelCodeType.barcode;

  bool _isSaving = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final settingsAsync = ref.watch(userSettingsProvider);
      settingsAsync.whenData((settings) {
        _centerNameController = TextEditingController(text: settings.centerName);
        _ahcCodeController = TextEditingController(text: settings.ahcCode);
        _gstinController = TextEditingController(text: settings.gstin);
        _phoneController = TextEditingController(text: settings.phone);
        _emailController = TextEditingController(text: settings.email);
        _addressController = TextEditingController(text: settings.address);

        _tallyEnabled = settings.tallyEnabled;
        _tallyHostController = TextEditingController(text: settings.tallyHost);
        _tallyPortController = TextEditingController(text: settings.tallyPort.toString());
        _salesLedgerController = TextEditingController(text: settings.tallySalesLedger);
        _testingLedgerController = TextEditingController(text: settings.tallyTestingLedger);
        _cgstLedgerController = TextEditingController(text: settings.tallyCgstLedger);
        _sgstLedgerController = TextEditingController(text: settings.tallySgstLedger);

        _hallmarkRateController = TextEditingController(text: settings.hallmarkRatePerPc.toStringAsFixed(2));
        _gstPercentController = TextEditingController(text: settings.gstPercentage.toStringAsFixed(1));
        _defaultPrinterController = TextEditingController(text: settings.defaultPrinterName);
        _selectedPreset = JewelryLabelPreset.fromDimensions(settings.labelWidthMm, settings.labelHeightMm);
        _defaultCodeType = LabelCodeType.fromString(settings.defaultCodeType);

        setState(() => _initialized = true);
      });
    }
  }

  @override
  void dispose() {
    if (_initialized) {
      _centerNameController.dispose();
      _ahcCodeController.dispose();
      _gstinController.dispose();
      _phoneController.dispose();
      _emailController.dispose();
      _addressController.dispose();
      _tallyHostController.dispose();
      _tallyPortController.dispose();
      _salesLedgerController.dispose();
      _testingLedgerController.dispose();
      _cgstLedgerController.dispose();
      _sgstLedgerController.dispose();
      _hallmarkRateController.dispose();
      _gstPercentController.dispose();
      _defaultPrinterController.dispose();
    }
    super.dispose();
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final updated = UserCenterSettings(
        centerName: _centerNameController.text.trim(),
        ahcCode: _ahcCodeController.text.trim(),
        gstin: _gstinController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        address: _addressController.text.trim(),
        tallyEnabled: _tallyEnabled,
        tallyHost: _tallyHostController.text.trim(),
        tallyPort: int.tryParse(_tallyPortController.text.trim()) ?? 9000,
        tallySalesLedger: _salesLedgerController.text.trim(),
        tallyTestingLedger: _testingLedgerController.text.trim(),
        tallyCgstLedger: _cgstLedgerController.text.trim(),
        tallySgstLedger: _sgstLedgerController.text.trim(),
        hallmarkRatePerPc: double.tryParse(_hallmarkRateController.text.trim()) ?? 45.0,
        gstPercentage: double.tryParse(_gstPercentController.text.trim()) ?? 18.0,
        defaultPrinterName: _defaultPrinterController.text.trim(),
        labelWidthMm: _selectedPreset.widthMm,
        labelHeightMm: _selectedPreset.heightMm,
        defaultCodeType: _defaultCodeType == LabelCodeType.qrCode ? 'QR_CODE' : 'BARCODE',
      );

      final repo = ref.read(settingsRepoProvider);
      await repo.saveUserSettings(updated);
      ref.invalidate(userSettingsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Center & Tally Settings Saved Successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving settings: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Center(child: CircularProgressIndicator());
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Section 1: Center Identity & BIS License
          _buildCard(
            title: 'HUID & Tunch Center Profile',
            subtitle: 'Official registration details printed on bills and delivery vouchers',
            icon: Icons.storefront,
            child: Column(
              children: [
                TextFormField(
                  controller: _centerNameController,
                  decoration: const InputDecoration(
                    labelText: 'Center / Firm Trade Name *',
                    prefixIcon: Icon(Icons.business),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _ahcCodeController,
                        decoration: const InputDecoration(
                          labelText: 'BIS AHC Recognition Code *',
                          hintText: 'e.g. AHC-MH-2024-0091',
                          prefixIcon: Icon(Icons.verified),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _gstinController,
                        decoration: const InputDecoration(
                          labelText: 'GSTIN Number',
                          hintText: '27AAAAA0000A1Z5',
                          prefixIcon: Icon(Icons.receipt_long),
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
                        controller: _phoneController,
                        decoration: const InputDecoration(
                          labelText: 'Center Contact Number',
                          prefixIcon: Icon(Icons.phone),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'Center Email Address',
                          prefixIcon: Icon(Icons.email),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(
                    labelText: 'Complete Address of Center',
                    prefixIcon: Icon(Icons.location_on),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Section 2: Tally Prime Accounting Integration
          _buildCard(
            title: 'Tally Prime Accounting Configuration',
            subtitle: 'Auto-sync job work invoices directly into Tally Prime via XML/ODBC interface',
            icon: Icons.account_balance_wallet,
            headerTrailing: Switch(
              value: _tallyEnabled,
              activeThumbColor: AppColors.darkGold,
              onChanged: (val) => setState(() => _tallyEnabled = val),
            ),
            child: Column(
              children: [
                if (!_tallyEnabled)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.amber),
                        SizedBox(width: 8),
                        Text('Tally Prime export is currently disabled. Toggle switch to enable.'),
                      ],
                    ),
                  )
                else ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _tallyHostController,
                          decoration: const InputDecoration(
                            labelText: 'Tally Host / IP',
                            hintText: 'localhost',
                            prefixIcon: Icon(Icons.dns),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _tallyPortController,
                          decoration: const InputDecoration(
                            labelText: 'Tally ODBC Port',
                            hintText: '9000',
                            prefixIcon: Icon(Icons.lan),
                          ),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _salesLedgerController,
                          decoration: const InputDecoration(
                            labelText: 'Hallmarking Income Ledger in Tally',
                            hintText: 'Hallmarking Income',
                            prefixIcon: Icon(Icons.book),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _testingLedgerController,
                          decoration: const InputDecoration(
                            labelText: 'XRF Testing Charges Ledger',
                            hintText: 'Tunch Testing Charges',
                            prefixIcon: Icon(Icons.biotech),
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
                          controller: _cgstLedgerController,
                          decoration: const InputDecoration(
                            labelText: 'Tally Output CGST Ledger',
                            hintText: 'Output CGST 9%',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _sgstLedgerController,
                          decoration: const InputDecoration(
                            labelText: 'Tally Output SGST Ledger',
                            hintText: 'Output SGST 9%',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Section 3: Billing Rates & Hardware Default
          _buildCard(
            title: 'Billing Rates & Thermal Label Settings',
            subtitle: 'Standard hallmark rates, default label size preset and barcode/QR format',
            icon: Icons.print,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _hallmarkRateController,
                        decoration: const InputDecoration(
                          labelText: 'Hallmarking Rate (₹ / Piece) *',
                          hintText: '45.00',
                          prefixIcon: Icon(Icons.currency_rupee),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _gstPercentController,
                        decoration: const InputDecoration(
                          labelText: 'Applicable GST (%)',
                          hintText: '18.0',
                          prefixIcon: Icon(Icons.percent),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _defaultPrinterController,
                        decoration: const InputDecoration(
                          labelText: 'Default Thermal Printer Name',
                          hintText: 'TSC TE244',
                          prefixIcon: Icon(Icons.print_outlined),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Label Preset Dropdown
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Default Jewelry Tag Size (4 Retail Formats):',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<JewelryLabelPreset>(
                            value: _selectedPreset,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.aspect_ratio),
                              border: OutlineInputBorder(),
                            ),
                            items: JewelryLabelPreset.presets.map((preset) => DropdownMenuItem(
                              value: preset,
                              child: Text(preset.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            )).toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _selectedPreset = val);
                            },
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _selectedPreset.description,
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    // Default Code Type: Barcode vs QR Code
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Default Code Encoding:',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              ChoiceChip(
                                avatar: Icon(Icons.barcode_reader, size: 16, color: _defaultCodeType == LabelCodeType.barcode ? Colors.white : Colors.black87),
                                label: const Text('1D Barcode'),
                                selected: _defaultCodeType == LabelCodeType.barcode,
                                selectedColor: AppColors.darkGold,
                                labelStyle: TextStyle(color: _defaultCodeType == LabelCodeType.barcode ? Colors.white : Colors.black87, fontWeight: FontWeight.bold),
                                onSelected: (sel) {
                                  if (sel) setState(() => _defaultCodeType = LabelCodeType.barcode);
                                },
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                avatar: Icon(Icons.qr_code_2, size: 16, color: _defaultCodeType == LabelCodeType.qrCode ? Colors.white : Colors.black87),
                                label: const Text('2D QR Code'),
                                selected: _defaultCodeType == LabelCodeType.qrCode,
                                selectedColor: Colors.blue.shade700,
                                labelStyle: TextStyle(color: _defaultCodeType == LabelCodeType.qrCode ? Colors.white : Colors.black87, fontWeight: FontWeight.bold),
                                onSelected: (sel) {
                                  if (sel) setState(() => _defaultCodeType = LabelCodeType.qrCode);
                                },
                              ),
                            ],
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

          // Save Button
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              icon: _isSaving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.save, size: 20),
              label: Text(
                _isSaving ? 'Saving Settings...' : 'SAVE CENTER & TALLY SETTINGS',
                style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.darkGold,
                foregroundColor: Colors.white,
              ),
              onPressed: _isSaving ? null : _saveSettings,
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
    Widget? headerTrailing,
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
                  color: AppColors.primaryGold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppColors.darkGold, size: 22),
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
              ?headerTrailing,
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
