import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Gestion des permissions du téléphone avec permission_handler.
class PermissionService {
  /// Demande l'accès à la caméra. Si l'utilisateur l'a refusé définitivement,
  /// on lui propose d'ouvrir les paramètres du téléphone.
  static Future<bool> ensureCamera(BuildContext context) async {
    final status = await Permission.camera.request();
    if (status.isGranted || status.isLimited) return true;
    if (!context.mounted) return false;

    if (status.isPermanentlyDenied) {
      final open = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.no_photography_outlined, size: 40),
          title: const Text('Caméra bloquée'),
          content: const Text(
            'SnapQuest a besoin de la caméra pour jouer. '
            'Autorise-la dans les paramètres du téléphone.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Paramètres')),
          ],
        ),
      );
      if (open == true) await openAppSettings();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permission caméra refusée : impossible de prendre une photo.')),
      );
    }
    return false;
  }

  /// Android 13+ : il faut demander la permission d'afficher des notifications.
  static Future<void> requestNotifications() async {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
  }
}
