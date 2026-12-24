import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../widgets/common.dart';

/// Écran de prise de photo, repris du TP4 (CameraController + CameraPreview)
/// et amélioré : caméra arrière, flash, cadre de visée, nom de la cible.
///
/// Renvoie le chemin de la photo prise avec Navigator.pop(context, chemin).
class CameraScreen extends StatefulWidget {
  final String targetName;
  const CameraScreen({super.key, required this.targetName});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  CameraController? _controller;
  late Future<void> _initializeControllerFuture;
  bool _flash = false;
  bool _taking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeControllerFuture = _initCamera();
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) throw CameraException('no_camera', 'Aucune caméra disponible');
    // On préfère la caméra arrière (pour photographier l'environnement).
    final camera = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );
    final controller = CameraController(camera, ResolutionPreset.medium, enableAudio: false);
    _controller = controller;
    await controller.initialize();
    await controller.setFlashMode(FlashMode.off);
  }

  /// Libère la caméra quand l'application passe en arrière-plan.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      setState(() => _initializeControllerFuture = _initCamera());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null) return;
    setState(() => _flash = !_flash);
    await controller.setFlashMode(_flash ? FlashMode.torch : FlashMode.off);
  }

  Future<void> _takePicture() async {
    final controller = _controller;
    if (controller == null || _taking) return;
    setState(() => _taking = true);
    try {
      await _initializeControllerFuture;
      final image = await controller.takePicture();
      if (_flash) await controller.setFlashMode(FlashMode.off);
      if (!mounted) return;
      Navigator.pop(context, image.path);
    } catch (e) {
      if (mounted) showMessage(context, 'Erreur caméra : $e', error: true);
    } finally {
      if (mounted) setState(() => _taking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          final ready = snapshot.connectionState == ConnectionState.done &&
              _controller != null &&
              _controller!.value.isInitialized;
          if (!snapshot.hasError && !ready) {
            return const Center(child: CircularProgressIndicator(color: Colors.white));
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Impossible d\'ouvrir la caméra.\n${snapshot.error ?? ''}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            );
          }
          return Stack(
            fit: StackFit.expand,
            children: [
              Center(child: CameraPreview(_controller!)),
              // Cadre de visée
              Center(
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white70, width: 3),
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
              ),
              // Barre du haut : fermer, cible, flash
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      _RoundButton(icon: Icons.close, onTap: () => Navigator.pop(context)),
                      Expanded(
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Cherche : ${widget.targetName}',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ),
                      _RoundButton(icon: _flash ? Icons.flash_on : Icons.flash_off, onTap: _toggleFlash),
                    ],
                  ),
                ),
              ),
              // Bouton de capture
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 28),
                    child: GestureDetector(
                      onTap: _takePicture,
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 5),
                        ),
                        padding: const EdgeInsets.all(5),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _taking ? Colors.grey : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      shape: const CircleBorder(),
      child: IconButton(icon: Icon(icon, color: Colors.white), onPressed: onTap),
    );
  }
}
