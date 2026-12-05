import 'package:flutter/material.dart';

import 'core/constants/app_constants.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BitacoraBootstrapApp());
}

class BitacoraBootstrapApp extends StatelessWidget {
  const BitacoraBootstrapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppConstants.appTitle,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00875A)),
        useMaterial3: true,
      ),
      home: const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.memory, size: 64, color: Color(0xFF00875A)),
              SizedBox(height: 16),
              Text(
                AppConstants.appTitle,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(AppConstants.appSubtitle),
            ],
          ),
        ),
      ),
    );
  }
}
