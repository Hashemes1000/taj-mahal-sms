import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taj_mahal_sms/main.dart';
import 'package:taj_mahal_sms/poster_maker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('dashboard opens with Persian branding', (tester) async {
    await tester.pumpWidget(const TajMahalSmsApp());
    await tester.pumpAndSettle();
    expect(find.text('TAJ MAHAL STUDIO'), findsOneWidget);
    expect(find.text('دستیار کاری تاج محل'), findsOneWidget);
    expect(find.text('ورود به دفتر مخاطبین'), findsOneWidget);
  });

  testWidgets('poster collage selector updates selected layout', (tester) async {
    await tester.view.physicalSize = const Size(900, 1800);
    await tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: PosterMakerPage()),
      ),
    ));
    await tester.pumpAndSettle();
    final chip = find.widgetWithText(ChoiceChip, 'شبکه‌ای منظم');
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('studio navigation includes craftsmen and no SMS panel', (tester) async {
    await tester.pumpWidget(const TajMahalSmsApp());
    await tester.pumpAndSettle();
    expect(find.text('کاسب‌ها'), findsOneWidget);
    expect(find.text('ارسال پیامک'), findsNothing);
  });
}
