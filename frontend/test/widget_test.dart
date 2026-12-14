import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:ridify/core/theme_provider.dart';
import 'package:ridify/main.dart';
import 'package:ridify/screens/splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Ridify starts with the saved theme and responds to changes', (tester) async {
    SharedPreferences.setMockInitialValues({'app_theme_mode': 'dark'});
    await http.runWithClient(() async {
      final theme = ThemeProvider();
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: theme,
        child: const MyApp(),
      ));
      await tester.pump();
      expect(find.byType(SplashScreen), findsOneWidget);
      MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app().title, 'Ridify');
      expect(app().themeMode, ThemeMode.dark);
      await theme.setThemeMode(ThemeMode.light);
      await tester.pump();
      expect(app().themeMode, ThemeMode.light);
      await tester.pumpWidget(const SizedBox.shrink());
      theme.dispose();
    }, () => MockClient((_) async => http.Response('{}', 200)));
  });
}
