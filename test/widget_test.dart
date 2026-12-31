import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:codebook/main.dart';

void main() {
  testWidgets('bottom navigation displays the selected page', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CodeBookApp());
    await tester.pump();

    await tester.tap(find.text('Profil'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Profil CodeBook'), findsOneWidget);

    await tester.tap(find.text('Bookmark'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.text('Artikel yang disimpan akan muncul di sini.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Jelajah'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Hasil untuk: Semua'), findsOneWidget);
  });

  testWidgets('wide layout uses a navigation rail and article grid', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const CodeBookApp());
    await tester.pump();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
  });

  testWidgets('profile can switch to dark mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CodeBookApp());
    await tester.pump();
    await tester.tap(find.text('Profil'));
    await tester.pump();

    await tester.tap(find.text('Mode gelap'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Mode terang'), findsOneWidget);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(app.darkTheme?.brightness, Brightness.dark);
  });
}
