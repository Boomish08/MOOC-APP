import 'package:material_ui/material_ui.dart';

import 'package:notifyloop/core/theme/app_theme.dart';
import 'package:notifyloop/core/splash_screen.dart';

class NotifyloopApp extends StatelessWidget {
  const NotifyloopApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notifyloop',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      home: const NotifyloopSplashScreen(),
    );
  }
}
