import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/language_provider.dart';
import 'screens/dashboard_screen.dart';

void main() {
  runApp(const PingApp());
}

class PingApp extends StatelessWidget {
  const PingApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LanguageProvider(),
      child: Builder(
        builder: (context) {
          final langProvider = Provider.of<LanguageProvider>(context);

          return MaterialApp(
            title: langProvider.t('app_title'),
            debugShowCheckedModeBanner: false,
            
            // Light Mode Theme configuration
            theme: ThemeData(
              brightness: Brightness.light,
              primaryColor: Colors.indigo[600],
              colorScheme: ColorScheme.light(
                primary: Colors.indigo[600]!,
                secondary: Colors.indigoAccent,
                surface: Colors.white,
                background: Colors.grey[50]!,
              ),
              scaffoldBackgroundColor: Colors.grey[50],
              cardTheme: const CardThemeData(
                color: Colors.white,
                elevation: 2,
              ),
              appBarTheme: AppBarTheme(
                backgroundColor: Colors.grey[50],
                elevation: 0,
                iconTheme: const IconThemeData(color: Colors.black),
                titleTextStyle: const TextStyle(
                  color: Colors.black,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo[600],
                  foregroundColor: Colors.white,
                  elevation: 0,
                ),
              ),
              useMaterial3: true,
            ),

            // Dark Mode Theme configuration (Electric Cyberpunk theme)
            darkTheme: ThemeData(
              brightness: Brightness.dark,
              primaryColor: Colors.cyan[600],
              colorScheme: ColorScheme.dark(
                primary: Colors.cyan[600]!,
                secondary: Colors.cyanAccent,
                surface: const Color(0xFF1E293B),
                background: const Color(0xFF0F172A),
              ),
              scaffoldBackgroundColor: const Color(0xFF0F172A),
              cardTheme: const CardThemeData(
                color: Color(0xFF1E293B),
                elevation: 0,
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF0F172A),
                elevation: 0,
                iconTheme: IconThemeData(color: Colors.white),
                titleTextStyle: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.cyan[600],
                  foregroundColor: Colors.black,
                  elevation: 0,
                ),
              ),
              useMaterial3: true,
            ),
            
            themeMode: ThemeMode.system, // Auto-detect theme mode
            home: const DashboardScreen(),
          );
        },
      ),
    );
  }
}
