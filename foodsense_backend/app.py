from __future__ import annotations

import io
import os
import re
from typing import Any, Dict, List, Optional, Tuple

import numpy as np
from flask import Flask, jsonify, request
from flask_cors import CORS
from PIL import Image

from nutrition_db import get_nutrition

try:
    from tflite_runtime.interpreter import Interpreter  # type: ignore

    _HAS_TFLITE = True
except Exception:
    try:
        import tensorflow as tf

        Interpreter = tf.lite.Interpreter  # type: ignore
        _HAS_TFLITE = True
    except Exception:
        _HAS_TFLITE = False


app = Flask(__name__)
CORS(app)


MODEL_PATH = os.path.join("model", "model.tflite")
LABELS_PATH = os.path.join("model", "labels.txt")


_interpreter: Optional["Interpreter"] = None
_input_index: Optional[int] = None
_output_index: Optional[int] = None
_labels: List[str] = []


def _load_labels(path: str) -> List[str]:
    if not os.path.exists(path):
        print(f"[startup] labels.txt not found at {path}")
        return []
    with open(path, "r", encoding="utf-8") as f:
        labels = [line.strip() for line in f.readlines()]
    labels = [x for x in labels if x]
    return labels


def _init_tflite() -> None:
    global _interpreter, _input_index, _output_index, _labels

    _labels = _load_labels(LABELS_PATH)
    print(f"[startup] labels loaded: {len(_labels)} classes")

    if not _HAS_TFLITE:
        print("[startup] tflite_runtime not available (install tflite-runtime)")
        return

    if not os.path.exists(MODEL_PATH):
        print(f"[startup] model.tflite not found at {MODEL_PATH}")
        return

    _interpreter = Interpreter(model_path=MODEL_PATH)
    _interpreter.allocate_tensors()
    in_details = _interpreter.get_input_details()
    out_details = _interpreter.get_output_details()
    _input_index = int(in_details[0]["index"])
    _output_index = int(out_details[0]["index"])

    print(f"[startup] TFLite model loaded: {MODEL_PATH}")


def _preprocess_image(file_bytes: bytes) -> np.ndarray:
    """
    MobileNetV2 style preprocessing for this project:
    - decode image
    - resize to 224x224
    - normalize to 0..1
    - shape (1, 224, 224, 3), dtype float32
    """
    img = Image.open(io.BytesIO(file_bytes)).convert("RGB")
    img = img.resize((224, 224))
    arr = np.asarray(img).astype(np.float32) / 255.0
    arr = np.expand_dims(arr, axis=0)
    return arr


def _predict_food(img_tensor: np.ndarray):
    if _interpreter is None:
        raise RuntimeError("TFLite model is not loaded")

    _interpreter.set_tensor(_input_index, img_tensor)
    _interpreter.invoke()
    out = _interpreter.get_tensor(_output_index)

    scores = np.array(out).reshape(-1)

    idx = int(np.argmax(scores))
    conf = float(scores[idx])

    name = _labels[idx] if 0 <= idx < len(_labels) else str(idx)

    return name, idx, conf, scores   # 👈 added scores

# ---------- Whisper + ingredient parsing ----------

_whisper_model = None


def _lazy_load_whisper() -> Any:
    global _whisper_model
    if _whisper_model is not None:
        return _whisper_model
    import whisper  # type: ignore

    _whisper_model = whisper.load_model("base")
    print("[startup] Whisper model loaded: base")
    return _whisper_model


_NUM_WORDS = {
    "a": 1,
    "an": 1,
    "one": 1,
    "two": 2,
    "three": 3,
    "four": 4,
    "five": 5,
    "six": 6,
    "seven": 7,
    "eight": 8,
    "nine": 9,
    "ten": 10,
    "dozen": 12,
}

_STOPWORDS = {
    "and",
    "with",
    "of",
    "some",
    "a",
    "an",
    "the",
    "please",
    "give",
    "me",
    "i",
    "had",
    "ate",
    "for",
    "in",
    "to",
}

