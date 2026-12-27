import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memlog/main.dart';
import 'package:memlog/src/data/storage.dart';
import 'package:memlog/src/model/model_entry.dart';
import 'package:memlog/src/screens/chart/screen_chart.dart';
import 'package:memlog/src/screens/home/blood_level_card.dart';
import 'package:memlog/src/widgets/blood_level_painter.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(WidgetTester tester, {required int days}) async {
  SharedPreferences.setMockInitialValues({});
  sharedPreferences = await SharedPreferences.getInstance();
  final now = DateTime.now();
  entries = [
    for (var day = 0; day < days; day++)
      ModelEntry(
        millisecondsSinceEpoch: now
            .subtract(Duration(days: day, hours: 1))
            .millisecondsSinceEpoch,
        dosage: 10,
        isAlkalineUrine: day.isEven,
      ),
  ];
  await tester.pumpWidget(const Memlog());
  await tester.pumpAndSettle();
}

BloodLevelPainter _painter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.descendant(
        of: find.byType(ScreenChart),
        matching: find.byType(CustomPaint),
      ),
    )
    .map((paint) => paint.painter)
    .whereType<BloodLevelPainter>()
    .single;

double _span(BloodLevelPainter painter) => painter.endMs - painter.startMs;

void main() {
  testWidgets('home has no preview without entries', (tester) async {
    await _pumpApp(tester, days: 0);
    expect(find.byType(BloodLevelCard), findsNothing);
  });

  testWidgets('chart opens from the preview and navigates', (tester) async {
    await _pumpApp(tester, days: 120);
    await tester.tap(find.byType(BloodLevelCard));
    await tester.pumpAndSettle();

    final all = _painter(tester);
    final center = tester.getCenter(find.bySemanticsLabel('Blood level chart'));

    // Dragging cannot leave the history.
    await tester.dragFrom(center, const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(_painter(tester).startMs, all.startMs);

    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    final month = _painter(tester);
    expect(month.endMs, all.endMs);
    expect(_span(month), closeTo(30 * 24 * 60 * 60 * 1000, 1));

    // Dragging right goes back in time.
    await tester.dragFrom(center, const Offset(200, 0));
    await tester.pumpAndSettle();
    final panned = _painter(tester);
    expect(panned.startMs, lessThan(month.startMs));
    expect(_span(panned), closeTo(_span(month), 1));

    // Pinching out zooms in.
    final left = await tester.startGesture(center - const Offset(40, 0));
    final right = await tester.startGesture(center + const Offset(40, 0));
    for (var i = 0; i < 6; i++) {
      await left.moveBy(const Offset(-15, 0));
      await right.moveBy(const Offset(15, 0));
      await tester.pump();
    }
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    final pinched = _painter(tester);
    expect(_span(pinched), lessThan(_span(panned) * 0.7));

    await tester.sendEventToBinding(
      PointerScrollEvent(position: center, scrollDelta: const Offset(0, 200)),
    );
    await tester.pumpAndSettle();
    expect(_span(_painter(tester)), greaterThan(_span(pinched)));

    // Tapping reads out a point in time.
    expect(find.text('Now'), findsOneWidget);
    await tester.tapAt(center);
    await tester.pumpAndSettle();
    expect(_painter(tester).selectedMs, isNotNull);
    await tester.tap(find.byTooltip('Clear selection'));
    await tester.pumpAndSettle();
    expect(find.text('Now'), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(_span(_painter(tester)), closeTo(_span(all), 1));

    // Zooming in stops at a limit.
    final zoomIn = find.widgetWithIcon(IconButton, Icons.zoom_in);
    for (var i = 0; i < 20; i++) {
      await tester.tap(zoomIn);
      await tester.pumpAndSettle();
    }
    expect(tester.widget<IconButton>(zoomIn).onPressed, isNull);
    expect(_span(_painter(tester)), closeTo(3 * 60 * 60 * 1000, 1));
    expect(tester.takeException(), isNull);
  });
}
