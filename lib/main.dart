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
  Widget build(BuildContext context) =>
      MaterialApp(title: 'HisabiPRO', debugShowCheckedModeBanner: false, theme: buildTheme(Brightness.light), darkTheme: buildTheme(Brightness.dark), home: const SplashScreen());
}
