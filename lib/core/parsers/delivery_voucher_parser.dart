import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../services/windows_ocr_service.dart';

class VoucherParsedItem {
  final int sNo;
  final String itemName;
  final int quantity;
  final String huid;
  final String tagId;
  final double weight;

  VoucherParsedItem({
    required this.sNo,
    required this.itemName,
    required this.quantity,
    required this.huid,
    required this.tagId,
    required this.weight,
  });
}

class DeliveryVoucherParsedData {
  final String jewelerName;
  final String ahcName; // BIS Hallmarking Centre Name
  final String deliveryVoucherNo;
  final String materialCategory; // 'GOLD' or 'SILVER'
  final String dateTimeVoucher;
  final List<VoucherParsedItem> items;
  final double totalCalculatedWeight;

  DeliveryVoucherParsedData({
    required this.jewelerName,
    this.ahcName = '',
    required this.deliveryVoucherNo,
    required this.materialCategory,
    required this.dateTimeVoucher,
    required this.items,
    required this.totalCalculatedWeight,
  });
}

class DeliveryVoucherParser {
  /// Parses a BIS Hallmarking Delivery Voucher PDF from File.
  /// Uses Syncfusion font-text extraction first; if the PDF is scanned or vector curves,
  /// it automatically falls back to Windows Native Offline OCR.
  static Future<DeliveryVoucherParsedData> parsePdfFile(File file) async {
    final bytes = await file.readAsBytes();

    // 1. Try standard text extraction
    DeliveryVoucherParsedData parsed = await parsePdfBytes(bytes);

    // 2. If no items found (e.g. vector curves / scanned PDF without embedded fonts),
    // fallback to Windows Native Offline WinRT OCR
    if (parsed.items.isEmpty && Platform.isWindows) {
      debugPrint('[DeliveryVoucherParser] Standard text empty, running Windows WinRT OCR on ${file.path}...');
      final ocrText = await WindowsOcrService.extractTextFromPdf(file.path);
      if (ocrText.isNotEmpty) {
        debugPrint('[DeliveryVoucherParser] OCR text extracted (${ocrText.length} chars). Parsing...');
        final ocrParsed = parsePlainText(ocrText);
        if (ocrParsed.items.isNotEmpty) {
          return ocrParsed;
        }
      }
    }

    return parsed;
  }

  static Future<DeliveryVoucherParsedData> parsePdfBytes(Uint8List bytes) async {
    try {
      final PdfDocument document = PdfDocument(inputBytes: bytes);
      final String fullText = PdfTextExtractor(document).extractText();
      document.dispose();

      if (fullText.trim().isNotEmpty) {
        return parsePlainText(fullText);
      }
    } catch (e) {
      debugPrint('[DeliveryVoucherParser] Syncfusion extraction error: $e');
    }

    return DeliveryVoucherParsedData(
      jewelerName: '',
      deliveryVoucherNo: '',
      materialCategory: 'GOLD',
      dateTimeVoucher: '',
      items: [],
      totalCalculatedWeight: 0.0,
    );
  }

