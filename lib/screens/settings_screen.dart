import 'package:flutter/material.dart';
import '../models/settings_data.dart';
import '../services/updater_service.dart'; // <-- 1. Importamos el servicio que creamos
import 'update_password_screen.dart';

class SettingsScreen extends StatefulWidget {
  final SettingsData currentSettings;
  final Function(SettingsData) onSettingsChanged;

  const SettingsScreen({
    super.key,
    required this.currentSettings,
    required this.onSettingsChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late SettingsData _tempSettings;

  @override
  void initState() {
    super.initState();
    _tempSettings = widget.currentSettings.copyWith();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        children: [
          _SettingsSection(
            title: 'Apariencia',
            tiles: [
              ListTile(
                leading: const Icon(Icons.brightness_6_rounded),
                title: const Text('Tema de la aplicación'),
                subtitle: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('Sistema')),
                    ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro')),
                  ],
                  selected: {_tempSettings.themeMode},
                  onSelectionChanged: (newSelection) {
                    setState(() {
                      _tempSettings.themeMode = newSelection.first;
                      widget.onSettingsChanged(_tempSettings);
                    });
                  },
                ),
              ),
            ],
          ),
          _SettingsSection(
            title: 'Aplicación',
            tiles: [
              ListTile(
                leading: const Icon(Icons.security_update_good_rounded),
                title: const Text('Buscar actualizaciones'),
                subtitle: const Text('Revisa si hay una nueva versión disponible.'),
                onTap: () {
                  // 2. Al presionar, creamos una instancia de nuestro servicio
                  final updater = UpdaterService(
                    'contentmindsalliancecoop-creator', // Tu usuario de GitHub
                    'attempt4',                         // Tu repositorio
                  );
                  // 3. Llamamos a la función que inicia la comprobación
                  updater.check(context);
                },
              ),
            ],
          ),
          _SettingsSection(
            title: 'Seguridad',
            tiles: [
              ListTile(
                leading: const Icon(Icons.password_rounded),
                title: const Text('Cambiar contraseña'),
                onTap: () {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (context) => const UpdatePasswordScreen(),
                  ));
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Widget auxiliar para las secciones
class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> tiles;
  const _SettingsSection({required this.title, required this.tiles});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const Divider(),
          ...tiles,
        ],
      ),
    );
  }
}

