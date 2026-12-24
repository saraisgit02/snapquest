"""Vérification de l'identité du joueur.

L'application envoie dans chaque requête l'en-tête :
    Authorization: Bearer <ID token Firebase>
Le serveur vérifie ce jeton avec le SDK Firebase Admin : on est sûr que la
requête vient bien d'un utilisateur connecté, et on récupère son uid.

En mode test (pas de clé Firebase), un jeton de la forme "dev-<nom>" est
accepté : par exemple "dev-alice" donne l'uid "alice".
"""
from fastapi import Header, HTTPException

from .store import firebase_enabled


def current_user(authorization: str = Header(default="")) -> str:
    """Dépendance FastAPI : renvoie l'uid de l'utilisateur connecté."""
    if not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Jeton d'authentification manquant")
    token = authorization.removeprefix("Bearer ").strip()

    if not firebase_enabled():
        if token.startswith("dev-") and len(token) > 4:
            return token[4:]
        raise HTTPException(status_code=401, detail="Mode test : utilisez un jeton 'dev-<nom>'")

    from firebase_admin import auth

    try:
        decoded = auth.verify_id_token(token, clock_skew_seconds=10)
    except Exception:
        raise HTTPException(status_code=401, detail="Jeton invalide ou expiré")
    return decoded["uid"]
