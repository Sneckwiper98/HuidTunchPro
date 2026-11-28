import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:huid_print/models/lot_model.dart';
import 'package:huid_print/models/lot_item_model.dart';
import 'package:huid_print/views/lots/lot_list_screen.dart';
import 'package:huid_print/views/items/lot_items_screen.dart';
import 'package:huid_print/views/print/label_preview_screen.dart';
import 'package:huid_print/views/billing/party_billing_screen.dart';

void main() {
  final sampleLot = Lot(
    id: 'lot_test_01',
    lotNumber: '128477915',
    customerId: 'cust_01',
    customerShop: 'Patel Jewellers Private Limited',
    customerName: 'Patel Jewellers',
    metalType: 'GOLD',
    declaredPurity: '22K (916)',
    totalPieces: 5,
    totalGrossWeight: 35.420,
    status: 'INWARD',
    createdAt: DateTime.now(),
  );

  final sampleItems = List.generate(
    5,
    (index) => LotItem(
      id: 'item_$index',
      lotId: 'lot_test_01',
      serialNo: index + 1,
      productName: 'Gold Bangles',
      grossWeight: 7.084,
      huidNumber: 'HUID0$index',
      createdAt: DateTime.now(),
    ),
  );

  testWidgets('LotListScreen renders on mobile without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 2.5, 844 * 2.5);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LotListScreen())),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(Scaffold), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('LotItemsScreen renders on mobile without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 2.5, 844 * 2.5);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: LotItemsScreen(lot: sampleLot)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(Scaffold), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('LabelPreviewScreen renders on mobile without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 2.5, 844 * 2.5);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: LabelPreviewScreen(lot: sampleLot, items: sampleItems),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(TabBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PartyBillingScreen renders on mobile without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 2.5, 844 * 2.5);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: PartyBillingScreen())),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(Scaffold), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
