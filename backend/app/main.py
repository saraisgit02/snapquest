"""Serveur Backend du projet (FastAPI).

Lancer :   uvicorn app.main:app --host 0.0.0.0 --port 8000
Doc auto : http://localhost:8000/docs  (permet de tester chaque API)

Toutes les échanges se font en JSON. Les images sont envoyées encodées en
base64 dans le champ "image".
"""
import base64
import binascii
import logging
import os
import threading
from contextlib import asynccontextmanager

from fastapi import Depends, FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel

from .auth import current_user
from .badges import BADGES, BADGES_BY_ID
from .classifier import classify_for_game, create_classifier
from .games import GAMES, TARGETS_DIR, public_game, public_target
from .sessions import SessionManager, compute_score
from .store import create_store, firebase_enabled

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(name)s: %(message)s")
log = logging.getLogger("api")

MIN_CONFIDENCE = float(os.getenv("MIN_CONFIDENCE", "0.30"))
MAX_IMAGE_BYTES = 8 * 1024 * 1024

classifier = create_classifier()
store = create_store()
sessions = SessionManager()


@asynccontextmanager
async def lifespan(_app: FastAPI):
    # Le modèle IA est chargé en arrière-plan : le serveur répond tout de suite.
    threading.Thread(target=classifier.load, daemon=True).start()
    yield


app = FastAPI(title="SnapQuest API", version="1.0", lifespan=lifespan)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])
TARGETS_DIR.mkdir(parents=True, exist_ok=True)
app.mount("/static", StaticFiles(directory=TARGETS_DIR.parent), name="static")


# ---------------------------------------------------------------- modèles JSON
class ImageRequest(BaseModel):
    image: str                    # image JPEG/PNG encodée en base64


class ClassifyRequest(ImageRequest):
    game_id: str


class StartRequest(BaseModel):
    timed: bool = False           # défi chronométré ?
    exclude_target: str | None = None   # évite de retomber sur la même cible


class FinishRequest(BaseModel):
    abandon: bool = False


# ---------------------------------------------------------------- utilitaires
def get_game(game_id: str) -> dict:
    game = GAMES.get(game_id)
    if game is None:
        raise HTTPException(status_code=404, detail="Jeu introuvable")
    return game


def decode_image(data: str) -> bytes:
    if "," in data[:100]:                 # accepte aussi "data:image/jpeg;base64,..."
        data = data.split(",", 1)[1]
    try:
        raw = base64.b64decode(data, validate=True)
    except (binascii.Error, ValueError):
        raise HTTPException(status_code=400, detail="Image base64 invalide")
    if not raw or len(raw) > MAX_IMAGE_BYTES:
        raise HTTPException(status_code=413, detail="Image vide ou trop lourde (max 8 Mo)")
    return raw


def run_model(game: dict, image: bytes) -> list[dict]:
    try:
        return classify_for_game(classifier, game, image, top_k=None)
    except Exception as exc:
        log.exception("Erreur de classification")
        raise HTTPException(status_code=422, detail=f"Image illisible : {exc}")


# ---------------------------------------------------------------- API
@app.get("/api/health")
def health():
    """État du serveur (utile pour tester la connexion depuis l'appli)."""
    return {
        "status": "ok",
        "ai_ready": classifier.ready,
        "ai_model": type(classifier).__name__,
        "firebase": firebase_enabled(),
    }


@app.get("/api/games")
def list_games():
    """Liste des jeux disponibles."""
    return [public_game(g) for g in GAMES.values()]


@app.get("/api/games/{game_id}")
def game_details(game_id: str):
    return public_game(get_game(game_id))


@app.get("/api/badges")
def list_badges():
    """Catalogue de tous les badges (débloqués ou non)."""
    return BADGES


@app.post("/api/classify")
def classify(body: ClassifyRequest, uid: str = Depends(current_user)):
    """Soumettre une image pour classification (sans jouer)."""
    game = get_game(body.game_id)
    predictions = run_model(game, decode_image(body.image))
    return {"predictions": predictions[:5]}


