import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:investment_app/models.dart';
import 'package:investment_app/screens/trade_calendar.dart';

TradeEvent _t(String ts, String side, String sym) => TradeEvent(
  ts: ts,
  symbol: sym,
  side: side,
  qty: 10,
  price: 100,
  status: 'filled',
  source: 'bot',
  applied: true,
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('marks trade days and lists a tapped day', (tester) async {
    final now = DateTime.now();
    String d(int day) =>
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}T11:00:00';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TradeCalendar(
              trades: [_t(d(1), 'buy', 'NABIL'), _t(d(1), 'sell', 'HDL')],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('1 buy', findRichText: true), findsOneWidget);
    expect(find.textContaining('1 sell', findRichText: true), findsOneWidget);
    expect(find.textContaining('NABIL', findRichText: true), findsOneWidget);
    await tester.tap(find.text('2'));
    await tester.pump();
    expect(find.text('No trades on this day.'), findsOneWidget);
  });
}