  /// Parses raw text (whether from PDF font glyphs or OCR output)
  static DeliveryVoucherParsedData parsePlainText(String text) {
    final lines = text.split(RegExp(r'[\r\n]+'));

    // 1. Extract Jeweler Name
    String jewelerName = '';
    final jewelerMatch = RegExp(
      r'JEWELER NAME\s*:\s*([^\n\r]+?)(?=\s*JEWELER ADDRESS|\s*DATE & TIME|\s*AHC|\s*JOB NO|$)',
      caseSensitive: false,
    ).firstMatch(text);

    if (jewelerMatch != null) {
      jewelerName = jewelerMatch.group(1)?.trim() ?? '';
      // Check next line in case company name wraps (e.g. "PATEL JEWELLERS PRIVATE \n LIMITED")
      final jIdx = lines.indexWhere((l) => l.toUpperCase().contains('JEWELER NAME'));
      if (jIdx != -1 && jIdx + 1 < lines.length) {
        final nextLine = lines[jIdx + 1].trim();
        if (nextLine.isNotEmpty &&
            !nextLine.contains(':') &&
            !nextLine.toUpperCase().contains('JEWELER') &&
            !nextLine.toUpperCase().contains('DATE') &&
            !nextLine.toUpperCase().contains('AHC') &&
            !nextLine.toUpperCase().contains('JOB NO') &&
            !nextLine.toUpperCase().contains('ACCEPTED')) {
          jewelerName = '$jewelerName $nextLine'.trim();
        }
      }
    } else {
      // Fallback: search for JEWELER NAME line
      for (int i = 0; i < lines.length; i++) {
        if (lines[i].toUpperCase().contains('JEWELER NAME')) {
          final afterColon = lines[i].split(':').last.trim();
          jewelerName = afterColon;
          if (i + 1 < lines.length && !lines[i + 1].contains(':')) {
            jewelerName += ' ${lines[i + 1].trim()}';
          }
          break;
        }
      }
    }
    if (jewelerName.isEmpty) jewelerName = 'UNKNOWN JEWELER';

    // 2. Extract Delivery Voucher Number
    String voucherNo = '';
    final voucherMatch = RegExp(
      r'DELIVERY VOUCHER\s*:\s*([A-Za-z0-9_-]+)',
      caseSensitive: false,
    ).firstMatch(text);
    if (voucherMatch != null) {
      voucherNo = voucherMatch.group(1)?.trim() ?? '';
    } else {
      // Check line by line
      for (int i = 0; i < lines.length; i++) {
        if (lines[i].toUpperCase().contains('DELIVERY VOUCHER :')) {
          final parts = lines[i].split(':');
          if (parts.length > 1) {
            final val = parts[1].trim().split(' ').first;
            if (val.isNotEmpty && !val.toUpperCase().contains('LICENSE')) {
              voucherNo = val;
              break;
            }
          }
        }
      }
    }
    if (voucherNo.isEmpty) {
      voucherNo = 'LOT-${DateTime.now().millisecondsSinceEpoch}';
    }

    // 3. Extract Material Category (Gold / Silver)
    String materialCategory = 'GOLD';
    final materialMatch = RegExp(
      r'MATERIAL CATEGORY\s*:\s*([A-Za-z]+)',
      caseSensitive: false,
    ).firstMatch(text);
    final rawMat = materialMatch?.group(1)?.trim().toUpperCase() ?? 'GOLD';
    if (rawMat.contains('SILVER')) {
      materialCategory = 'SILVER';
    } else {
      materialCategory = 'GOLD';
    }

    // 4. Extract Date & Time of Voucher
    String dateTimeVoucher = '';
    final dateMatch = RegExp(
      r'DATE & TIME OF VOUCHER\s*:\s*([0-9\-\:\s]+)',
      caseSensitive: false,
    ).firstMatch(text);
    dateTimeVoucher = dateMatch?.group(1)?.trim() ?? '';
    if (dateTimeVoucher.isEmpty) {
      final isoDate = RegExp(r'\b(20\d{2}[-/]\d{2}[-/]\d{2})\b').firstMatch(text);
      dateTimeVoucher = isoDate?.group(1) ?? DateTime.now().toString().split(' ')[0];
    }

    // 4b. Extract AHC (Hallmarking Center) Name
    String ahcName = '';
    final ahcMatch = RegExp(
      r'AHC NAME\s*:\s*([^\n\r]+?)(?=\s*AHC Recognition|\s*AHC ADDRESS|\s*ARTICLES|$)',
      caseSensitive: false,
    ).firstMatch(text);
    if (ahcMatch != null) {
      ahcName = ahcMatch.group(1)?.trim() ?? '';
    } else {
      for (final line in lines) {
        if (line.toUpperCase().contains('AHC NAME :')) {
          ahcName = line.split(':').last.trim();
          break;
        }
      }
    }

    // 5. Parse ACCEPTED ITEMS DETAILS Table
    final items = <VoucherParsedItem>[];

    // Isolate table section
    String tableSection = text;
    if (text.toUpperCase().contains('ACCEPTED ITEMS DETAILS')) {
      final parts = text.split(RegExp(r'ACCEPTED ITEMS DETAILS', caseSensitive: false));
      tableSection = parts.length > 1 ? parts[1] : parts[0];
      if (tableSection.toUpperCase().contains('REJECTED ITEMS DETAILS')) {
        tableSection = tableSection.split(RegExp(r'REJECTED ITEMS DETAILS', caseSensitive: false))[0];
      }
    }

    final tableLines = tableSection.split(RegExp(r'[\r\n]+'));

    for (final line in tableLines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty ||
          trimmed.toUpperCase().startsWith('SN0') ||
          trimmed.toUpperCase().startsWith('SNO') ||
          trimmed.toUpperCase().startsWith('ITEM') ||
          trimmed.toUpperCase().contains('WEIGHT OF ARTICLE') ||
          trimmed.toUpperCase().contains('NO. OF UNITS')) {
        continue;
      }

      // Regex matching a standard row:
      // SNo (int) | Item (words) | Quantity (int) | HUID (6 alphanumeric) | Tag Id (words/numbers) | Weight (float)
      // e.g. "1 Gold Ornaments 1 7J78VU PATEL 1 3.82"
      // or "10 Gold Ornaments 1 7PAJB5 PATEL 18 7.01"
      final rowRegex = RegExp(
        r'^(\d+)\s+(.+?)\s+(\d+)\s+([A-Z0-9]{6})\s+(.+?)\s+(\d+(?:\.\d+)?)$',
        caseSensitive: false,
      );

      final match = rowRegex.firstMatch(trimmed);
      if (match != null) {
        final sNo = int.tryParse(match.group(1) ?? '') ?? (items.length + 1);
        final itemName = match.group(2)?.trim() ?? 'Gold Ornaments';
        final qty = int.tryParse(match.group(3) ?? '') ?? 1;
        final huid = match.group(4)?.trim().toUpperCase() ?? '';
        final tagId = match.group(5)?.trim() ?? 'TAG-${items.length + 1}';
        final weight = double.tryParse(match.group(6) ?? '') ?? 0.0;

        items.add(VoucherParsedItem(
          sNo: sNo,
          itemName: itemName,
          quantity: qty,
          huid: huid,
          tagId: tagId,
          weight: weight,
        ));
      } else {
        // Fallback row parser: locate the 6-character HUID in the line
        final huidMatch = RegExp(r'\b([A-Z0-9]{6})\b').firstMatch(trimmed);
        if (huidMatch != null) {
          final huid = huidMatch.group(1)!.toUpperCase();
          // Skip header words that happen to be 6 letters
          if (huid == 'WEIGHT' || huid == 'ARTICL' || huid == 'REJECT') continue;

          final parts = trimmed.split(RegExp(r'\s+'));
          final huidIndex = parts.indexOf(huidMatch.group(1)!);

          if (parts.length >= 4 && huidIndex != -1) {
            // Words before HUID:
            final beforeHuid = parts.sublist(0, huidIndex);
            int sNo = items.length + 1;
            if (beforeHuid.isNotEmpty && int.tryParse(beforeHuid.first) != null) {
              sNo = int.parse(beforeHuid.removeAt(0));
            }
            final rawItemName = beforeHuid.join(' ').trim();
            final itemName = rawItemName.isNotEmpty ? rawItemName : 'Gold Ornaments';

            // Last token is weight
            final weight = double.tryParse(parts.last) ?? 0.0;

            // Tokens between HUID and Weight are Tag ID (e.g. "PATEL 1", "PATEL 1 8")
            String tagId = 'TAG-$sNo';
            if (huidIndex + 1 < parts.length - 1) {
              final tagParts = parts.sublist(huidIndex + 1, parts.length - 1);
              tagId = tagParts.join(' ').trim();
            }

            items.add(VoucherParsedItem(
              sNo: sNo,
              itemName: itemName,
              quantity: 1,
              huid: huid,
              tagId: tagId,
              weight: weight,
            ));
          }
        }
      }
    }

