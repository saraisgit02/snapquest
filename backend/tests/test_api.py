"""Tests du serveur (sans Firebase, avec le vrai modèle ou AI_MODE=mock).

Lancer depuis le dossier backend :
    python -m pytest tests -v          (si pytest est installé)
ou  python tests/test_api.py
"""
import base64
import os
import sys
from pathlib import Path

BACKEND = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(BACKEND))
os.environ.setdefault("FIREBASE_CREDENTIALS", str(BACKEND / "absent.json"))  # force le mode mémoire

from fastapi.testclient import TestClient  # noqa: E402

from app.games import GAMES  # noqa: E402
from app.main import app  # noqa: E402
from app.sessions import compute_score  # noqa: E402

client = TestClient(app)
AUTH = {"Authorization": "Bearer dev-alice"}
TARGETS = BACKEND / "static" / "targets"


def image_b64(target_id: str) -> str:
    path = next(TARGETS.glob(f"{target_id}.*"))
    return base64.b64encode(path.read_bytes()).decode()


def test_health_and_games():
    assert client.get("/api/health").json()["status"] == "ok"
    games = client.get("/api/games").json()
    assert {g["id"] for g in games} == {"plants", "objects", "signs"}
    assert all(t["image_url"] for g in games for t in g["targets"])


def test_auth_required():
    assert client.post("/api/games/plants/start", json={}).status_code == 401


def test_score_rules():
    game = GAMES["objects"]  # 15 points
    assert compute_score(game, 1, True, False) == 15
    assert compute_score(game, 2, True, False) == 12
    assert compute_score(game, 5, True, False) == 3
    assert compute_score(game, 1, True, True) == 22  # x1.5 arrondi
    assert compute_score(game, 3, False, False) == 0


def test_full_game_flow():
    start = client.post("/api/games/signs/start", json={"timed": False}, headers=AUTH).json()
    sid, target = start["session_id"], start["target"]["id"]

    # on envoie la photo de référence de la cible : l'IA doit la reconnaître
    answer = client.post(f"/api/sessions/{sid}/answer", json={"image": image_b64(target)}, headers=AUTH).json()
    assert "predictions" in answer and answer["attempts"] == 1

    result = client.post(f"/api/sessions/{sid}/finish", json={}, headers=AUTH).json()
    assert result["attempts"] == 1
    assert result["total_points"] == result["score"]
    if result["won"]:
        assert {"first_win", "perfect"} <= {b["id"] for b in result["new_badges"]}

    history = client.get("/api/me/history", headers=AUTH).json()
    assert history[0]["targetId"] == target
    board = client.get("/api/leaderboard").json()
    assert board[0]["uid"] == "alice"

    # on ne peut pas enregistrer deux fois la même partie
    assert client.post(f"/api/sessions/{sid}/finish", json={}, headers=AUTH).status_code == 404


def test_other_user_cannot_use_session():
    sid = client.post("/api/games/plants/start", json={}, headers=AUTH).json()["session_id"]
    bob = {"Authorization": "Bearer dev-bob"}
    assert client.post(f"/api/sessions/{sid}/finish", json={}, headers=bob).status_code == 404


def test_bad_image():
    sid = client.post("/api/games/plants/start", json={}, headers=AUTH).json()["session_id"]
    r = client.post(f"/api/sessions/{sid}/answer", json={"image": "pas-du-base64!"}, headers=AUTH)
    assert r.status_code == 400


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn()
            print("OK  ", name)
