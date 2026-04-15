"""
Train MobileNetV2 food classifier for FoodSense.

Supports:
✔ Phase 1 (head training)
✔ Phase 2 (fine-tuning)
✔ Resume from existing model (.h5 or .keras)

Artifacts:
- model/model.keras (preferred)
- model/training_history.json
"""

from __future__ import annotations

import json
import os
import random
from typing import List, Tuple

import numpy as np
import pandas as pd
import tensorflow as tf
from tensorflow.keras import Model, layers
from tensorflow.keras.applications import MobileNetV2
from tensorflow.keras.callbacks import EarlyStopping, ModelCheckpoint
from tensorflow.keras.preprocessing.image import ImageDataGenerator


SEED = 42
IMG_SIZE = (224, 224)
BATCH_SIZE = 32
EPOCHS_PHASE1 = 15
EPOCHS_PHASE2 = 15
RESUME = True


# ---------------- PATHS ---------------- #
def _paths():
    root = os.path.dirname(os.path.abspath(__file__))
    split_dir = os.path.join(root, "data", "splits")
    model_dir = os.path.join(root, "model")

    train_csv = os.path.join(split_dir, "train.csv")
    val_csv = os.path.join(split_dir, "val.csv")
    labels_txt = os.path.join(model_dir, "labels.txt")

    model_keras = os.path.join(model_dir, "model.keras")
    model_h5 = os.path.join(model_dir, "model.h5")

    return train_csv, val_csv, labels_txt, model_dir, model_keras, model_h5


def _load_labels(path: str) -> List[str]:
    with open(path, "r") as f:
        return [line.strip() for line in f if line.strip()]


# ---------------- MODEL ---------------- #
def _build_model(num_classes: int):
    base_model = MobileNetV2(
        weights="imagenet",
        include_top=False,
        input_shape=(IMG_SIZE[0], IMG_SIZE[1], 3),
    )

    base_model.trainable = False

    x = layers.GlobalAveragePooling2D()(base_model.output)
    x = layers.Dropout(0.3)(x)
    x = layers.Dense(256, activation="relu")(x)
    x = layers.Dropout(0.2)(x)
    outputs = layers.Dense(num_classes, activation="softmax")(x)

    model = Model(inputs=base_model.input, outputs=outputs)

    return model, base_model




# ---------------- MAIN ---------------- #
def main():
    random.seed(SEED)
    np.random.seed(SEED)
    tf.random.set_seed(SEED)

    train_csv, val_csv, labels_txt, model_dir, model_keras, model_h5 = _paths()
    model_path = model_h5

    if not os.path.exists(train_csv):
        raise FileNotFoundError("Run preprocess.py first")

    class_names = _load_labels(labels_txt)
    num_classes = len(class_names)

    df_train = pd.read_csv(train_csv)
    df_val = pd.read_csv(val_csv)

    print(f"[train] classes: {num_classes}")
    print(f"[train] train samples: {len(df_train)}")
    print(f"[train] val samples: {len(df_val)}")

    # ---------------- DATA ---------------- #
    train_gen = ImageDataGenerator(
        rescale=1.0 / 255,
        horizontal_flip=True,
        rotation_range=15,
        zoom_range=0.1,
    ).flow_from_dataframe(
        df_train,
        x_col="filepath",
        y_col="class_name",
        classes=class_names,
        target_size=IMG_SIZE,
        batch_size=BATCH_SIZE,
        class_mode="categorical",
    )

    val_gen = ImageDataGenerator(rescale=1.0 / 255).flow_from_dataframe(
        df_val,
        x_col="filepath",
        y_col="class_name",
        classes=class_names,
        target_size=IMG_SIZE,
        batch_size=BATCH_SIZE,
        class_mode="categorical",
    )

    # ---------------- LOAD / BUILD ---------------- #
    if RESUME and os.path.exists(model_h5):
        print("[train] rebuilding model + loading weights")

        model, base_model = _build_model(num_classes)

        model.load_weights(model_h5)   # 🔥 KEY FIX

        skip_phase1 = True
    else:
        model, base_model = _build_model(num_classes)
        skip_phase1 = False

    # ---------------- PHASE 1 ---------------- #
    if not skip_phase1:
        print("[train] phase 1: training head")

        model.compile(
            optimizer=tf.keras.optimizers.Adam(1e-3),
            loss="categorical_crossentropy",
            metrics=["accuracy", tf.keras.metrics.TopKCategoricalAccuracy(5)],
        )

        model.fit(
            train_gen,
            validation_data=val_gen,
            epochs=EPOCHS_PHASE1,
            callbacks=[
                EarlyStopping(patience=5, restore_best_weights=True),
                ModelCheckpoint(model_path, save_best_only=True),
            ],
        )

    # ---------------- PHASE 2 ---------------- #
    print("[train] phase 2: fine-tuning")

    base_model.trainable = True

    for layer in base_model.layers[:-30]:
        layer.trainable = False

    model.compile(
        optimizer=tf.keras.optimizers.Adam(1e-5),
        loss="categorical_crossentropy",
        metrics=["accuracy", tf.keras.metrics.TopKCategoricalAccuracy(5)],
    )

    model.fit(
        train_gen,
        validation_data=val_gen,
        epochs=EPOCHS_PHASE2,
        callbacks=[
            EarlyStopping(patience=5, restore_best_weights=True),
            ModelCheckpoint(model_path, save_best_only=True),
        ],
    )
    history_path = os.path.join(model_dir, "training_history.json")

    with open(history_path, "w") as f:
        json.dump(history.history, f)

    print("[train] done ✅")


if __name__ == "__main__":
    main()