import 'package:flutter/material.dart';

import 'database/database_initializer.dart';
import 'screens/finance_dashboard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SQLite for Android, Windows or Chrome.
  await initializeDatabase();

  runApp(const SmartSpendApp());
}

class SmartSpendApp extends StatelessWidget {
  const SmartSpendApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SmartSpend AI',

      // Always use premium dark theme
      themeMode: ThemeMode.dark,

      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,

        scaffoldBackgroundColor: const Color(0xFF07171E),

        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF19C99B),
          brightness: Brightness.dark,
          primary: const Color(0xFF19C99B),
          secondary: const Color(0xFFB4F7DF),
          surface: const Color(0xFF10252D),
        ),

        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF07171E),
          foregroundColor: Colors.white,
          elevation: 0,
        ),

        cardTheme: CardThemeData(
          color: const Color(0xFF10252D),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),

        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF17333A),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),

        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF19C99B),
            foregroundColor: const Color(0xFF07171E),
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 15,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),

      home: const FinanceDashboard(),
    );
  }
}