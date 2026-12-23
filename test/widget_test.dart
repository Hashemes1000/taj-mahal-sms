import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taj_mahal_studio/main.dart';
import 'package:taj_mahal_studio/poster_maker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('dashboard opens with Persian branding', (tester) async {
    await tester.pumpWidget(const TajMahalStudioApp());
    await tester.pumpAndSettle();
    expect(find.text('TAJ MAHAL STUDIO'), findsOneWidget);
    expect(find.text('دستیار کاری تاج محل'), findsOneWidget);
    expect(find.text('ورود به دفتر مخاطبین'), findsOneWidget);
  });

  testWidgets('poster collage selector marks the chosen layout', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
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

  testWidgets('all six collages retain every selected photo and switch layout', (tester) async {
    final photoWidgets = List<Widget>.generate(
      10,
      (index) => ColoredBox(
        key: ValueKey('photo-$index'),
        color: Colors.primaries[index % Colors.primaries.length],
      ),
    );
    for (var layout = 0; layout < 6; layout++) {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: PropertyPhotoCollage(
                photos: photoWidgets,
                layout: layout,
              ),
            ),
          ),
        ),
      ));
      await tester.pump();
      expect(find.byKey(ValueKey('collage-layout-$layout')), findsOneWidget);
      for (var index = 0; index < 10; index++) {
        expect(find.byKey(ValueKey('photo-$index')), findsOneWidget,
            reason: 'layout $layout must display photo $index');
      }
    }
  });


  testWidgets('poster draft and collage selection survive switching to craftsmen', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const TajMahalStudioApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('پوستر ساز').last);
    await tester.pumpAndSettle();
    final collage = find.widgetWithText(ChoiceChip, 'شبکه‌ای منظم');
    await tester.ensureVisible(collage);
    await tester.tap(collage);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(collage).selected, isTrue);

    await tester.tap(find.text('کاسب‌ها').last);
    await tester.pumpAndSettle();
    expect(find.text('دفتر کاسب‌ها'), findsOneWidget);

    await tester.tap(find.text('پوستر ساز').last);
    await tester.pumpAndSettle();
    final restored = find.widgetWithText(ChoiceChip, 'شبکه‌ای منظم');
    expect(tester.widget<ChoiceChip>(restored).selected, isTrue);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('studio navigation includes craftsmen and no SMS panel', (tester) async {
    await tester.pumpWidget(const TajMahalStudioApp());
    await tester.pumpAndSettle();
    expect(find.text('کاسب‌ها'), findsNWidgets(2));
    expect(find.text('ارسال پیامک'), findsNothing);
  });
}
