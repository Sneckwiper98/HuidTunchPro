import 'package:flutter/services.dart';

/// Forces all typed text (both from mobile soft keyboard and Windows physical keyboard)
/// to be automatically transformed into UPPERCASE in real time.
class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}
