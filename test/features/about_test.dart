import 'dart:io';

import 'package:carteira_educada/core/app_info.dart';
import 'package:carteira_educada/design_system/design_system.dart';
import 'package:carteira_educada/features/about/screens/about_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('a versão da tela Sobre bate com o pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('version: $appVersion+'));
  });

  testWidgets('Sobre mostra versão, ajuda AI-first e privacidade', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const AboutScreen()),
    );
    expect(find.text('Versão $appVersion'), findsOneWidget);
    expect(find.text('App 100% leitura, IA no comando via MCP'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Publicidade e terceiros'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Publicidade e terceiros'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('about-policy')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Ler a política completa'), findsOneWidget);
  });
}
