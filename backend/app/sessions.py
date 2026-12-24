"""Logique des jeux : parties en cours et calcul des points.

Une "session" = une partie en cours. Elle est gardée en mémoire sur le serveur :
le client ne peut donc pas tricher sur le nombre de tentatives, le temps ou
les points (tout est calculé ici).
"""
import random
import threading
import time
import uuid
from dataclasses import dataclass, field

SESSION_TTL = 30 * 60          # une partie abandonnée est oubliée après 30 min
UPLOAD_GRACE = 5               # secondes de tolérance pour l'envoi de la photo
TIMED_BONUS = 1.5              # +50 % en défi chronométré


@dataclass
class Session:
    uid: str
    game: dict
    target: dict
    timed: bool
    id: str = field(default_factory=lambda: uuid.uuid4().hex)
    started_at: float = field(default_factory=time.time)
    attempts: int = 0
    won: bool = False
    finished: bool = False
    saved: bool = False

    @property
    def elapsed(self) -> float:
        return time.time() - self.started_at

    @property
    def attempts_left(self) -> int:
        return self.game["max_attempts"] - self.attempts

    @property
    def time_over(self) -> bool:
        return self.timed and self.elapsed > self.game["time_limit"] + UPLOAD_GRACE


def compute_score(game: dict, attempts: int, won: bool, timed: bool) -> int:
    """Points gagnés :
      - perdu                     -> 0
      - 1re tentative             -> 100 % des points du jeu
      - chaque tentative en plus  -> -20 % (minimum 20 %)
      - défi chronométré réussi   -> x1.5
    """
    if not won:
        return 0
    factor = max(0.2, 1 - 0.2 * (attempts - 1))
    score = game["points"] * factor
    if timed:
        score *= TIMED_BONUS
    return round(score)


class SessionManager:
    def __init__(self) -> None:
        self._sessions: dict[str, Session] = {}
        self._lock = threading.Lock()

    def start(self, uid: str, game: dict, timed: bool, exclude: str | None = None) -> Session:
        candidates = [t for t in game["targets"] if t["id"] != exclude] or game["targets"]
        session = Session(uid=uid, game=game, target=random.choice(candidates), timed=timed)
        with self._lock:
            self._cleanup()
            self._sessions[session.id] = session
        return session

    def get(self, session_id: str, uid: str) -> Session | None:
        with self._lock:
            session = self._sessions.get(session_id)
        if session is None or session.uid != uid:
            return None
        return session

    def remove(self, session_id: str) -> None:
        with self._lock:
            self._sessions.pop(session_id, None)

    def _cleanup(self) -> None:
        now = time.time()
        for sid in [s for s, v in self._sessions.items() if now - v.started_at > SESSION_TTL]:
            del self._sessions[sid]
