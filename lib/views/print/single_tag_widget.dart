import 'package:flutter/material.dart';
import 'package:barcode_widget/barcode_widget.dart';
import '../../core/theme/app_theme.dart';
import '../../models/lot_item_model.dart';
import '../../core/printer/label_format.dart';

class SingleTagWidget extends StatelessWidget {
  final LotItem item;
  final String? centerName;
  final String? ornamentType;
  final LabelCodeType codeType;
  final double widthMm;
  final double heightMm;
  final double scale;

  const SingleTagWidget({
    super.key,
    required this.item,
    this.centerName,
    this.ornamentType,
    this.codeType = LabelCodeType.barcode,
    this.widthMm = 50.0,
    this.heightMm = 12.0,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveCenter = (centerName != null && centerName!.trim().isNotEmpty)
        ? centerName!.trim().toUpperCase()
        : 'HUID CENTER';

    final effectiveOrnament = (ornamentType != null && ornamentType!.trim().isNotEmpty)
        ? ornamentType!.trim().toUpperCase()
        : (item.productName.isNotEmpty ? item.productName.toUpperCase() : 'ORNAMENT');

    final isCompact = heightMm <= 10.5;
    final isLarge = heightMm >= 13.5;
    final isLongTail = widthMm >= 70.0;

    // Responsive dimensions based on label preset
    final tagWidth = isLongTail
        ? 390.0 * scale
        : (isLarge
            ? 350.0 * scale
            : (isCompact ? 290.0 * scale : 330.0 * scale));

    final tagHeight = isLarge
        ? 115.0 * scale
        : (isCompact ? 92.0 * scale : 102.0 * scale);

    return Container(
      width: tagWidth,
      height: tagHeight,
      padding: EdgeInsets.symmetric(horizontal: 8 * scale, vertical: 5 * scale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6 * scale),
        border: Border.all(color: Colors.grey.shade400, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 6 * scale,
            offset: Offset(0, 2 * scale),
          ),
        ],
      ),
      child: Row(
        children: [
          // Left Flap: Details (Center Name, Ornament Type, S.No, Gross Wt, HUID)
          Expanded(
            flex: isLongTail ? 4 : 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // 1. Center Name Header
                Text(
                  effectiveCenter,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: (isCompact ? 7.5 : (isLarge ? 9.5 : 8.5)) * scale,
                    color: AppColors.darkGold,
                    letterSpacing: 0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),

                // 2. Ornament Type & Serial No
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        effectiveOrnament,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: (isCompact ? 9.5 : (isLarge ? 12.0 : 10.5)) * scale,
                          color: AppColors.bgDark,
                          letterSpacing: 0.2,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 4 * scale, vertical: 1 * scale),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(3 * scale),
                      ),
                      child: Text(
                        '#${item.serialNo}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: (isCompact ? 8.5 : 9.5) * scale,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),

                // 3. Gross Weight
                Text(
                  'GW: ${item.grossWeight.toStringAsFixed(3)} g',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: (isCompact ? 9.0 : 10.0) * scale,
                    color: Colors.black,
                  ),
                ),

                // 4. HUID Number
                Row(
                  children: [
                    Text(
                      'HUID: ',
                      style: TextStyle(
                        fontSize: (isCompact ? 8.5 : 9.5) * scale,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    Text(
                      item.huidNumber,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: (isCompact ? 9.5 : 11.0) * scale,
                        fontFamily: 'monospace',
                        color: AppColors.darkGold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Dumbbell center connector / tail preview
          Container(
            width: isLongTail ? 60 * scale : 18 * scale,
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  height: 3 * scale,
                  width: isLongTail ? 52 * scale : 14 * scale,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2 * scale),
                  ),
                ),
                SizedBox(height: 2 * scale),
                Text(
                  isLongTail ? '✂ Wrap Tail ✂' : '✂',
                  style: TextStyle(
                    fontSize: (isLongTail ? 6.5 : 8) * scale,
                    color: Colors.grey.shade400,
                    fontWeight: isLongTail ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),

          // Right Flap: Barcode or QR Code
          // CRITICAL: Barcode or QR STRICTLY encodes item.huidNumber
          Expanded(
            flex: isLongTail ? 4 : 5,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 2 * scale),
                    child: BarcodeWidget(
                      barcode: codeType == LabelCodeType.qrCode
                          ? Barcode.qrCode()
                          : Barcode.code128(),
                      data: item.huidNumber.isNotEmpty ? item.huidNumber : 'EMPTY',
                      drawText: false,
                      color: Colors.black,
                    ),
                  ),
                ),
                SizedBox(height: 2 * scale),
                Text(
                  item.huidNumber,
                  style: TextStyle(
                    fontSize: (isCompact ? 8.5 : 9.5) * scale,
                    fontWeight: FontWeight.w800,
                    letterSpacing: codeType == LabelCodeType.qrCode ? 0.8 : 1.2,
                    fontFamily: 'monospace',
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
