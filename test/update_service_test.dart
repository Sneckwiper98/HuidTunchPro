import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:huid_print/services/update_service.dart';
import 'package:huid_print/views/common/update_dialog.dart';

void main() {
  group('UpdateService Version Comparison Tests', () {
    test('Correctly identifies newer patch version', () {
      expect(UpdateService.isNewerVersion('v1.0.4', '1.0.3'), isTrue);
      expect(UpdateService.isNewerVersion('1.0.4', '1.0.3'), isTrue);
    });

    test('Correctly identifies newer minor and major versions', () {
      expect(UpdateService.isNewerVersion('v1.1.0', '1.0.3'), isTrue);
      expect(UpdateService.isNewerVersion('v2.0.0', '1.0.3'), isTrue);
    });

    test('Identifies multi-digit patch versions numerically', () {
      expect(UpdateService.isNewerVersion('1.0.10', '1.0.9'), isTrue);
      expect(UpdateService.isNewerVersion('1.0.9', '1.0.10'), isFalse);
    });

    test('Returns false for same or older version', () {
      expect(UpdateService.isNewerVersion('v1.0.3', '1.0.3'), isFalse);
      expect(UpdateService.isNewerVersion('v1.0.2', '1.0.3'), isFalse);
      expect(UpdateService.isNewerVersion('1.0.0', '1.0.3'), isFalse);
    });
  });

  group('UpdateDialog UI Privacy & Rendering Tests', () {
    final sampleUpdate = UpdateInfo(
      hasUpdate: true,
      currentVersion: '1.0.3',
      latestVersion: '1.0.4',
      assetName: 'HUID_Tunch_Pro_v1.0.4.apk',
      assetApiUrl: 'https://api.github.com/repos/test/repo/releases/assets/12345',
      assetSize: 70153852,
    );

    testWidgets('UpdateDialog displays old and new version without leakage', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdateDialog(updateInfo: sampleUpdate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Title and Subtitle
      expect(find.text('Software Update Available'), findsOneWidget);

      // Verify Old Version and New Version labels and values
      expect(find.text('CURRENT'), findsOneWidget);
      expect(find.text('v1.0.3'), findsOneWidget);
      expect(find.text('LATEST'), findsOneWidget);
      expect(find.text('v1.0.4'), findsOneWidget);

      // Verify Action Buttons
      expect(find.text('Update Now'), findsOneWidget);
      expect(find.text('Later'), findsOneWidget);

      // CRITICAL PRIVACY CHECKS: No GitHub, URLs, or repo names visible on screen
      expect(find.textContaining('github', findRichText: true), findsNothing);
      expect(find.textContaining('http', findRichText: true), findsNothing);
      expect(find.textContaining('Sneckwiper', findRichText: true), findsNothing);
      expect(find.textContaining('HuidTunchPro', findRichText: true), findsNothing);
    });

    testWidgets('UpdateDialog renders on mobile viewport without overflow', (tester) async {
      FlutterErrorDetails? error;
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) => error = details;

      tester.view.physicalSize = const Size(360 * 2.5, 780 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterError.onError = oldHandler;
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: UpdateDialog(updateInfo: sampleUpdate),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      FlutterError.onError = oldHandler;

      if (error != null) {
        debugPrint('OVERFLOW CONTEXT: ${error?.context}');
        debugPrint('OVERFLOW EXCEPTION: ${error?.exceptionAsString()}');
        debugPrint('OVERFLOW NODE: ${error?.informationCollector?.call().map((e) => e.toString()).join('\n')}');
      }

      expect(error, isNull);
    });
  });
}
