"""
Preprocess Food-101 for FoodSense.

What this script does:
1) Reads the local Food-101 dataset from data/food-101/
2) Builds an 80/20 train/validation split from the official train split
3) Saves split CSVs and labels.txt with stable class-index order
4) Instantiates ImageDataGenerator pipelines (with augmentation) to validate setup

Run:
    python preprocess.py
"""

from __future__ import annotations

import os
import random
from typing import List, Tuple

import numpy as np
import pandas as pd
from sklearn.model_selection import train_test_split
from tensorflow.keras.preprocessing.image import ImageDataGenerator


SEED = 42
IMG_SIZE = (224, 224)
BATCH_SIZE = 32


def _dataset_paths() -> Tuple[str, str, str]:
    root = os.path.dirname(os.path.abspath(__file__))
    data_dir = os.path.join(root, "data", "food-101")
    images_dir = os.path.join(data_dir, "images")
    meta_dir = os.path.join(data_dir, "meta")
    return data_dir, images_dir, meta_dir


def _read_meta_list(path: str) -> List[str]:
    with open(path, "r", encoding="utf-8") as f:
        return [line.strip() for line in f if line.strip()]


def _build_dataframe(records: List[str], images_dir: str) -> pd.DataFrame:
    # records are like: "apple_pie/1005649"
    rows = []
    for rel in records:
        class_name = rel.split("/")[0]
        file_path = os.path.join(images_dir, f"{rel}.jpg")
        rows.append({"filepath": file_path, "class_name": class_name})
    return pd.DataFrame(rows)


def main() -> None:
    random.seed(SEED)
    np.random.seed(SEED)

    data_dir, images_dir, meta_dir = _dataset_paths()
    train_txt = os.path.join(meta_dir, "train.txt")
    test_txt = os.path.join(meta_dir, "test.txt")

    if not os.path.exists(train_txt) or not os.path.exists(test_txt):
        raise FileNotFoundError(
            "Food-101 meta files not found. Expected:\n"
            f"  {train_txt}\n"
            f"  {test_txt}"
        )

    print(f"[preprocess] dataset root: {data_dir}")

    train_records = _read_meta_list(train_txt)
    test_records = _read_meta_list(test_txt)
    print(f"[preprocess] official train samples: {len(train_records)}")
    print(f"[preprocess] official test samples:  {len(test_records)}")

    df_train_full = _build_dataframe(train_records, images_dir)
    df_test = _build_dataframe(test_records, images_dir)

    # Use sorted class names for deterministic class-index mapping.
    class_names = sorted(df_train_full["class_name"].unique().tolist())
    labels_path = os.path.join(root := os.path.dirname(os.path.abspath(__file__)), "model", "labels.txt")
    os.makedirs(os.path.dirname(labels_path), exist_ok=True)
    with open(labels_path, "w", encoding="utf-8") as f:
        for name in class_names:
            f.write(name + "\n")
    print(f"[preprocess] labels saved: {labels_path} ({len(class_names)} classes)")

    # 80/20 split from official train split; stratified by class.
    df_train, df_val = train_test_split(
        df_train_full,
        test_size=0.2,
        random_state=SEED,
        stratify=df_train_full["class_name"],
    )

    split_dir = os.path.join(root, "data", "splits")
    os.makedirs(split_dir, exist_ok=True)
    train_csv = os.path.join(split_dir, "train.csv")
    val_csv = os.path.join(split_dir, "val.csv")
    test_csv = os.path.join(split_dir, "test.csv")
    df_train.to_csv(train_csv, index=False)
    df_val.to_csv(val_csv, index=False)
    df_test.to_csv(test_csv, index=False)

    print(f"[preprocess] train split: {len(df_train)}")
    print(f"[preprocess] val split:   {len(df_val)}")
    print(f"[preprocess] test split:  {len(df_test)}")
    print(f"[preprocess] split files saved in: {split_dir}")

    # Build generators to verify augmentation + class-index ordering.
    train_datagen = ImageDataGenerator(
        rescale=1.0 / 255.0,
        horizontal_flip=True,
        rotation_range=15,
        zoom_range=0.10,
    )
    val_datagen = ImageDataGenerator(rescale=1.0 / 255.0)

    # Explicit classes=class_names guarantees index alignment with labels.txt
    train_gen = train_datagen.flow_from_dataframe(
        dataframe=df_train,
        x_col="filepath",
        y_col="class_name",
        target_size=IMG_SIZE,
        batch_size=BATCH_SIZE,
        class_mode="categorical",
        classes=class_names,
        shuffle=True,
        seed=SEED,
    )
    val_gen = val_datagen.flow_from_dataframe(
        dataframe=df_val,
        x_col="filepath",
        y_col="class_name",
        target_size=IMG_SIZE,
        batch_size=BATCH_SIZE,
        class_mode="categorical",
        classes=class_names,
        shuffle=False,
    )
    print(
        f"[preprocess] generators ready: train_batches={len(train_gen)}, "
        f"val_batches={len(val_gen)}"
    )
    print("[preprocess] done")


if __name__ == "__main__":
    main()

