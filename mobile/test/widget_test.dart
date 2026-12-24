import 'package:flutter_test/flutter_test.dart';
import 'package:snapquest/models/game.dart';
import 'package:snapquest/screens/auth/validators.dart';
import 'package:snapquest/services/user_service.dart';
import 'package:snapquest/models/app_user.dart';

void main() {
  group('Validators', () {
    test('email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('pas-un-email'), isNotNull);
      expect(Validators.email('etudiant@usthb.dz'), isNull);
    });

    test('mot de passe', () {
      expect(Validators.password('123'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });
  });

  test('Game.fromJson lit la réponse du serveur', () {
    final game = Game.fromJson({
      'id': 'plants',
      'name': 'Chasse aux plantes',
      'description': '...',
      'icon': 'local_florist',
      'color': '#2E7D32',
      'points': 10,
      'max_attempts': 5,
      'time_limit': 90,
      'targets': [
        {'id': 'rose', 'name': 'Rose', 'image_url': '/static/targets/rose.jpg'},
      ],
    });
    expect(game.targets.single.name, 'Rose');
    expect(game.points, 10);
  });

  test('rang : les joueurs à égalité ont le même rang', () {
    AppUser player(String uid, int points) =>
        AppUser(uid: uid, firstName: uid, lastName: '', email: '', totalPoints: points);
    final players = [player('a', 50), player('b', 30), player('c', 30), player('d', 10)];
    expect(UserService.rankOf('a', players), 1);
    expect(UserService.rankOf('b', players), 2);
    expect(UserService.rankOf('c', players), 2);
    expect(UserService.rankOf('d', players), 4);
  });
}