_UNITS = {
    "bowl",
    "bowls",
    "cup",
    "cups",
    "plate",
    "plates",
    "piece",
    "pieces",
    "glass",
    "glasses",
    "spoon",
    "spoons",
    "tbsp",
    "tsp",
}


def _parse_qty_and_item(phrase: str) -> Optional[Dict[str, Any]]:
    """
    Best-effort extraction like:
      "two rotis" -> {"item":"roti", "qty":2}
      "a bowl of dal" -> {"item":"dal", "qty":1}
    """
    p = re.sub(r"[^a-z0-9\\s]", " ", phrase.lower()).strip()
    if not p:
        return None

    tokens = [t for t in p.split() if t]
    qty: Optional[int] = None

    # Prefer explicit digits.
    for t in tokens:
        if t.isdigit():
            qty = int(t)
            break

    if qty is None:
        for t in tokens:
            if t in _NUM_WORDS:
                qty = int(_NUM_WORDS[t])
                break

    if qty is None:
        qty = 1

    # Remove numbers/stopwords/units, then keep last 1-2 tokens as food name.
    # We keep two forms:
    # - display_item: as spoken/typed (keeps plurals like "eggs", "rotis")
    # - item: normalized for lookup (simple singularization)
    filtered: List[str] = []
    for t in tokens:
        if t.isdigit() or t in _NUM_WORDS or t in _STOPWORDS or t in _UNITS:
            continue
        filtered.append(t)

    if not filtered:
        return None

    # Normalize simple plurals: "rotis" -> "roti", "eggs" -> "egg"
    def singularize(w: str) -> str:
        if w.endswith("ies") and len(w) > 3:
            return w[:-3] + "y"
        if w.endswith("s") and len(w) > 2:
            return w[:-1]
        return w

    display_item = " ".join(filtered[-2:]) if len(filtered) >= 2 else filtered[-1]
    filtered_lookup = [singularize(w) for w in filtered]
    item = " ".join(filtered_lookup[-2:]) if len(filtered_lookup) >= 2 else filtered_lookup[-1]
    return {"item": item, "display_item": display_item, "qty": qty}


def _extract_items(transcript: str) -> List[Dict[str, Any]]:
    # Split on "and" and commas to get phrases.
    parts = re.split(r"\\band\\b|,", transcript, flags=re.IGNORECASE)
    items: List[Dict[str, Any]] = []
    for part in parts:
        parsed = _parse_qty_and_item(part)
        if parsed:
            items.append(parsed)
    return items


def _scale_nutrition(n: Dict[str, Any], qty: int) -> Dict[str, Any]:
    out = dict(n)
    for k in ("calories", "protein", "carbs", "fat", "fibre"):
        v = out.get(k)
        if isinstance(v, (int, float)) and v is not None:
            out[k] = round(float(v) * qty, 2)
    return out


def _sum_totals(items: List[Dict[str, Any]]) -> Dict[str, float]:
    total = {k: 0.0 for k in ("calories", "protein", "carbs", "fat", "fibre")}
    for it in items:
        for k in total.keys():
            v = it.get(k)
            if isinstance(v, (int, float)):
                total[k] += float(v)
    # Keep totals clean for display
    return {k: round(v, 2) for k, v in total.items()}


# ---------- Routes ----------


@app.route("/predict", methods=["POST"])
def predict() -> Any:
    if "image" not in request.files:
        return jsonify({"error": "missing image"}), 400

    file = request.files["image"]
    if not file or not file.filename:
        return jsonify({"error": "missing image"}), 400

    try:
        img_bytes = file.read()
        img_tensor = _preprocess_image(img_bytes)
        food_name, _, conf, scores = _predict_food(img_tensor)
        if not _is_likely_food(food_name, conf, scores):
            return jsonify({
                "error": "not a food image",
                "confidence": conf
            }), 400
    except Exception as e:
        return jsonify({"error": f"prediction failed: {e}"}), 500

    nutrition = get_nutrition(food_name)
    if nutrition is None:
        return jsonify({"error": "nutrition not found"}), 404

    # Shape exactly as requested.
    resp = {
        "food": food_name,
        "source": nutrition.get("source"),
        "calories": nutrition.get("calories"),
        "protein": nutrition.get("protein"),
        "carbs": nutrition.get("carbs"),
        "fat": nutrition.get("fat"),
        "fibre": nutrition.get("fibre"),
        "per": "100g",
    }
    return jsonify(resp), 200


