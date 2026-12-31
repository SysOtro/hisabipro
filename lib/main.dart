import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'screens/auth.dart';
import 'ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const HisabiApp());
}

class HisabiApp extends StatelessWidget {
  const HisabiApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'HisabiPRO',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    home: const SplashScreen(),
    // keeps the layout readable on tiny phones with huge fonts and on tablets
    builder: (context, child) => ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: MediaQuery.textScalerOf(context).clamp(minScaleFactor: .85, maxScaleFactor: 1.15)),
            child: child!,
          ),
        ),
      ),
    ),
  );
}
