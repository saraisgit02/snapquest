import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/history_entry.dart';
import '../services/user_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Historique des parties : jeu, cible, date, nombre de tentatives, score.
class HistoryScreen extends StatefulWidget {
  final String uid;
  const HistoryScreen({super.key, required this.uid});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final Stream<List<HistoryEntry>> _stream;
  static final _dateFormat = DateFormat('dd/MM/yyyy • HH:mm');

  @override
  void initState() {
    super.initState();
    _stream = context.read<UserService>().historyStream(widget.uid);
  }

  static IconData _iconFor(String gameId) => switch (gameId) {
        'plants' => Icons.local_florist,
        'objects' => Icons.chair,
        'signs' => Icons.traffic,
        _ => Icons.sports_esports,
      };

  static Color _colorFor(String gameId) => switch (gameId) {
        'plants' => const Color(0xFF2E7D32),
        'objects' => const Color(0xFF1565C0),
        'signs' => const Color(0xFFC62828),
        _ => AppColors.primary,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historique')),
      body: StreamBuilder<List<HistoryEntry>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Erreur : ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final entries = snapshot.data!;
          if (entries.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history_toggle_off, size: 64, color: AppColors.textMuted),
                  SizedBox(height: 12),
                  Text('Aucune partie jouée pour le moment.'),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            itemCount: entries.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final e = entries[i];
              final color = _colorFor(e.gameId);
              return AppCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: color.withValues(alpha: 0.12),
                      child: Icon(_iconFor(e.gameId), color: color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(e.targetName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                              ),
                              if (e.timed) ...[
                                const SizedBox(width: 6),
                                const Icon(Icons.timer, size: 16, color: AppColors.accent),
                              ],
                            ],
                          ),
                          Text(e.gameName, style: TextStyle(color: color, fontSize: 13)),
                          Text(
                            '${e.date != null ? _dateFormat.format(e.date!) : '...'}'
                            ' • ${e.attempts} tentative${e.attempts > 1 ? 's' : ''}',
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        Text(
                          '+${e.score}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: e.won ? AppColors.success : AppColors.textMuted,
                          ),
                        ),
                        Text(e.won ? 'Gagné' : 'Perdu',
                            style: TextStyle(
                                fontSize: 12, color: e.won ? AppColors.success : AppColors.error)),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
