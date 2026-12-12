import 'package:agrimind/features/auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/test_app.dart';

final _vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;

Future<FakePricesRepository> openPrices(WidgetTester tester) async {
  final prices = FakePricesRepository();
  await pumpApp(
    tester,
    session: const Authenticated(demoFarmer),
    pricesRepository: prices,
    now: DateTime.utc(2026, 12, 11, 12),
  );
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Prices')));
  await tester.pumpAndSettle();
  return prices;
}

void main() {
  testWidgets('shows the field crop: when to sell, forecast, range', (tester) async {
    await openPrices(tester);
    expect(find.text('Crop prices'), findsOneWidget);
    expect(find.text('Updated today, 15:16'), findsOneWidget);
    expect(find.text('Lahore mandi'), findsOneWidget);
    expect(find.text('When to sell'), findsOneWidget);
    expect(find.text('Sell now'), findsOneWidget);
    expect(find.text('per 100 kg on 10 Dec'), findsOneWidget);
    expect(find.text('Forecast, 19 Dec'), findsOneWidget);
    expect(find.text('Down Rs 150'), findsOneWidget);
    expect(find.text('8,800–9,500', findRichText: true), findsOneWidget);
    expect(find.text('9 in 10 forecasts'), findsOneWidget);
  });

  testWidgets('chart spans and the reliability card', (tester) async {
    await openPrices(tester);
    await tester.scrollUntilVisible(find.text('How reliable is this?'), 300, scrollable: _vertical);
    await tester.pumpAndSettle();
    expect(find.text('Price and forecast'), findsOneWidget);
    expect(find.text('Source: AMIS Punjab, Lahore'), findsOneWidget);
    expect(find.textContaining('Price stays the same · in use', findRichText: true), findsOneWidget);
    expect(find.text('4.5% worse'), findsOneWidget);
    expect(find.text('61% worse'), findsOneWidget);
    expect(find.text('Rs 1,002'), findsOneWidget);

    await tester.tap(find.text('1Y'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3Y'));
    await tester.pumpAndSettle();
    expect(find.text('Price and forecast'), findsOneWidget);
  });

  testWidgets('picking another crop loads its outlook', (tester) async {
    final prices = await openPrices(tester);
    await tester.tap(find.text('Cabbage').first);
    await tester.pumpAndSettle();
    expect(find.text('Choose a crop'), findsOneWidget);
    expect(find.text('Green chilli'), findsOneWidget);
    expect(find.text('On your fields'), findsOneWidget);

    await tester.tap(find.text('Carrot'));
    await tester.pumpAndSettle();
    expect(prices.forecastsAsked.last, 'Carrot');
    expect(find.text('Wait, sell around 14 Dec'), findsOneWidget);
  });
}
