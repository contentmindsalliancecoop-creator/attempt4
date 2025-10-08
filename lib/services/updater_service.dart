// lib/services/updater_service.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:open_file_plus/open_file_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class UpdaterService {
  final String githubUser;
  final String githubRepo;
  final Dio _dio = Dio();

  UpdaterService(this.githubUser, this.githubRepo);

  Future<void> check(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Buscando actualizaciones...')),
    );

    try {
      final apiUrl = 'https://api.github.com/repos/$githubUser/$githubRepo/releases/latest';
      final response = await _dio.get(apiUrl);

      if (response.statusCode != 200) throw Exception('No se pudo conectar a GitHub.');

      final releaseInfo = response.data as Map<String, dynamic>;
      final remoteVersion = (releaseInfo['tag_name'] as String? ?? '').replaceAll('v', '');
      final pkg = await PackageInfo.fromPlatform();
      final installedVersion = pkg.version;

      if (_isVersionGreater(remoteVersion, installedVersion)) {
        final apkAsset = (releaseInfo['assets'] as List).firstWhere(
              (asset) => asset['name'].endsWith('.apk'),
          orElse: () => null,
        );

        if (apkAsset == null) throw Exception('No se encontró un archivo APK en el último release.');

        final downloadUrl = apkAsset['browser_download_url'];
        final notes = releaseInfo['body'] as String? ?? 'Notas no disponibles.';

        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        final wantsToUpdate = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            title: Text('Actualización disponible: v$remoteVersion'),
            content: SingleChildScrollView(child: Text(notes)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Luego')),
              ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Actualizar ahora')),
            ],
          ),
        );

        if (wantsToUpdate == true) {
          await _downloadAndInstall(context, downloadUrl, 'v$remoteVersion.apk');
        }
      } else {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ya tienes la última versión instalada.')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al buscar actualizaciones: ${e.toString()}')),
      );
    }
  }

  Future<void> _downloadAndInstall(BuildContext context, String url, String fileName) async {
    // 1. Solicitar permisos de almacenamiento
    var status = await Permission.storage.status;
    if (!status.isGranted) {
      status = await Permission.storage.request();
      if (!status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Se necesita permiso de almacenamiento para descargar la actualización.')),
        );
        return;
      }
    }
    
    try {
      final Directory? dir = await getExternalStorageDirectory();
      if (dir == null) throw Exception('No se pudo acceder al almacenamiento.');
      final String savePath = '${dir.path}/$fileName';

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          title: Text('Descargando actualización...'),
          content: Center(child: CircularProgressIndicator()),
        ),
      );

      await _dio.download(url, savePath);

      Navigator.pop(context); // Cierra el diálogo de progreso
      final result = await OpenFile.open(savePath);

      if (result.type != ResultType.done) {
        throw Exception('No se pudo abrir el archivo de instalación: ${result.message}');
      }
    } catch (e) {
      if (Navigator.of(context).canPop()) Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error durante la descarga: ${e.toString()}')),
      );
    }
  }

  bool _isVersionGreater(String newVersion, String oldVersion) {
    final newParts = newVersion.split('.').map(int.parse).toList();
    final oldParts = oldVersion.split('.').map(int.parse).toList();
    final maxLength = newParts.length > oldParts.length ? newParts.length : oldParts.length;

    for (int i = 0; i < maxLength; i++) {
      final newPart = i < newParts.length ? newParts[i] : 0;
      final oldPart = i < oldParts.length ? oldParts[i] : 0;
      if (newPart > oldPart) return true;
      if (newPart < oldPart) return false;
    }
    return false;
  }
}
