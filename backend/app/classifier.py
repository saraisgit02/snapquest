"""Module d'intelligence artificielle : classification d'images.

Modèle utilisé : CLIP (openai/clip-vit-base-patch32), un modèle PRÉ-ENTRAÎNÉ
par OpenAI sur 400 millions de couples (image, texte). On ne l'entraîne pas.

Principe de la classification "zero-shot" :
  1. on donne au modèle l'image ET une liste de phrases ("a photo of a rose",
     "a photo of a chair", ...) ;
  2. CLIP calcule à quel point l'image correspond à chaque phrase ;
  3. un softmax transforme ces scores en probabilités (somme = 100 %).
La phrase avec la plus forte probabilité est la classe prédite.

Avantage : un seul modèle suffit pour les 3 jeux (plantes, objets, panneaux).

Mode "mock" (variable d'environnement AI_MODE=mock) : un faux classifieur
aléatoire, utile pour tester le serveur sans télécharger le modèle (~600 Mo).
"""
import io
import logging
import os
import random
import threading

from PIL import Image

log = logging.getLogger("classifier")

MODEL_NAME = os.getenv("CLIP_MODEL", "openai/clip-vit-base-patch32")


class ClipClassifier:
    def __init__(self) -> None:
        self._model = None
        self._processor = None
        self._lock = threading.Lock()

    @property
    def ready(self) -> bool:
        return self._model is not None

    def load(self) -> None:
        """Charge le modèle une seule fois (téléchargé au premier lancement)."""
        with self._lock:
            if self._model is not None:
                return
            import torch  # import tardif : le démarrage du serveur reste rapide
            from transformers import CLIPModel, CLIPProcessor

            log.info("Chargement du modèle %s ...", MODEL_NAME)
            torch.set_grad_enabled(False)
            self._processor = CLIPProcessor.from_pretrained(MODEL_NAME)
            self._model = CLIPModel.from_pretrained(MODEL_NAME).eval()
            log.info("Modèle prêt.")

    def classify(self, image_bytes: bytes, labels: list[str]) -> list[float]:
        """Renvoie une probabilité par label (même ordre que `labels`)."""
        self.load()
        image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        inputs = self._processor(text=labels, images=image, return_tensors="pt", padding=True)
        outputs = self._model(**inputs)
        probs = outputs.logits_per_image.softmax(dim=1)[0]
        return [float(p) for p in probs]


class MockClassifier:
    """Faux modèle : donne au hasard une forte probabilité à un label."""

    ready = True

    def load(self) -> None:
        pass

    def classify(self, image_bytes: bytes, labels: list[str]) -> list[float]:
        Image.open(io.BytesIO(image_bytes)).verify()  # vérifie que c'est une image
        weights = [random.random() for _ in labels]
        weights[random.randrange(len(labels))] += len(labels)
        total = sum(weights)
        return [w / total for w in weights]


def create_classifier():
    if os.getenv("AI_MODE", "clip").lower() == "mock":
        log.warning("AI_MODE=mock : classifieur aléatoire (tests uniquement)")
        return MockClassifier()
    return ClipClassifier()


def classify_for_game(classifier, game: dict, image_bytes: bytes, top_k: int | None = 3) -> list[dict]:
    """Classe une image parmi les cibles d'un jeu (+ distracteurs).

    Renvoie les `top_k` meilleures prédictions (toutes si None), triées :
        [{"label": "rose", "name": "Rose", "confidence": 0.82}, ...]
    Pour un distracteur, label = "other".
    """
    targets = game["targets"]
    prompts = [t["prompt"] for t in targets] + game["distractors"]
    probs = classifier.classify(image_bytes, prompts)

    results = []
    for i, prob in enumerate(probs):
        if i < len(targets):
            results.append({"label": targets[i]["id"], "name": targets[i]["name"], "confidence": prob})
        else:
            # "a photo of a wall" -> "wall"
            name = game["distractors"][i - len(targets)].replace("a photo of ", "")
            name = name.removeprefix("a ").removeprefix("an ").removeprefix("the ")
            results.append({"label": "other", "name": f"Autre ({name})", "confidence": prob})

    results.sort(key=lambda r: r["confidence"], reverse=True)
    for r in results:
        r["confidence"] = round(r["confidence"], 4)
    return results[:top_k]
