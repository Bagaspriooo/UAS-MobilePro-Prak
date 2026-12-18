import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:uts/main.dart';

void main() {
  testWidgets('Layar login tampil saat belum masuk', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Masuk'), findsWidgets);
    expect(find.text('Lanjut sebagai tamu'), findsOneWidget);
  });
}
