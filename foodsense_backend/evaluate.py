"""
Evaluate trained FoodSense model.

Outputs:
- top-1 / top-5 accuracy on test set
- confusion_matrix.png (focused on 10 most-confused class pairs)
- training_curves.png (accuracy + loss from training_history.json)
"""

from __future__ import annotations

import json
import os
from typing import Dict, List, Tuple

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import seaborn as sns
import tensorflow as tf
from sklearn.metrics import confusion_matrix, top_k_accuracy_score
from tensorflow.keras.preprocessing.image import ImageDataGenerator


IMG_SIZE = (224, 224)
BATCH_SIZE = 32


def _paths() -> Dict[str, str]:
    root = os.path.dirname(os.path.abspath(__file__))
    model_dir = os.path.join(root, "model")
    split_dir = os.path.join(root, "data", "splits")
    return {
        "root": root,
        "model_h5": os.path.join(model_dir, "model.h5"),
        "labels": os.path.join(model_dir, "labels.txt"),
        "history": os.path.join(model_dir, "training_history.json"),
        "test_csv": os.path.join(split_dir, "test.csv"),
        "cm_png": os.path.join(model_dir, "confusion_matrix.png"),
        "curves_png": os.path.join(model_dir, "training_curves.png"),
    }


def _load_labels(path: str) -> List[str]:
    with open(path, "r", encoding="utf-8") as f:
        return [line.strip() for line in f if line.strip()]


def _plot_training_curves(history_path: str, out_path: str) -> None:
    if not os.path.exists(history_path):
        print(f"[evaluate] history file not found at {history_path}; skipping training curves.")
        return

    with open(history_path, "r", encoding="utf-8") as f:
        hist = json.load(f)

    epochs = np.arange(1, len(hist.get("accuracy", [])) + 1)
    if len(epochs) == 0:
        print("[evaluate] empty training history; skipping curves.")
        return

    plt.figure(figsize=(12, 5))
    plt.subplot(1, 2, 1)
    plt.plot(epochs, hist.get("accuracy", []), label="train_acc")
    plt.plot(epochs, hist.get("val_accuracy", []), label="val_acc")
    plt.xlabel("Epoch")
    plt.ylabel("Accuracy")
    plt.title("Training/Validation Accuracy")
    plt.legend()

    plt.subplot(1, 2, 2)
    plt.plot(epochs, hist.get("loss", []), label="train_loss")
    plt.plot(epochs, hist.get("val_loss", []), label="val_loss")
    plt.xlabel("Epoch")
    plt.ylabel("Loss")
    plt.title("Training/Validation Loss")
    plt.legend()

    plt.tight_layout()
    plt.savefig(out_path, dpi=150)
    plt.close()
    print(f"[evaluate] saved training curves: {out_path}")


def _top_confused_pairs(cm: np.ndarray, top_n: int = 10) -> List[Tuple[int, int, int]]:
    # Return (true_idx, pred_idx, count) for top off-diagonal confusions.
    pairs: List[Tuple[int, int, int]] = []
    for i in range(cm.shape[0]):
        for j in range(cm.shape[1]):
            if i == j:
                continue
            c = int(cm[i, j])
            if c > 0:
                pairs.append((i, j, c))
    pairs.sort(key=lambda x: x[2], reverse=True)
    return pairs[:top_n]


def _plot_confusion_focus(
    cm: np.ndarray,
    labels: List[str],
    pairs: List[Tuple[int, int, int]],
    out_path: str,
) -> None:
    if not pairs:
        print("[evaluate] no confusion pairs found; skipping confusion plot.")
        return

    idx_set = sorted(set([i for i, _, _ in pairs] + [j for _, j, _ in pairs]))
    sub_cm = cm[np.ix_(idx_set, idx_set)]
    sub_labels = [labels[i] for i in idx_set]

    plt.figure(figsize=(12, 10))
    sns.heatmap(
        sub_cm,
        cmap="Blues",
        xticklabels=sub_labels,
        yticklabels=sub_labels,
        annot=False,
    )
    plt.title("Confusion Matrix Focus (Top 10 Most Confused Pairs)")
    plt.xlabel("Predicted")
    plt.ylabel("True")
    plt.xticks(rotation=45, ha="right")
    plt.yticks(rotation=0)
    plt.tight_layout()
    plt.savefig(out_path, dpi=160)
    plt.close()
    print(f"[evaluate] saved confusion matrix focus: {out_path}")


def main() -> None:
    p = _paths()
    for req in ("model_h5", "labels", "test_csv"):
        if not os.path.exists(p[req]):
            raise FileNotFoundError(f"Missing required file: {p[req]}")

    labels = _load_labels(p["labels"])
    num_classes = len(labels)
    print(f"[evaluate] classes: {num_classes}")

    df_test = pd.read_csv(p["test_csv"])
    print(f"[evaluate] test samples: {len(df_test)}")

    test_datagen = ImageDataGenerator(rescale=1.0 / 255.0)
    test_gen = test_datagen.flow_from_dataframe(
        dataframe=df_test,
        x_col="filepath",
        y_col="class_name",
        classes=labels,  # preserve exact index order as labels.txt
        target_size=IMG_SIZE,
        batch_size=BATCH_SIZE,
        class_mode="categorical",
        shuffle=False,
    )

    model = tf.keras.models.load_model(p["model_h5"])
    print(f"[evaluate] loaded model: {p['model_h5']}")

    probs = model.predict(test_gen, verbose=1)
    y_true = test_gen.classes
    y_pred = np.argmax(probs, axis=1)

    top1 = np.mean(y_pred == y_true)
    top5 = top_k_accuracy_score(y_true, probs, k=5, labels=np.arange(num_classes))
    print(f"[evaluate] top-1 accuracy: {top1:.4f}")
    print(f"[evaluate] top-5 accuracy: {top5:.4f}")

    cm = confusion_matrix(y_true, y_pred, labels=np.arange(num_classes))
    pairs = _top_confused_pairs(cm, top_n=10)
    print("[evaluate] top 10 confused pairs:")
    for i, j, c in pairs:
        print(f"  true={labels[i]} -> pred={labels[j]} : {c}")

    _plot_confusion_focus(cm, labels, pairs, p["cm_png"])
    _plot_training_curves(p["history"], p["curves_png"])
    print("[evaluate] done")


if __name__ == "__main__":
    main()

