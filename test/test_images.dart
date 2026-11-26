import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

void main() {
  test('Extract images from sample.pdf', () {
    final file = File(r'C:\Users\Admin\Desktop\sample.pdf');
    final bytes = file.readAsBytesSync();
    final doc = PdfDocument(inputBytes: bytes);
    print('Page count: ${doc.pages.count}');
    final page = doc.pages[0];
    print('Page size: ${page.size}');
    doc.dispose();
  });
}
