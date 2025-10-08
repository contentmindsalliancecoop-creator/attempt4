import 'package:flutter/material.dart';
import '../../models/settings_data.dart';
import '../../utils/constants.dart';
import '../profile_screen.dart';
import '../settings_screen.dart';
import '../splash_screen.dart';

class TeacherDashboard extends StatelessWidget {
  final SettingsData settings;
  final Function(SettingsData) onSettingsChanged;

  const TeacherDashboard({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard del Profesor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Mi Perfil',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const ProfileScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Configuración',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => SettingsScreen(currentSettings: settings, onSettingsChanged: onSettingsChanged))),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar Sesión',
            onPressed: () async {
              await supabase.auth.signOut();
              if (context.mounted) {
                // CORRECCIÓN AQUÍ: Pasamos los parámetros a la SplashScreen
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (context) => SplashScreen(
                      settings: settings,
                      onSettingsChanged: onSettingsChanged,
                    ),
                  ),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: const Center(
        child: Text('¡Bienvenido, Profesor!'),
      ),
    );
  }
}