"""Catalogue des jeux.

Chaque jeu possède une liste de "cibles" (ce que le joueur doit photographier).
Pour chaque cible on définit :
  - id      : identifiant technique
  - name    : nom affiché en français dans l'application
  - prompt  : description en anglais donnée au modèle CLIP
  - wiki    : titre de la page Wikipédia utilisée pour télécharger l'image de référence
  - commons : (à la place de wiki) nom d'un fichier Wikimedia Commons

Les "distracteurs" sont des classes supplémentaires (mur, personne, sol...) qui
évitent qu'une photo quelconque soit classée de force dans une des cibles.
"""

from pathlib import Path

TARGETS_DIR = Path(__file__).resolve().parent.parent / "static" / "targets"

GAMES = {
    "plants": {
        "id": "plants",
        "name": "Chasse aux plantes",
        "description": "Retrouve la plante ou la fleur demandée autour de toi et prends-la en photo.",
        "icon": "local_florist",
        "color": "#2E7D32",
        "points": 10,
        "max_attempts": 5,
        "time_limit": 90,
        "targets": [
            {"id": "rose", "name": "Rose", "prompt": "a photo of a rose flower", "wiki": "Rose"},
            {"id": "sunflower", "name": "Tournesol", "prompt": "a photo of a sunflower", "wiki": "Common_sunflower"},
            {"id": "daisy", "name": "Marguerite", "prompt": "a photo of a white daisy flower", "wiki": "Leucanthemum_vulgare"},
            {"id": "tulip", "name": "Tulipe", "prompt": "a photo of a tulip", "wiki": "Tulip"},
            {"id": "dandelion", "name": "Pissenlit", "prompt": "a photo of a dandelion, a small yellow wild flower with thin petals", "wiki": "Taraxacum"},
            {"id": "lavender", "name": "Lavande", "prompt": "a photo of lavender flowers", "wiki": "Lavandula_angustifolia"},
            {"id": "cactus", "name": "Cactus", "prompt": "a photo of a cactus", "wiki": "Cactus"},
            {"id": "aloe", "name": "Aloe vera", "prompt": "a photo of an aloe vera plant", "wiki": "Aloe_vera"},
            {"id": "orchid", "name": "Orchidée", "prompt": "a photo of an orchid flower", "wiki": "Phalaenopsis"},
            {"id": "poppy", "name": "Coquelicot", "prompt": "a photo of a red poppy flower", "wiki": "Papaver_rhoeas"},
        ],
        "distractors": [
            "a photo of a person", "a photo of a wall", "a photo of a floor",
            "a photo of grass", "a photo of a tree", "a photo of a table",
            "a photo of a computer screen", "a photo of the sky",
        ],
    },
    "objects": {
        "id": "objects",
        "name": "Chasse aux objets",
        "description": "Trouve l'objet du quotidien demandé (chaise, tasse, livre...) et photographie-le.",
        "icon": "chair",
        "color": "#1565C0",
        "points": 15,
        "max_attempts": 5,
        "time_limit": 60,
        "targets": [
            {"id": "chair", "name": "Chaise", "prompt": "a photo of a chair", "wiki": "Chair"},
            {"id": "cup", "name": "Tasse", "prompt": "a photo of a cup or a mug", "wiki": "Mug"},
            {"id": "bottle", "name": "Bouteille", "prompt": "a photo of a bottle", "wiki": "Bottle"},
            {"id": "laptop", "name": "Ordinateur portable", "prompt": "a photo of a laptop computer", "wiki": "Laptop"},
            {"id": "phone", "name": "Téléphone", "prompt": "a photo of a smartphone", "wiki": "Smartphone"},
            {"id": "book", "name": "Livre", "prompt": "a photo of a book", "wiki": "Book"},
            {"id": "keyboard", "name": "Clavier", "prompt": "a photo of a computer keyboard", "wiki": "Computer_keyboard"},
            {"id": "scissors", "name": "Ciseaux", "prompt": "a photo of scissors", "wiki": "Scissors"},
            {"id": "shoe", "name": "Chaussure", "prompt": "a photo of a shoe", "wiki": "Sneakers"},
            {"id": "backpack", "name": "Sac à dos", "prompt": "a photo of a backpack", "wiki": "Backpack"},
            {"id": "glasses", "name": "Lunettes", "prompt": "a photo of eyeglasses", "wiki": "Glasses"},
            {"id": "clock", "name": "Horloge", "prompt": "a photo of a clock", "wiki": "Clock"},
        ],
        "distractors": [
            "a photo of a person", "a photo of a wall", "a photo of a floor",
            "a photo of a ceiling", "a photo of a window", "a photo of a table",
            "a photo of a hand", "a photo of a door",
        ],
    },
    "signs": {
        "id": "signs",
        "name": "Code de la route",
        "description": "Repère le panneau de signalisation routière demandé et prends-le en photo.",
        "icon": "traffic",
        "color": "#C62828",
        "points": 20,
        "max_attempts": 5,
        "time_limit": 60,
        "targets": [
            {"id": "stop", "name": "Panneau Stop", "prompt": "a photo of a red octagonal stop sign", "wiki": "Stop_sign"},
            {"id": "yield", "name": "Cédez le passage", "prompt": "a photo of a triangular yield traffic sign", "wiki": "Yield_sign"},
            {"id": "no_entry", "name": "Sens interdit", "prompt": "a photo of a round red traffic sign with a horizontal white bar", "commons": "France_road_sign_B1.svg"},
            {"id": "speed_limit", "name": "Limitation de vitesse", "prompt": "a photo of a round red speed limit traffic sign with a number", "commons": "France_road_sign_B14_(50).svg"},
            {"id": "pedestrian", "name": "Passage piétons", "prompt": "a photo of a blue pedestrian crossing traffic sign", "commons": "France_road_sign_C20a.svg"},
            {"id": "traffic_light", "name": "Feu tricolore", "prompt": "a photo of a traffic light", "wiki": "Traffic_light"},
            {"id": "roundabout", "name": "Rond-point", "prompt": "a photo of a triangular roundabout warning traffic sign with circular arrows", "commons": "France_road_sign_AB25.svg"},
            {"id": "no_parking", "name": "Stationnement interdit", "prompt": "a photo of a European no parking road sign, blue circle with red border and a red slash", "commons": "France_road_sign_B6a1.svg"},
        ],
        "distractors": [
            "a photo of a person", "a photo of a car", "a photo of a road",
            "a photo of a building", "a photo of a tree", "a photo of the sky",
            "a photo of a wall",
        ],
    },
}


def public_game(game: dict) -> dict:
    """Version d'un jeu renvoyée à l'application (sans les prompts internes)."""
    return {
        "id": game["id"],
        "name": game["name"],
        "description": game["description"],
        "icon": game["icon"],
        "color": game["color"],
        "points": game["points"],
        "max_attempts": game["max_attempts"],
        "time_limit": game["time_limit"],
        "targets": [public_target(t) for t in game["targets"]],
    }


def target_image_url(target_id: str) -> str | None:
    """Cherche l'image de référence (jpg ou png) dans static/targets."""
    for ext in ("jpg", "png"):
        if (TARGETS_DIR / f"{target_id}.{ext}").exists():
            return f"/static/targets/{target_id}.{ext}"
    return None


def public_target(target: dict) -> dict:
    return {
        "id": target["id"],
        "name": target["name"],
        "image_url": target_image_url(target["id"]),
    }
