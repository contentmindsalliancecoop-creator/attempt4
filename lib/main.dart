import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/splash_screen.dart';
import 'models/settings_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://qiopngykkrpndatbywcm.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFpb3BuZ3lra3JwbmRhdGJ5d2NtIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTk3Nzg2MjgsImV4cCI6MjA3NTM1NDYyOH0.oN-LPkECH4V_9y20F4zPvlRlMVOAe0_pb5QQqLyf1zA',
 );
  runApp(const AuthManager());
}

// AuthManager es el widget raíz que gestiona el estado de la configuración.
class AuthManager extends StatefulWidget {
  const AuthManager({super.key});
  @override
  State<AuthManager> createState() => _AuthManagerState();
}

class _AuthManagerState extends State<AuthManager> {
  SettingsData _settings = SettingsData();

  void _updateSettings(SettingsData newSettings) {
    setState(() {
      _settings = newSettings;
    });
  }

  @override
  Widget build(BuildContext context) {
    // MaterialApp es el widget principal que define los temas.
    return MaterialApp(
      title: 'Plataforma Educativa',
      debugShowCheckedModeBanner: false,
      themeMode: _settings.themeMode,
      theme: ThemeData.light(useMaterial3: true).copyWith(colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue)),
      darkTheme: ThemeData.dark(useMaterial3: true).copyWith(colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue, brightness: Brightness.dark)),
      // La app siempre inicia en la SplashScreen, pasándole el estado de la configuración.
      home: SplashScreen(
        settings: _settings,
        onSettingsChanged: _updateSettings,
      ),
    );
  }
}