@app.route("/voice", methods=["POST"])
def voice() -> Any:
    # Supports two request formats:
    # 1) application/json: {"text": "two rotis and dal"}  (mobile STT on-device)
    # 2) multipart/form-data with "audio" file            (server-side Whisper)
    transcript = ""
    json_body = request.get_json(silent=True) or {}
    if isinstance(json_body, dict) and str(json_body.get("text", "")).strip():
        transcript = str(json_body.get("text", "")).strip()
    else:
        if "audio" not in request.files:
            return jsonify({"error": "missing text or audio"}), 400

        file = request.files["audio"]
        if not file or not file.filename:
            return jsonify({"error": "missing audio"}), 400

        # Whisper works best with a real file path. We write a temporary file next to the app.
        # This is local-only development; the file is removed afterwards.
        tmp_dir = os.path.join(os.getcwd(), ".tmp")
        os.makedirs(tmp_dir, exist_ok=True)
        tmp_path = os.path.join(
            tmp_dir,
            f"upload_{os.getpid()}_{re.sub(r'[^a-zA-Z0-9_.-]', '_', file.filename)}",
        )

        try:
            file.save(tmp_path)
            model = _lazy_load_whisper()
            result = model.transcribe(tmp_path)
            transcript = (result.get("text") or "").strip()
        except Exception as e:
            return jsonify({"error": f"transcription failed: {e}"}), 500
        finally:
            try:
                if os.path.exists(tmp_path):
                    os.remove(tmp_path)
            except Exception:
                pass

    items_raw = _extract_items(transcript)
    if not items_raw:
        return jsonify({"error": "no items parsed", "transcript": transcript}), 400

    items_out: List[Dict[str, Any]] = []
    for it in items_raw:
        item = it["item"]
        display_item = it.get("display_item") or item
        qty = int(it["qty"])

        n = get_nutrition(item)
        if n is None:
            return jsonify({"error": "nutrition not found", "food": item}), 404

        scaled = _scale_nutrition(n, qty)
        items_out.append(
            {
                "food": item,
                "display": f"{qty} {display_item}" if qty != 1 else display_item,
                "qty": qty,
                "source": scaled.get("source"),
                "calories": scaled.get("calories"),
                "protein": scaled.get("protein"),
                "carbs": scaled.get("carbs"),
                "fat": scaled.get("fat"),
                "fibre": scaled.get("fibre"),
            }
        )

    total = _sum_totals(items_out)
    return (
        jsonify(
            {
                "transcript": transcript,
                "items": items_out,
                "total": total,
            }
        ),
        200,
    )
def _is_likely_food(name: str, conf: float, scores: np.ndarray) -> bool:
    # 1. Confidence check
    if conf < 0.6:
        return False

    # 2. Top-2 gap check (very important)
    top2 = np.sort(scores)[-2:]
    gap = float(top2[-1] - top2[-2])

    if gap < 0.15:
        return False

    # 3. Optional sanity keywords (extra safety)
    FOOD_HINTS = [
        "pizza", "burger", "rice", "cake", "salad",
        "pasta", "bread", "egg", "meat", "soup"
    ]

    if not any(k in name.lower() for k in FOOD_HINTS):
        # don't reject fully, just be stricter
        if conf < 0.7:
            return False

    return True

if __name__ == "__main__":
    _init_tflite()
    print("[startup] server running on port 5000")
    app.run(host="0.0.0.0", port=5000, debug=True)

