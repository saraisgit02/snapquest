import 'dart:async';
import 'dart:io';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../models/game_session.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../services/permission_service.dart';
import '../services/sound_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'camera_screen.dart';

/// Déroulement d'une partie :
///  1. le serveur tire une cible au hasard (nom + image affichés) ;
///  2. le joueur prend une photo -> envoyée au serveur -> classée par l'IA ;
///  3. bonne réponse : son de réussite + confettis + points ;
///     mauvaise réponse : son d'erreur, on montre ce que l'IA a vu, nouvel essai ;
///  4. fin de partie : le serveur enregistre le score dans Firebase.
class GameScreen extends StatefulWidget {
  final Game game;
  final bool timed;

  const GameScreen({super.key, required this.game, required this.timed});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final ApiService _api = context.read<ApiService>();
  final _confetti = ConfettiController(duration: const Duration(seconds: 2));

  GameSession? _session;
  String? _startError;
  File? _photo;
  AnswerResult? _lastAnswer;
  bool _analyzing = false;
  bool _saved = false; // résultat enregistré sur le serveur
  int _attemptsLeft = 0;

  Timer? _timer;
  int _remaining = 0;

  @override
  void initState() {
    super.initState();
    _startSession();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _confetti.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ logique

  Future<void> _startSession({String? exclude}) async {
    _timer?.cancel();
    setState(() {
      _session = null;
      _startError = null;
      _photo = null;
      _lastAnswer = null;
      _saved = false;
    });
    try {
      final session = await _api.startGame(widget.game.id, timed: widget.timed, excludeTarget: exclude);
      if (!mounted) return;
      setState(() {
        _session = session;
        _attemptsLeft = session.maxAttempts;
        _remaining = session.timeLimit ?? 0;
      });
      if (session.timed) _startTimer();
    } catch (e) {
      if (mounted) setState(() => _startError = e.toString());
    }
  }

  /// Chronomètre (défi chronométré) : un "thread" Timer qui décrémente chaque seconde.
  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _remaining--);
      if (_remaining <= 0) {
        timer.cancel();
        if (!_analyzing && !_saved) {
          SoundService.error();
          _finishGame();
        }
      }
    });
  }

  Future<void> _takePhoto({bool fromGallery = false}) async {
    final session = _session;
    if (session == null || _analyzing || _saved) return;

    String? path;
    if (fromGallery) {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
      path = picked?.path;
    } else {
      if (!await PermissionService.ensureCamera(context)) return;
      if (!mounted) return;
      path = await Navigator.push<String>(
        context,
        MaterialPageRoute(builder: (_) => CameraScreen(targetName: session.target.name)),
      );
    }
    if (path == null || !mounted) return;
    await _submit(File(path));
  }

  Future<void> _submit(File photo) async {
    setState(() {
      _photo = photo;
      _analyzing = true;
      _lastAnswer = null;
    });
    try {
      final answer = await _api.answer(_session!.sessionId, photo);
      if (!mounted) return;
      setState(() {
        _lastAnswer = answer;
        _attemptsLeft = answer.attemptsLeft;
        _analyzing = false;
      });
      if (answer.correct) {
        SoundService.success();
        _confetti.play();
        await _finishGame();
      } else {
        SoundService.error();
        // Fin si plus d'essais, ou si le chrono s'est terminé pendant l'analyse.
        final timeUp = _session!.timed && _remaining <= 0;
        if (answer.gameOver || timeUp) await _finishGame();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _analyzing = false);
      showMessage(context, e.toString(), error: true);
    }
  }

  /// Le serveur calcule le score et l'enregistre (Firebase). Le classement et
  /// l'accueil se mettent à jour automatiquement grâce aux streams Firestore.
  Future<void> _finishGame({bool abandon = false}) async {
    if (_saved || _session == null) return;
    _timer?.cancel();
    setState(() => _saved = true);
    try {
      final result = await _api.finish(_session!.sessionId, abandon: abandon);
      if (abandon || !mounted) return;
      _notify(result);
      await _showResultDialog(result);
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  void _notify(GameResult result) {
    final target = _session!.target.name;
    if (result.won) {
      NotificationService.show(
        'Bravo ! +${result.score} points 🎉',
        'Tu as trouvé : $target. Total : ${result.totalPoints} pts',
      );
    }
    for (final badge in result.newBadges) {
      NotificationService.show('Nouveau badge : ${badge.name} 🏅', badge.description);
    }
  }

  Future<void> _showResultDialog(GameResult result) async {
    final playAgain = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ResultDialog(result: result, targetName: _session!.target.name),
    );
    if (!mounted) return;
    if (playAgain == true) {
      _startSession(exclude: _session?.target.id);
    } else {
      Navigator.pop(context);
    }
  }

  /// Quitter une partie en cours = abandon (enregistré si au moins un essai).
  Future<void> _confirmQuit() async {
    final quit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Abandonner la partie ?'),
        content: const Text('La partie sera comptée comme perdue (0 point).'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Continuer')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Abandonner')),
        ],
      ),
    );
    if (quit != true || !mounted) return;
    final session = _session;
    if (session != null && (_attemptsLeft < session.maxAttempts || session.timed)) {
      await _finishGame(abandon: true);
    }
    if (mounted) Navigator.pop(context);
  }

  // ------------------------------------------------------------ interface

  @override
  Widget build(BuildContext context) {
    final color = widget.game.color;
    final inProgress = _session != null && !_saved;

    return PopScope(
      canPop: !inProgress,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmQuit();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: color,
          foregroundColor: Colors.white,
          titleTextStyle: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
          title: Text(widget.game.name),
          actions: [
            if (widget.timed && _session != null)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Row(
                  children: [
                    const Icon(Icons.timer, size: 20),
                    const SizedBox(width: 4),
                    Text('${_remaining.clamp(0, 999)} s',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  ],
                ),
              ),
          ],
        ),
        body: Stack(
          children: [
            _buildBody(color),
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confetti,
                blastDirectionality: BlastDirectionality.explosive,
                numberOfParticles: 30,
                colors: const [AppColors.accent, AppColors.primary, AppColors.success, Colors.pink],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(Color color) {
    if (_startError != null) {
      return ErrorView(message: _startError!, onRetry: _startSession);
    }
    final session = _session;
    if (session == null) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // ---- Mission
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text('TA MISSION',
                  style: TextStyle(color: color, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
              const SizedBox(height: 12),
              TargetImage(
                url: _api.imageUrl(session.target.imageUrl),
                fallbackIcon: widget.game.iconData,
                size: 170,
              ),
              const SizedBox(height: 14),
              Text(
                session.target.name,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text('Trouve-la autour de toi et prends-la en photo !',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < session.maxAttempts; i++)
                    Icon(
                      i < _attemptsLeft ? Icons.favorite : Icons.favorite_border,
                      color: Colors.redAccent,
                      size: 22,
                    ),
                  const SizedBox(width: 12),
                  Chip(
                    avatar: const Icon(Icons.star, color: AppColors.accent, size: 18),
                    label: Text('${session.points}${session.timed ? ' x1.5' : ''} pts'),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              if (session.timed && session.timeLimit != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (_remaining / session.timeLimit!).clamp(0.0, 1.0),
                    minHeight: 8,
                    color: _remaining <= 10 ? AppColors.error : AppColors.accent,
                    backgroundColor: Colors.grey.shade200,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ---- Dernière photo + analyse
        if (_photo != null) _PhotoPreview(photo: _photo!, analyzing: _analyzing),
        if (_lastAnswer != null && !_lastAnswer!.correct) ...[
          const SizedBox(height: 16),
          _FeedbackCard(answer: _lastAnswer!),
        ],
        const SizedBox(height: 20),

        // ---- Actions
        if (!_saved) ...[
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: color),
            onPressed: _analyzing ? null : () => _takePhoto(),
            icon: const Icon(Icons.photo_camera),
            label: Text(_photo == null ? 'Prendre une photo' : 'Réessayer'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _analyzing ? null : () => _takePhoto(fromGallery: true),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Choisir dans la galerie'),
          ),
        ],
      ],
    );
  }
}

class _PhotoPreview extends StatelessWidget {
  final File photo;
  final bool analyzing;
  const _PhotoPreview({required this.photo, required this.analyzing});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.file(photo, height: 220, width: double.infinity, fit: BoxFit.cover),
          if (analyzing)
            Container(
              height: 220,
              color: Colors.black45,
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 12),
                  Text('L\'IA analyse ta photo...',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Explique pourquoi la photo a été refusée : ce que l'IA a reconnu.
class _FeedbackCard extends StatelessWidget {
  final AnswerResult answer;
  const _FeedbackCard({required this.answer});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.error.withValues(alpha: 0.06),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.close_rounded, color: AppColors.error),
              const SizedBox(width: 8),
              Expanded(child: Text(answer.message, style: const TextStyle(fontWeight: FontWeight.w600))),
            ],
          ),
          if (answer.predictions.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Ce que l\'IA a reconnu :', style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 8),
            for (final p in answer.predictions)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    SizedBox(width: 120, child: Text(p.name, overflow: TextOverflow.ellipsis)),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: p.confidence,
                          minHeight: 8,
                          backgroundColor: Colors.grey.shade200,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${(p.confidence * 100).round()} %'),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 4),
          Text(
            answer.gameOver
                ? 'Plus de tentatives.'
                : 'Encore ${answer.attemptsLeft} tentative${answer.attemptsLeft > 1 ? 's' : ''}.',
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _ResultDialog extends StatelessWidget {
  final GameResult result;
  final String targetName;
  const _ResultDialog({required this.result, required this.targetName});

  @override
  Widget build(BuildContext context) {
    final won = result.won;
    return AlertDialog(
      icon: Icon(
        won ? Icons.emoji_events : Icons.sentiment_dissatisfied,
        size: 56,
        color: won ? AppColors.accent : AppColors.textMuted,
      ),
      title: Text(won ? 'Bravo !' : 'Perdu...', textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            won
                ? 'Tu as trouvé « $targetName » en ${result.attempts} tentative${result.attempts > 1 ? 's' : ''} '
                    '(${result.duration.round()} s).'
                : 'La cible était « $targetName ». Retente ta chance !',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            '+${result.score} pts',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: won ? AppColors.success : AppColors.textMuted,
            ),
          ),
          Text('Total : ${result.totalPoints} pts', style: const TextStyle(color: AppColors.textMuted)),
          for (final badge in result.newBadges) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(badge.iconData, color: AppColors.accent),
                  const SizedBox(width: 10),
                  Expanded(child: Text('Nouveau badge : ${badge.name}')),
                ],
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Retour aux jeux')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Rejouer')),
      ],
    );
  }
}
