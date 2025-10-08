import 'package:flutter/material.dart';

// La clase SettingsData ahora vive en su propio archivo para evitar errores.
class SettingsData {
  ThemeMode themeMode;
  // Puedes añadir más ajustes aquí en el futuro (ej: sonido, vibración)

  SettingsData({
    this.themeMode = ThemeMode.system,
  });

  /// Crea una copia de los ajustes con la posibilidad de modificar algunos valores.
  SettingsData copyWith({
    ThemeMode? themeMode,
  }) {
    return SettingsData(
      themeMode: themeMode ?? this.themeMode,
    );
  }
}
