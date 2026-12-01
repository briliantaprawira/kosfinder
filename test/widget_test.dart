import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/main.dart';

void main() {
  testWidgets('menampilkan layar placeholder KosFinder', (tester) async {
    await tester.pumpWidget(const KosFinderApp());

    expect(find.text('KosFinder'), findsWidgets);
  });
}
