class UserCenterSettings {
  final String centerName;
  final String ahcCode; // BIS Assaying & Hallmarking Centre Recognition Code
  final String gstin;
  final String phone;
  final String email;
  final String address;
  
  // Tally Prime Accounting Config
  final bool tallyEnabled;
  final String tallyHost; // e.g. localhost
  final int tallyPort; // e.g. 9000
  final String tallySalesLedger; // e.g. 'Hallmarking Charges'
  final String tallyTestingLedger; // e.g. 'XRF Testing Income'
  final String tallyCgstLedger; // e.g. 'Output CGST'
  final String tallySgstLedger; // e.g. 'Output SGST'
  
  // Job Work Rates & Printer
  final double hallmarkRatePerPc; // e.g. 45.0
  final double gstPercentage; // e.g. 18.0
  final String defaultPrinterName; // e.g. 'TSC TE244'
  final double labelWidthMm;
  final double labelHeightMm;
  final String defaultCodeType; // 'BARCODE' or 'QR_CODE'

  UserCenterSettings({
    this.centerName = 'Shree Ram Gold & Silver HUID Center',
    this.ahcCode = 'AHC-MH-2024-0091',
    this.gstin = '27AAAAA0000A1Z5',
    this.phone = '9876543210',
    this.email = 'center@huidcenter.com',
    this.address = 'Shop No. 12, Gold Souk, Zaveri Bazaar, Mumbai',
    this.tallyEnabled = true,
    this.tallyHost = 'localhost',
    this.tallyPort = 9000,
    this.tallySalesLedger = 'Hallmarking Income',
    this.tallyTestingLedger = 'Tunch Testing Charges',
    this.tallyCgstLedger = 'Output CGST 9%',
    this.tallySgstLedger = 'Output SGST 9%',
    this.hallmarkRatePerPc = 45.0,
    this.gstPercentage = 18.0,
    this.defaultPrinterName = 'TSC TE244',
    this.labelWidthMm = 50.0,
    this.labelHeightMm = 12.0,
    this.defaultCodeType = 'BARCODE',
  });

  factory UserCenterSettings.fromJson(Map<String, dynamic> json) {
    return UserCenterSettings(
      centerName: json['center_name'] as String? ?? 'Shree Ram Gold & Silver HUID Center',
      ahcCode: json['ahc_code'] as String? ?? 'AHC-MH-2024-0091',
      gstin: json['gstin'] as String? ?? '27AAAAA0000A1Z5',
      phone: json['phone'] as String? ?? '9876543210',
      email: json['email'] as String? ?? 'center@huidcenter.com',
      address: json['address'] as String? ?? 'Shop No. 12, Gold Souk, Zaveri Bazaar, Mumbai',
      tallyEnabled: json['tally_enabled'] == 1 || json['tally_enabled'] == true,
      tallyHost: json['tally_host'] as String? ?? 'localhost',
      tallyPort: (json['tally_port'] as num?)?.toInt() ?? 9000,
      tallySalesLedger: json['tally_sales_ledger'] as String? ?? 'Hallmarking Income',
      tallyTestingLedger: json['tally_testing_ledger'] as String? ?? 'Tunch Testing Charges',
      tallyCgstLedger: json['tally_cgst_ledger'] as String? ?? 'Output CGST 9%',
      tallySgstLedger: json['tally_sgst_ledger'] as String? ?? 'Output SGST 9%',
      hallmarkRatePerPc: (json['hallmark_rate'] as num?)?.toDouble() ?? 45.0,
      gstPercentage: (json['gst_percentage'] as num?)?.toDouble() ?? 18.0,
      defaultPrinterName: json['default_printer'] as String? ?? 'TSC TE244',
      labelWidthMm: (json['label_width'] as num?)?.toDouble() ?? 50.0,
      labelHeightMm: (json['label_height'] as num?)?.toDouble() ?? 12.0,
      defaultCodeType: json['default_code_type'] as String? ?? 'BARCODE',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'center_name': centerName,
      'ahc_code': ahcCode,
      'gstin': gstin,
      'phone': phone,
      'email': email,
      'address': address,
      'tally_enabled': tallyEnabled ? 1 : 0,
      'tally_host': tallyHost,
      'tally_port': tallyPort,
      'tally_sales_ledger': tallySalesLedger,
      'tally_testing_ledger': tallyTestingLedger,
      'tally_cgst_ledger': tallyCgstLedger,
      'tally_sgst_ledger': tallySgstLedger,
      'hallmark_rate': hallmarkRatePerPc,
      'gst_percentage': gstPercentage,
      'default_printer': defaultPrinterName,
      'label_width': labelWidthMm,
      'label_height': labelHeightMm,
      'default_code_type': defaultCodeType,
    };
  }
}

