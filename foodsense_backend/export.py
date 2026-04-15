"""
Export trained Keras model to TensorFlow Lite for FoodSense.

Outputs:
- model/model.tflite

Also verifies one test image through the TFLite interpreter and prints:
- predicted class name
- confidence score
"""

from __future__ import annotations

import os
from typing import List

import numpy as np
import pandas as pd
import tensorflow as tf
from PIL import Image


IMG_SIZE = (224, 224)


def _paths():
    root = os.path.dirname(os.path.abspath(__file__))
    model_dir = os.path.join(root, "model")
    split_dir = os.path.join(root, "data", "splits")
    return {
        "model_h5": os.path.join(model_dir, "model.h5"),
        "model_tflite": os.path.join(model_dir, "model.tflite"),
        "labels": os.path.join(model_dir, "labels.txt"),
        "test_csv": os.path.join(split_dir, "test.csv"),
    }


def _load_labels(path: str) -> List[str]:
    with open(path, "r", encoding="utf-8") as f:
        return [line.strip() for line in f if line.strip()]


def _load_image(path: str) -> np.ndarray:
    img = Image.open(path).convert("RGB").resize(IMG_SIZE)
    arr = np.asarray(img).astype(np.float32) / 255.0
    return np.expand_dims(arr, axis=0)


def main() -> None:
    p = _paths()
    for req in ("model_h5", "labels", "test_csv"):
        if not os.path.exists(p[req]):
            raise FileNotFoundError(f"Missing required file: {p[req]}")

    labels = _load_labels(p["labels"])

    print(f"[export] loading Keras model: {p['model_h5']}")
    model = tf.keras.models.load_model(p["model_h5"])

    print("[export] converting to TFLite with default optimizations...")
    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    tflite_model = converter.convert()

    with open(p["model_tflite"], "wb") as f:
        f.write(tflite_model)
    print(f"[export] saved: {p['model_tflite']}")

    # Verify TFLite inference on one test image.
    df_test = pd.read_csv(p["test_csv"])
    if df_test.empty:
        print("[export] test.csv is empty; skipping verification.")
        return

    img_path = str(df_test.iloc[0]["filepath"])
    x = _load_image(img_path)

    interpreter = tf.lite.Interpreter(model_path=p["model_tflite"])
    interpreter.allocate_tensors()
    in_details = interpreter.get_input_details()[0]
    out_details = interpreter.get_output_details()[0]

    interpreter.set_tensor(in_details["index"], x.astype(np.float32))
    interpreter.invoke()
    pred = interpreter.get_tensor(out_details["index"]).reshape(-1)
    idx = int(np.argmax(pred))
    conf = float(pred[idx])
    cls = labels[idx] if 0 <= idx < len(labels) else str(idx)

    print(f"[export] verification image: {img_path}")
    print(f"[export] predicted class: {cls}")
    print(f"[export] confidence: {conf:.4f}")
    print("[export] done")


if __name__ == "__main__":
    main()

