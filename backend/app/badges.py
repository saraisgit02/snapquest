"""Badges (récompenses) débloqués par les joueurs."""

BADGES = [
    {"id": "first_win", "name": "Premier pas", "description": "Gagner sa première partie", "icon": "emoji_events"},
    {"id": "perfect", "name": "Œil de lynx", "description": "Trouver la cible du premier coup", "icon": "visibility"},
    {"id": "speed", "name": "Éclair", "description": "Trouver une cible en moins de 15 secondes", "icon": "bolt"},
    {"id": "timed_win", "name": "Contre la montre", "description": "Gagner un défi chronométré", "icon": "timer"},
    {"id": "streak_3", "name": "En série", "description": "Gagner 3 parties d'affilée", "icon": "local_fire_department"},
    {"id": "plants_5", "name": "Botaniste", "description": "Trouver 5 plantes", "icon": "local_florist"},
    {"id": "objects_5", "name": "Détective", "description": "Trouver 5 objets", "icon": "search"},
    {"id": "signs_5", "name": "As du volant", "description": "Trouver 5 panneaux", "icon": "traffic"},
    {"id": "explorer", "name": "Explorateur", "description": "Gagner au moins une fois à chaque jeu", "icon": "explore"},
    {"id": "points_100", "name": "Centurion", "description": "Atteindre 100 points", "icon": "star"},
    {"id": "points_500", "name": "Légende", "description": "Atteindre 500 points", "icon": "workspace_premium"},
]

BADGES_BY_ID = {b["id"]: b for b in BADGES}


def earned_badges(user: dict, result: dict) -> set[str]:
    """Liste des badges mérités compte tenu des statistiques À JOUR du joueur
    et du résultat de la partie qui vient de se terminer."""
    stats = user.get("stats", {})
    won = lambda game_id: stats.get(game_id, {}).get("won", 0)  # noqa: E731

    earned = set()
    if user.get("gamesWon", 0) >= 1:
        earned.add("first_win")
    if result["won"] and result["attempts"] == 1:
        earned.add("perfect")
    if result["won"] and result["duration"] <= 15:
        earned.add("speed")
    if result["won"] and result["timed"]:
        earned.add("timed_win")
    if user.get("bestStreak", 0) >= 3:
        earned.add("streak_3")
    if won("plants") >= 5:
        earned.add("plants_5")
    if won("objects") >= 5:
        earned.add("objects_5")
    if won("signs") >= 5:
        earned.add("signs_5")
    if all(won(g) >= 1 for g in ("plants", "objects", "signs")):
        earned.add("explorer")
    if user.get("totalPoints", 0) >= 100:
        earned.add("points_100")
    if user.get("totalPoints", 0) >= 500:
        earned.add("points_500")
    return earned
