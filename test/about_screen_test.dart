import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/about_screen.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('AboutScreen menampilkan identitas pengembang', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    expect(find.text('Tentang'), findsOneWidget);
    expect(find.text('2415051013 - Kadek Brilianta Prawira Arta'),
        findsOneWidget);
  });

  testWidgets('tombol Tentang di Daftar Kos membuka AboutScreen',
      (tester) async {
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) =>
          KosProvider(KosRepository(fetcher: ({areaPattern}) async => [])),
      child: const MaterialApp(home: KosListScreen()),
    ));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byTooltip('Tentang'));
    await tester.pumpAndSettle();

    expect(find.byType(AboutScreen), findsOneWidget);
    expect(find.text('2415051013 - Kadek Brilianta Prawira Arta'),
        findsOneWidget);
  });
}

