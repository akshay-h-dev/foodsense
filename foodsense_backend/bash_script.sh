#!/usr/bin/env bash
set -euo pipefail

echo "==============================="
echo " FoodSense ML Pipeline (Local)"
echo "==============================="

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "[1/4] Preprocess dataset..."
python preprocess.py

echo "[2/4] Train model..."
python train.py

echo "[3/4] Evaluate model..."
python evaluate.py

echo "[4/4] Export TFLite..."
python export.py

echo "--------------------------------"
echo "Pipeline complete."
echo "Artifacts:"
echo " - model/model.h5"
echo " - model/model.tflite"
echo " - model/labels.txt"
echo " - model/confusion_matrix.png"
echo " - model/training_curves.png"
echo "--------------------------------"