    // Secondary fallback: Column-separated layout (where HUIDs and TagIds are in separate vertical blocks)
    if (items.isEmpty && text.contains('HUID')) {
      final allTokens = text.split(RegExp(r'[\r\n]+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      final huids = <String>[];
      final tags = <String>[];
      final weights = <double>[];

      bool inHuid = false;
      bool inTag = false;
      bool inWeight = false;

      for (final t in allTokens) {
        if (t.toUpperCase() == 'HUID') {
          inHuid = true;
          inTag = false;
          inWeight = false;
          continue;
        } else if (t.toUpperCase().contains('TAG LD') || t.toUpperCase().contains('TAG ID')) {
          inHuid = false;
          inTag = true;
          inWeight = false;
          continue;
        } else if (t.toUpperCase().contains('WEIGHT OF ARTICLE')) {
          inHuid = false;
          inTag = false;
          inWeight = true;
          continue;
        } else if (t.toUpperCase().contains('REJECTED ITEMS')) {
          break;
        }

        if (inHuid && RegExp(r'^[A-Z0-9]{6}$').hasMatch(t)) {
          huids.add(t);
        } else if (inTag && (t.startsWith('PATEL') || t.startsWith('TAG') || t.length >= 2)) {
          tags.add(t);
        } else if (inWeight && double.tryParse(t) != null) {
          weights.add(double.parse(t));
        }
      }

      if (huids.isNotEmpty) {
        for (int i = 0; i < huids.length; i++) {
          final sNo = i + 1;
          final huid = huids[i];
          final tagId = i < tags.length ? tags[i] : 'TAG-$sNo';
          final weight = i < weights.length ? weights[i] : 0.0;

          items.add(VoucherParsedItem(
            sNo: sNo,
            itemName: 'Gold Ornaments',
            quantity: 1,
            huid: huid,
            tagId: tagId,
            weight: weight,
          ));
        }
      }
    }

    final totalWeight = items.fold<double>(0.0, (sum, i) => sum + i.weight);

    return DeliveryVoucherParsedData(
      jewelerName: jewelerName,
      ahcName: ahcName,
      deliveryVoucherNo: voucherNo,
      materialCategory: materialCategory,
      dateTimeVoucher: dateTimeVoucher,
      items: items,
      totalCalculatedWeight: totalWeight,
    );
  }
}
