import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:digilocker/theme/theme_provider.dart';
import 'package:digilocker/theme/app_theme.dart';
import 'package:digilocker/screens/auth/login_screen.dart';

void main() {
  testWidgets('Login screen renders', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeProvider(),
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          home: const LoginScreen(),
        ),
      ),
    );
    expect(find.text('DigiLocker'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });
}
