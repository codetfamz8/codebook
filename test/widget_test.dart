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
}
