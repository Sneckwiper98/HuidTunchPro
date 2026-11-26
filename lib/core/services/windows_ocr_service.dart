import 'dart:io';
import 'package:flutter/foundation.dart';

class WindowsOcrService {
  static const String _powershellScript = r'''
param(
    [Parameter(Mandatory=$true)]
    [string]$PdfPath
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

try {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime -ErrorAction Stop

    $asTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { 
        $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' 
    })[0]

    $asTaskAction = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncAction'
    })[0]

    function AwaitOperation($asyncOp, $resultType) {
        $m = $asTaskGeneric.MakeGenericMethod($resultType)
        $task = $m.Invoke($null, @($asyncOp))
        $task.Wait()
        return $task.Result
    }

    function AwaitAction($asyncAction) {
        $task = $asTaskAction.Invoke($null, @($asyncAction))
        $task.Wait()
    }

    [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime] | Out-Null
    [Windows.Storage.Streams.InMemoryRandomAccessStream, Windows.Storage.Streams, ContentType = WindowsRuntime] | Out-Null
    [Windows.Data.Pdf.PdfDocument, Windows.Data.Pdf, ContentType = WindowsRuntime] | Out-Null
    [Windows.Data.Pdf.PdfPageRenderOptions, Windows.Data.Pdf, ContentType = WindowsRuntime] | Out-Null
    [Windows.Media.Ocr.OcrEngine, Windows.Media.Ocr, ContentType = WindowsRuntime] | Out-Null
    [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics.Imaging, ContentType = WindowsRuntime] | Out-Null

    $file = AwaitOperation ([Windows.Storage.StorageFile]::GetFileFromPathAsync($PdfPath)) ([Windows.Storage.StorageFile])
    $loadMethod = [Windows.Data.Pdf.PdfDocument].GetMethod("LoadFromFileAsync", [Type[]]@([Windows.Storage.IStorageFile]))
    $pdfDoc = AwaitOperation ($loadMethod.Invoke($null, @($file))) ([Windows.Data.Pdf.PdfDocument])

    $ocr = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
    if ($null -eq $ocr) {
        $ocr = [Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage([Windows.Globalization.Language]::new("en-US"))
    }

    $allExtractedText = ""

    for ($i = 0; $i -lt $pdfDoc.PageCount; $i++) {
        $page = $pdfDoc.GetPage($i)
        $stream = [Windows.Storage.Streams.InMemoryRandomAccessStream]::new()

        $options = [Windows.Data.Pdf.PdfPageRenderOptions]::new()
        # 2x scaling for crisp OCR text recognition
        $options.DestinationWidth = [uint32]($page.Size.Width * 2.0)
        $options.DestinationHeight = [uint32]($page.Size.Height * 2.0)

        $renderMethod = [Windows.Data.Pdf.PdfPage].GetMethod("RenderToStreamAsync", [Type[]]@([Windows.Storage.Streams.IRandomAccessStream], [Windows.Data.Pdf.PdfPageRenderOptions]))
        AwaitAction ($renderMethod.Invoke($page, @($stream, $options)))

        $decoder = AwaitOperation ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
        $softBmp = AwaitOperation ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])

        $ocrResult = AwaitOperation ($ocr.RecognizeAsync($softBmp)) ([Windows.Media.Ocr.OcrResult])

        # Group words by spatial Y coordinates to preserve row alignment
        $wordList = [System.Collections.Generic.List[PSCustomObject]]::new()
        foreach ($line in $ocrResult.Lines) {
            foreach ($word in $line.Words) {
                $wordList.Add([PSCustomObject]@{
                    Text = $word.Text
                    X = $word.BoundingRect.X
                    Y = $word.BoundingRect.Y
                    H = $word.BoundingRect.Height
                })
            }
        }

        $sortedWords = $wordList | Sort-Object Y, X
        $rows = [System.Collections.Generic.List[System.Collections.Generic.List[PSCustomObject]]]::new()
        
        foreach ($w in $sortedWords) {
            $placed = $false
            foreach ($row in $rows) {
                $avgY = ($row | Measure-Object -Property Y -Average).Average
                $avgH = ($row | Measure-Object -Property H -Average).Average
                $threshold = [Math]::Max(8.0, $avgH * 0.6)
                if ([Math]::Abs($w.Y - $avgY) -lt $threshold) {
                    $row.Add($w)
                    $placed = $true
                    break
                }
            }
            if (-not $placed) {
                $newRow = [System.Collections.Generic.List[PSCustomObject]]::new()
                $newRow.Add($w)
                $rows.Add($newRow)
            }
        }

        $sortedRows = $rows | Sort-Object { ($_ | Measure-Object -Property Y -Average).Average }
        foreach ($row in $sortedRows) {
            $lineText = (($row | Sort-Object X) | ForEach-Object { $_.Text }) -join ' '
            $allExtractedText += $lineText + "`r`n"
        }
    }

    Write-Output $allExtractedText
}
catch {
    Write-Error $_.Exception.Message
    exit 1
}
''';

  /// Performs offline Windows OCR on a PDF document using native WinRT APIs.
  static Future<String> extractTextFromPdf(String pdfPath) async {
    if (!Platform.isWindows) {
      return '';
    }

    try {
      final scriptFile = File('${Directory.systemTemp.path}${Platform.pathSeparator}huid_pdf_ocr.ps1');
      await scriptFile.writeAsString(_powershellScript);

      final result = await Process.run(
        'powershell.exe',
        [
          '-NoProfile',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          scriptFile.path,
          '-PdfPath',
          pdfPath,
        ],
        stdoutEncoding: const SystemEncoding(),
        stderrEncoding: const SystemEncoding(),
      );

      if (result.exitCode == 0) {
        return result.stdout.toString().trim();
      } else {
        debugPrint('Windows OCR error: ${result.stderr}');
        return '';
      }
    } catch (e) {
      debugPrint('Windows OCR exception: $e');
      return '';
    }
  }
}
