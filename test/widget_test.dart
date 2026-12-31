import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:codebook/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('bottom navigation displays the selected page', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CodeBookApp());
    await tester.pump();

    await tester.tap(find.text('Profil'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Rizky Maulana'), findsOneWidget);
    expect(find.text('Pengguna CodeBook'), findsOneWidget);

    await tester.tap(find.text('Bookmark').last);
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

  testWidgets('profile name and dark mode are saved locally', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CodeBookApp());
    await tester.pump();
    await tester.tap(find.text('Profil'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Edit Profil'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Nadia Putri',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Nadia Putri'), findsOneWidget);
    expect(find.text('N'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getString('profile_name'),
      'Nadia Putri',
    );

    await tester.ensureVisible(find.text('Mode Gelap'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Mode Gelap'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      (await SharedPreferences.getInstance()).getBool('dark_mode'),
      isTrue,
    );
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      Theme.of(tester.element(find.byType(SwitchListTile))).brightness,
      Brightness.dark,
    );
  });
}
