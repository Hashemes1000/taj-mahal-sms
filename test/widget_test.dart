import 'package:flutter_test/flutter_test.dart';
import 'package:taj_mahal_sms/main.dart';

void main() {
  testWidgets('studio opens directly on property poster maker', (tester) async {
    await tester.pumpWidget(const TajMahalStudioApp());
    await tester.pumpAndSettle();
    expect(find.text('TAJ MAHAL STUDIO'), findsOneWidget);
    expect(find.text('ساخت پوستر فایل ملک'), findsOneWidget);
    expect(find.text('انتخاب چند عکس از گالری'), findsOneWidget);
  });
}
