import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../models/game.dart';
import '../models/game_session.dart';
import 'app_settings.dart';

class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;
}

/// Communication avec le serveur Backend : requêtes HTTP au format JSON.
///
/// Chaque requête contient le jeton Firebase de l'utilisateur
/// (en-tête "Authorization: Bearer ...") : le serveur sait ainsi qui joue.
class ApiService {
  final AppSettings settings;
  static const _timeout = Duration(seconds: 40);

  ApiService(this.settings);

  String get baseUrl => settings.serverUrl;

  /// URL complète d'une image servie par le serveur.
  String? imageUrl(String? path) => path == null ? null : '$baseUrl$path';

  Future<Map<String, String>> _headers() async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> _send(Future<http.Response> Function(Map<String, String> headers) request) async {
    try {
      final response = await request(await _headers()).timeout(_timeout);
      final body = response.body.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode >= 200 && response.statusCode < 300) return body;
      final detail = body is Map ? body['detail'] : null;
      throw ApiException(detail?.toString() ?? 'Erreur serveur (${response.statusCode})');
    } on SocketException {
      throw ApiException('Serveur injoignable ($baseUrl). Vérifiez l\'adresse dans les réglages.');
    } on TimeoutException {
      throw const ApiException('Le serveur met trop de temps à répondre.');
    } on http.ClientException {
      throw ApiException('Serveur injoignable ($baseUrl).');
    }
  }

  Future<dynamic> _get(String path) =>
      _send((headers) => http.get(Uri.parse('$baseUrl$path'), headers: headers));

  Future<dynamic> _post(String path, Map<String, dynamic> body) => _send(
        (headers) => http.post(Uri.parse('$baseUrl$path'), headers: headers, body: jsonEncode(body)),
      );

  // ------------------------------------------------------------------ API

  Future<Map<String, dynamic>> health() async =>
      Map<String, dynamic>.from(await _get('/api/health') as Map);

  Future<List<Game>> getGames() async {
    final data = await _get('/api/games') as List;
    return data.map((g) => Game.fromJson(g as Map<String, dynamic>)).toList();
  }

  Future<List<BadgeInfo>> getBadges() async {
    final data = await _get('/api/badges') as List;
    return data.map((b) => BadgeInfo.fromJson(b as Map<String, dynamic>)).toList();
  }

  Future<GameSession> startGame(String gameId, {bool timed = false, String? excludeTarget}) async {
    final data = await _post('/api/games/$gameId/start', {
      'timed': timed,
      'exclude_target': excludeTarget,
    });
    return GameSession.fromJson(data as Map<String, dynamic>);
  }

  /// Envoie la photo (encodée en base64 dans le JSON) pour validation par l'IA.
  Future<AnswerResult> answer(String sessionId, File photo) async {
    final bytes = await photo.readAsBytes();
    final data = await _post('/api/sessions/$sessionId/answer', {
      'image': base64Encode(bytes),
    });
    return AnswerResult.fromJson(data as Map<String, dynamic>);
  }

  /// Termine la partie : le serveur calcule le score et l'enregistre dans Firebase.
  Future<GameResult> finish(String sessionId, {bool abandon = false}) async {
    final data = await _post('/api/sessions/$sessionId/finish', {'abandon': abandon});
    return GameResult.fromJson(data as Map<String, dynamic>);
  }
}