class DeveloperLicenseSettings {
  final String licensedTo; // Name of the client center
  final String licenseKey; // e.g. 'IS-HUID-2026-9981-LIFETIME'
  final String licenseType; // 'LIFETIME', 'ANNUAL', 'TRIAL'
  final String expiryDate; // e.g. '2099-12-31'
  final bool isActivated;
  final String hardwareId; // Machine HWID lock
  
  // Feature flags controlled by Developer
  final bool enableSilverModule;
  final bool enableXrfTesting;
  final bool enableTallyIntegration;
  final bool enableSupabaseCloud;
  final String customSupabaseUrl;
  final String customSupabaseAnonKey;

  DeveloperLicenseSettings({
    this.licensedTo = 'Authorized Center Demo',
    this.licenseKey = 'IS-PRO-2026-LIFETIME-MASTER',
    this.licenseType = 'LIFETIME',
    this.expiryDate = '2099-12-31',
    this.isActivated = true,
    this.hardwareId = 'HWID-WIN-9326-SECURE',
    this.enableSilverModule = true,
    this.enableXrfTesting = true,
    this.enableTallyIntegration = true,
    this.enableSupabaseCloud = false,
    this.customSupabaseUrl = '',
    this.customSupabaseAnonKey = '',
  });

  factory DeveloperLicenseSettings.fromJson(Map<String, dynamic> json) {
    return DeveloperLicenseSettings(
      licensedTo: json['licensed_to'] as String? ?? 'Authorized Center Demo',
      licenseKey: json['license_key'] as String? ?? 'IS-PRO-2026-LIFETIME-MASTER',
      licenseType: json['license_type'] as String? ?? 'LIFETIME',
      expiryDate: json['expiry_date'] as String? ?? '2099-12-31',
      isActivated: json['is_activated'] == 1 || json['is_activated'] == true,
      hardwareId: json['hardware_id'] as String? ?? 'HWID-WIN-9326-SECURE',
      enableSilverModule: json['enable_silver'] == 1 || json['enable_silver'] == true,
      enableXrfTesting: json['enable_xrf'] == 1 || json['enable_xrf'] == true,
      enableTallyIntegration: json['enable_tally'] == 1 || json['enable_tally'] == true,
      enableSupabaseCloud: json['enable_cloud'] == 1 || json['enable_cloud'] == true,
      customSupabaseUrl: json['custom_supabase_url'] as String? ?? '',
      customSupabaseAnonKey: json['custom_supabase_key'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'licensed_to': licensedTo,
      'license_key': licenseKey,
      'license_type': licenseType,
      'expiry_date': expiryDate,
      'is_activated': isActivated ? 1 : 0,
      'hardware_id': hardwareId,
      'enable_silver': enableSilverModule ? 1 : 0,
      'enable_xrf': enableXrfTesting ? 1 : 0,
      'enable_tally': enableTallyIntegration ? 1 : 0,
      'enable_cloud': enableSupabaseCloud ? 1 : 0,
      'custom_supabase_url': customSupabaseUrl,
      'custom_supabase_key': customSupabaseAnonKey,
    };
  }
}
