enum LabelCodeType {
  barcode,
  qrCode;

  String get displayName {
    switch (this) {
      case LabelCodeType.barcode:
        return '1D Barcode (Code 128)';
      case LabelCodeType.qrCode:
        return '2D QR Code';
    }
  }

  static LabelCodeType fromString(String? val) {
    if (val != null && val.toUpperCase().contains('QR')) {
      return LabelCodeType.qrCode;
    }
    return LabelCodeType.barcode;
  }
}

class JewelryLabelPreset {
  final String id;
  final String name;
  final String shortLabel;
  final String description;
  final double widthMm;
  final double heightMm;
  final double gapMm;

  const JewelryLabelPreset({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.description,
    required this.widthMm,
    required this.heightMm,
    this.gapMm = 2.0,
  });

  /// 1. Standard 50mm x 12mm (Most popular in India & BIS Hallmarking)
  static const JewelryLabelPreset standard50x12 = JewelryLabelPreset(
    id: '50x12',
    name: '50 x 12 mm (Standard Dumbbell)',
    shortLabel: '50x12mm Standard',
    description: 'Most popular retail tag for rings, earrings, pendants & lightweight chains',
    widthMm: 50.0,
    heightMm: 12.0,
  );

  /// 2. Large 60mm x 14mm (For heavy jewelry / more text room)
  static const JewelryLabelPreset large60x14 = JewelryLabelPreset(
    id: '60x14',
    name: '60 x 14 mm (Large Butterfly)',
    shortLabel: '60x14mm Large',
    description: 'Best for heavy ornaments, bridal necklaces, mangalsutra & broad items',
    widthMm: 60.0,
    heightMm: 14.0,
  );

  /// 3. Micro 40mm x 10mm (For delicate items like nose pins, studs, small rings)
  static const JewelryLabelPreset micro40x10 = JewelryLabelPreset(
    id: '40x10',
    name: '40 x 10 mm (Micro / Slim Tag)',
    shortLabel: '40x10mm Micro',
    description: 'Compact tag for delicate rings, nose pins, baby jewelry & small studs',
    widthMm: 40.0,
    heightMm: 10.0,
  );

  /// 4. Long Tail 75mm x 10mm (For bangles, bracelets, kadas)
  static const JewelryLabelPreset longTail75x10 = JewelryLabelPreset(
    id: '75x10',
    name: '75 x 10 mm (Long Tail Wrap)',
    shortLabel: '75x10mm Long Tail',
    description: 'Extended tail design for bangles, bracelets, kadas & thick chains',
    widthMm: 75.0,
    heightMm: 10.0,
  );

  static const List<JewelryLabelPreset> presets = [
    standard50x12,
    large60x14,
    micro40x10,
    longTail75x10,
  ];

  static JewelryLabelPreset fromDimensions(double width, double height) {
    for (final p in presets) {
      if ((p.widthMm - width).abs() < 1.0 && (p.heightMm - height).abs() < 1.0) {
        return p;
      }
    }
    return standard50x12;
  }

  static JewelryLabelPreset fromId(String id) {
    return presets.firstWhere((p) => p.id == id, orElse: () => standard50x12);
  }

  /// Extracts the pure ornament/item name (e.g. Ring, Chain, Gold Ornaments)
  /// and strips any tag identifier or parenthetical suffix like "(PATEL 1)" or "(TAG-12)".
  static String cleanOrnamentName(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'ORNAMENT';
    var cleaned = raw.trim();

    // If string contains parentheses e.g. "Gold Ornaments (PATEL 1)", extract the item name
    final parenIdx = cleaned.indexOf('(');
    if (parenIdx != -1) {
      final beforeParen = cleaned.substring(0, parenIdx).trim();
      if (beforeParen.isNotEmpty) {
        cleaned = beforeParen;
      }
    }

    return cleaned.isNotEmpty ? cleaned : raw.trim();
  }
}
