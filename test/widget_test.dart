import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:covoit_local/screens/login_screen.dart';

void main() {
  testWidgets('CoVoiturage - Affichage de la connexion', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('CoVoiturage'), findsWidgets);
    expect(find.text('Se connecter'), findsWidgets);
  });
}