@app.post("/api/games/{game_id}/start")
def start_game(game_id: str, body: StartRequest, uid: str = Depends(current_user)):
    """Démarre une partie : le serveur tire au sort la cible à trouver."""
    game = get_game(game_id)
    session = sessions.start(uid, game, body.timed, body.exclude_target)
    return {
        "session_id": session.id,
        "game": {"id": game["id"], "name": game["name"], "color": game["color"]},
        "target": public_target(session.target),
        "points": game["points"],
        "max_attempts": game["max_attempts"],
        "timed": session.timed,
        "time_limit": game["time_limit"] if session.timed else None,
    }


@app.post("/api/sessions/{session_id}/answer")
def answer(session_id: str, body: ImageRequest, uid: str = Depends(current_user)):
    """Valider une réponse : la photo est classée par l'IA et comparée à la cible."""
    session = sessions.get(session_id, uid)
    if session is None:
        raise HTTPException(status_code=404, detail="Partie introuvable ou expirée")
    if session.finished:
        raise HTTPException(status_code=409, detail="Partie déjà terminée")

    target = session.target
    if session.time_over:
        session.finished = True
        return {
            "correct": False, "time_over": True, "game_over": True,
            "attempts": session.attempts, "attempts_left": session.attempts_left,
            "predictions": [], "message": "Temps écoulé !",
        }

    predictions = run_model(session.game, decode_image(body.image))
    session.attempts += 1
    best = predictions[0]
    target_conf = next((p["confidence"] for p in predictions if p["label"] == target["id"]), 0.0)
    correct = best["label"] == target["id"] and best["confidence"] >= MIN_CONFIDENCE

    if correct:
        session.won = True
        session.finished = True
        message = f"Bravo ! C'est bien : {target['name']} ({best['confidence']:.0%})."
    else:
        if session.attempts_left <= 0:
            session.finished = True
        if best["label"] == target["id"]:
            message = f"Presque ! L'IA hésite ({best['confidence']:.0%}). Rapproche-toi et réessaie."
        else:
            message = f"Raté : l'IA voit plutôt « {best['name']} » ({best['confidence']:.0%})."

    return {
        "correct": correct,
        "time_over": False,
        "game_over": session.finished,
        "attempts": session.attempts,
        "attempts_left": session.attempts_left,
        "target_confidence": target_conf,
        "predictions": predictions[:3],
        "message": message,
    }


@app.post("/api/sessions/{session_id}/finish")
def finish(session_id: str, body: FinishRequest, uid: str = Depends(current_user)):
    """Enregistrer le résultat d'une partie dans Firebase (points, historique, badges)."""
    session = sessions.get(session_id, uid)
    if session is None:
        raise HTTPException(status_code=404, detail="Partie introuvable ou expirée")
    if session.saved:
        raise HTTPException(status_code=409, detail="Résultat déjà enregistré")
    if body.abandon or not session.finished:
        session.won = False
        session.finished = True

    score = compute_score(session.game, session.attempts, session.won, session.timed)
    result = {
        "gameId": session.game["id"],
        "gameName": session.game["name"],
        "targetId": session.target["id"],
        "targetName": session.target["name"],
        "attempts": session.attempts,
        "score": score,
        "won": session.won,
        "timed": session.timed,
        "duration": round(session.elapsed, 1),
    }
    saved = store.record_game(uid, result)
    session.saved = True
    sessions.remove(session_id)
    log.info("Partie enregistrée pour %s : %s", uid, result)

    return {
        **result,
        "total_points": saved["total_points"],
        "new_badges": [BADGES_BY_ID[b] for b in saved["new_badges"]],
    }


@app.get("/api/leaderboard")
def leaderboard(limit: int = 20):
    """Classement général (meilleurs scores)."""
    return store.leaderboard(max(1, min(limit, 100)))


@app.get("/api/me/history")
def my_history(limit: int = 50, uid: str = Depends(current_user)):
    """Historique des parties du joueur connecté."""
    return store.history(uid, max(1, min(limit, 200)))
