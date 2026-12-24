"""Accès aux données (Firebase Firestore).

Structure dans Firestore :

  users/{uid}
      firstName, lastName, email, createdAt      <- écrits par l'appli à l'inscription
      totalPoints, gamesPlayed, gamesWon,
      currentStreak, bestStreak, badges[], stats{}, lastPlayedAt
                                                 <- écrits UNIQUEMENT par le serveur
  users/{uid}/history/{partieId}
      gameId, gameName, targetId, targetName, attempts,
      score, won, timed, duration, date

Si aucune clé de service Firebase n'est trouvée, un stockage en mémoire
(MemoryStore) est utilisé : pratique pour tester le serveur seul.
"""
import copy
import logging
import os
import threading
from datetime import datetime, timezone
from pathlib import Path

from .badges import earned_badges

log = logging.getLogger("store")

CREDENTIALS = os.getenv(
    "FIREBASE_CREDENTIALS",
    str(Path(__file__).resolve().parent.parent / "serviceAccountKey.json"),
)


def apply_result(user: dict, result: dict) -> tuple[dict, list[str]]:
    """Calcule les nouvelles statistiques d'un joueur après une partie.

    Renvoie (champs à mettre à jour, nouveaux badges)."""
    user = copy.deepcopy(user)
    game_id = result["gameId"]

    user["totalPoints"] = user.get("totalPoints", 0) + result["score"]
    user["gamesPlayed"] = user.get("gamesPlayed", 0) + 1
    if result["won"]:
        user["gamesWon"] = user.get("gamesWon", 0) + 1
        user["currentStreak"] = user.get("currentStreak", 0) + 1
    else:
        user["gamesWon"] = user.get("gamesWon", 0)
        user["currentStreak"] = 0
    user["bestStreak"] = max(user.get("bestStreak", 0), user["currentStreak"])

    stats = user.get("stats", {})
    game_stats = stats.get(game_id, {"played": 0, "won": 0, "points": 0})
    game_stats["played"] += 1
    game_stats["won"] += 1 if result["won"] else 0
    game_stats["points"] += result["score"]
    stats[game_id] = game_stats
    user["stats"] = stats

    old_badges = set(user.get("badges", []))
    new_badges = sorted(earned_badges(user, result) - old_badges)
    user["badges"] = sorted(old_badges | set(new_badges))

    fields = ["totalPoints", "gamesPlayed", "gamesWon", "currentStreak",
              "bestStreak", "stats", "badges"]
    return {k: user[k] for k in fields}, new_badges


class FirestoreStore:
    def __init__(self, credentials_path: str) -> None:
        import firebase_admin
        from firebase_admin import credentials, firestore

        if not firebase_admin._apps:
            firebase_admin.initialize_app(credentials.Certificate(credentials_path))
        self._fs = firestore
        self.db = firestore.client()
        log.info("Firestore connecté.")

    def record_game(self, uid: str, result: dict) -> dict:
        """Enregistre une partie + met à jour le joueur dans une transaction
        (pas de points perdus si deux parties se terminent en même temps)."""
        fs = self._fs
        user_ref = self.db.collection("users").document(uid)
        history_ref = user_ref.collection("history").document()

        @fs.transactional
        def run(transaction):
            snapshot = user_ref.get(transaction=transaction)
            user = snapshot.to_dict() or {}
            updates, new_badges = apply_result(user, result)
            updates["lastPlayedAt"] = fs.SERVER_TIMESTAMP
            transaction.set(user_ref, updates, merge=True)
            transaction.set(history_ref, {**result, "date": fs.SERVER_TIMESTAMP})
            return updates, new_badges

        updates, new_badges = run(self.db.transaction())
        return {"total_points": updates["totalPoints"], "new_badges": new_badges,
                "stats": {k: v for k, v in updates.items() if k != "lastPlayedAt"}}

    def leaderboard(self, limit: int) -> list[dict]:
        query = (self.db.collection("users")
                 .order_by("totalPoints", direction=self._fs.Query.DESCENDING)
                 .limit(limit))
        return [_public_user(doc.id, doc.to_dict()) for doc in query.stream()]

    def history(self, uid: str, limit: int) -> list[dict]:
        query = (self.db.collection("users").document(uid).collection("history")
                 .order_by("date", direction=self._fs.Query.DESCENDING).limit(limit))
        out = []
        for doc in query.stream():
            data = doc.to_dict()
            if data.get("date"):
                data["date"] = data["date"].isoformat()
            out.append({"id": doc.id, **data})
        return out


class MemoryStore:
    """Stockage en mémoire (perdu à l'arrêt du serveur) - mode test."""

    def __init__(self) -> None:
        self.users: dict[str, dict] = {}
        self.histories: dict[str, list[dict]] = {}
        self._lock = threading.Lock()
        log.warning("Pas de clé Firebase : stockage EN MÉMOIRE (mode test).")

    def record_game(self, uid: str, result: dict) -> dict:
        with self._lock:
            user = self.users.setdefault(uid, {"firstName": uid, "lastName": ""})
            updates, new_badges = apply_result(user, result)
            user.update(updates)
            entry = {"id": str(len(self.histories.get(uid, []))), **result,
                     "date": datetime.now(timezone.utc).isoformat()}
            self.histories.setdefault(uid, []).insert(0, entry)
            return {"total_points": updates["totalPoints"], "new_badges": new_badges,
                    "stats": updates}

    def leaderboard(self, limit: int) -> list[dict]:
        users = sorted(self.users.items(), key=lambda kv: kv[1].get("totalPoints", 0), reverse=True)
        return [_public_user(uid, u) for uid, u in users[:limit]]

    def history(self, uid: str, limit: int) -> list[dict]:
        return self.histories.get(uid, [])[:limit]


def _public_user(uid: str, user: dict) -> dict:
    return {
        "uid": uid,
        "firstName": user.get("firstName", ""),
        "lastName": user.get("lastName", ""),
        "totalPoints": user.get("totalPoints", 0),
        "gamesWon": user.get("gamesWon", 0),
        "badges": len(user.get("badges", [])),
    }


def firebase_enabled() -> bool:
    return Path(CREDENTIALS).exists()


def create_store():
    if firebase_enabled():
        return FirestoreStore(CREDENTIALS)
    return MemoryStore()
