import 'package:flutter/material.dart';
import '../../../models/settings_data.dart';
import '../../../utils/constants.dart';
import '../../profile_screen.dart';
import '../../settings_screen.dart';
import '../../splash_screen.dart';
import 'manage_topics_screen.dart';

class AdminDashboard extends StatelessWidget {
  final SettingsData settings;
  final Function(SettingsData) onSettingsChanged;

  const AdminDashboard({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de Administrador'),
        actions: [
          IconButton(icon: const Icon(Icons.person_outline), tooltip: 'Mi Perfil', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const ProfileScreen()))),
          IconButton(icon: const Icon(Icons.settings_outlined), tooltip: 'Configuración', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => SettingsScreen(currentSettings: settings, onSettingsChanged: onSettingsChanged)))),
          IconButton(icon: const Icon(Icons.logout), tooltip: 'Cerrar Sesión', onPressed: () async {
            await supabase.auth.signOut();
            if (context.mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (context) => SplashScreen(settings: settings, onSettingsChanged: onSettingsChanged)), (route) => false);
          }),
        ],
      ),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16.0),
        mainAxisSpacing: 16.0,
        crossAxisSpacing: 16.0,
        children: [
          _ActionCard(
            icon: Icons.topic_outlined,
            title: 'Gestionar Temas y Niveles',
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (context) => const ManageTopicsScreen()));
            },
          ),
          _ActionCard(
            icon: Icons.people_outline,
            title: 'Gestionar Usuarios',
            onTap: () { /* TODO: Navegar a la pantalla de gestión de usuarios */ },
          ),
        ],
      ),
    );
  }
}

// Widget auxiliar para las tarjetas de acción
class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _ActionCard({required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 50, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
