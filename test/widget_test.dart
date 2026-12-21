import 'package:flutter_test/flutter_test.dart';
import 'package:taj_mahal_sms/main.dart';

void main() {
  testWidgets('dashboard opens with Persian branding', (tester) async {
    await tester.pumpWidget(const TajMahalSmsApp());
    expect(find.text('TAJ MAHAL SMS'), findsOneWidget);
    expect(find.text('پنل پیامکی تاج محل'), findsOneWidget);
  });
}
