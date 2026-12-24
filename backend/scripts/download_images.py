"""Télécharge une image de référence pour chaque cible depuis Wikipédia.

Usage (depuis le dossier backend) :
    python scripts/download_images.py

Les images sont enregistrées dans static/targets/<id>.jpg (ou .png) et servies par le
serveur à l'adresse /static/targets/<id>.jpg. Elles sont affichées dans
l'application pour montrer au joueur ce qu'il doit chercher.
"""
import json
import sys
import urllib.request
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(BASE_DIR))

from app.games import GAMES  # noqa: E402

OUT_DIR = BASE_DIR / "static" / "targets"
HEADERS = {"User-Agent": "SEM-Flutter-Student-Project/1.0 (educational use)"}


def fetch(url: str) -> bytes:
    request = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(request, timeout=20) as response:
        return response.read()


def image_url_for(target: dict) -> str:
    if "commons" in target:  # fichier précis de Wikimedia Commons (rendu PNG 330px)
        return f"https://commons.wikimedia.org/wiki/Special:FilePath/{target['commons']}?width=330"
    summary = json.loads(fetch(
        f"https://en.wikipedia.org/api/rest_v1/page/summary/{target['wiki']}"
    ))
    return summary["thumbnail"]["source"]


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for game in GAMES.values():
        for target in game["targets"]:
            if list(OUT_DIR.glob(f"{target['id']}.*")):
                print(f"[ok]   {target['id']} existe déjà")
                continue
            try:
                data = fetch(image_url_for(target))
                ext = "png" if data[:4] == b"\x89PNG" else "jpg"
                (OUT_DIR / f"{target['id']}.{ext}").write_bytes(data)
                print(f"[new]  {target['id']}.{ext}")
            except Exception as exc:  # pas d'image : l'appli affichera une icône
                print(f"[fail] {target['id']}: {exc}")


if __name__ == "__main__":
    main()
