import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'theme/theme_provider.dart';
import 'views/login_view.dart';

void main() async {

  WidgetsFlutterBinding.ensureInitialized();

  runApp(const ComparlyApp());
}

class ComparlyApp extends StatelessWidget {
  const ComparlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider()..cargarPreferencia(),
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'ComparlyApp',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            home: const LoginView(),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}