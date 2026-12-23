import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taj_mahal_sms/main.dart';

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
}
