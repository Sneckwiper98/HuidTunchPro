import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

class WindowsRawSpooler {
  /// Checks if running on Windows desktop
  static bool get isWindowsSupported => Platform.isWindows;

  /// Sends raw byte commands (TSPL/ZPL) directly to a Windows USB/Network Printer
  static bool printRawData({
    required String printerName,
    required String rawCommandData,
    String documentName = 'HUID_Jewelry_Tag',
  }) {
    if (!Platform.isWindows) return false;

    final pPrinterName = printerName.toNativeUtf16();
    final phPrinter = calloc<HANDLE>();

    try {
      // 1. Open Printer
      final openResult = OpenPrinter(pPrinterName, phPrinter, nullptr);
      if (openResult == 0) {
        return false;
      }

      // 2. Setup DOC_INFO_1 for RAW Spooling
      final pDocName = documentName.toNativeUtf16();
      final pDatatype = 'RAW'.toNativeUtf16();

      final docInfo = calloc<DOC_INFO_1>()
        ..ref.pDocName = pDocName
        ..ref.pOutputFile = nullptr
        ..ref.pDatatype = pDatatype;

      final startDocResult = StartDocPrinter(phPrinter.value, 1, docInfo.cast());
      if (startDocResult == 0) {
        ClosePrinter(phPrinter.value);
        calloc.free(pDocName);
        calloc.free(pDatatype);
        calloc.free(docInfo);
        return false;
      }

      // 3. Start Page
      StartPagePrinter(phPrinter.value);

      // 4. Write RAW bytes directly to printer
      final pBytes = rawCommandData.toNativeUtf8();
      final bytesWritten = calloc<DWORD>();

      WritePrinter(
        phPrinter.value,
        pBytes.cast(),
        rawCommandData.length,
        bytesWritten,
      );

      // 5. End Page and Close Doc
      EndPagePrinter(phPrinter.value);
      EndDocPrinter(phPrinter.value);
      ClosePrinter(phPrinter.value);

      calloc.free(pBytes);
      calloc.free(bytesWritten);
      calloc.free(pDocName);
      calloc.free(pDatatype);
      calloc.free(docInfo);

      return true;
    } catch (_) {
      return false;
    } finally {
      calloc.free(pPrinterName);
      calloc.free(phPrinter);
    }
  }
}
