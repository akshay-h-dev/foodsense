# FoodSense — AI-powered Nutrition Tracking (Flutter + Flask + Local AI)

FoodSense is a local-first nutrition tracking app that:
- **Scans food images** and predicts the food category using a **TFLite MobileNetV2** model (Food-101).
- **Understands voice/text meal descriptions** and estimates nutrition totals.
- Looks up nutrition from **Indian Nutrition DB first (Anuvaad Excel)**, then falls back to **USDA FoodData Central**.
- Logs meals and user profile to **Firebase Firestore**.
- Runs the Flask API locally at `http://localhost:5000` (Flutter connects directly or via **ngrok** during development).

---

## Tech Stack

### Mobile (`foodsense_app/`)
- Flutter (Dart)
- Firebase Auth (Google Sign-In)
- Cloud Firestore (profile + meals + points)
- `http` (connects to Flask)
- `image_picker` (camera/gallery)
- `speech_to_text` (on-device STT)
- `flutter_tts` (read results)
- Local notifications: `flutter_local_notifications` + `timezone`

### Backend (`foodsense_backend/`)
- Python 3.10+
- Flask (REST API) + CORS
- TFLite inference (`tflite_runtime` if available, else `tensorflow.lite.Interpreter`)
- Whisper (offline, optional audio mode)
- Nutrition sources:
  - **Anuvaad Indian Nutrition Database** (local Excel)
  - **USDA FoodData Central** API fallback

### ML training (offline scripts)
- TensorFlow 2.x
- MobileNetV2 transfer learning → exports `model.tflite` + `labels.txt`

---

## Repository Structure

```
foodsense/
├── foodsense_app/                     # Flutter mobile app
│   ├── lib/
│   │   ├── main.dart                  # Firebase + prefs + notifications init
│   │   ├── app.dart                   # App routing + animated splash/auth gate
│   │   ├── constants.dart             # Backend base URL + endpoints
│   │   ├── navigation.dart            # Route helpers
│   │   ├── models/
│   │   │   └── nutrition_result.dart  # API/Firestore model (+ per: 100g/200g)
│   │   ├── services/
│   │   │   ├── api_service.dart       # POST /predict + POST /voice
│   │   │   ├── firestore_service.dart # meals/profile/points
│   │   │   ├── auth_service.dart      # Google sign-in
│   │   │   ├── prefs_service.dart     # local settings/reminders
│   │   │   └── notification_service.dart
│   │   └── screens/                   # Dashboard, Scan, Voice, Profile, etc.
│   └── pubspec.yaml
│
└── foodsense_backend/                 # Local Flask + AI + nutrition DB
    ├── app.py                         # Flask API (/predict, /voice)
    ├── nutrition_db.py                # Indian DB -> USDA fallback
    ├── requirements.txt               # backend runtime deps
    ├── requirements_ml.txt            # ML training/eval deps
    ├── test_api.py                    # quick API test runner
    ├── model/
    │   ├── model.tflite               # (place exported TFLite here)
    │   └── labels.txt                 # 101 food labels (index = output neuron)
    └── data/
        └── Anuvaad_INDB_2024.11.xlsx  # Indian nutrition database
```

---

## Architecture (Data Flow)

### Image scan flow
1. Flutter camera/gallery → `ApiService.predictFromImage()`
2. Flask `POST /predict`:
   - preprocess image → TFLite inference → top class label
   - `get_nutrition()` → Indian DB first → USDA fallback
3. Flutter shows nutrition result → user taps **Add to Log**
4. Meal saved to Firestore: `users/{uid}/meals/{id}`

### Voice/text meal flow
1. Flutter STT converts speech → text
2. Flutter → Flask `POST /voice` `{ "text": "two eggs and dal" }`
3. Flask parses items + quantities → nutrition per ingredient → totals
4. Flutter displays quantity in name (e.g. **“2 eggs”**) + totals → log to Firestore

---

## Backend API

### `POST /predict`
- **Input**: `multipart/form-data`
  - field: `image` (jpg/png)
- **Output (200)**:
```json
{
  "food": "biryani",
  "source": "indian_db",
  "calories": 185,
  "protein": 4.5,
  "carbs": 28,
  "fat": 6.2,
  "fibre": 1.1,
  "per": "100g"
}
```
- **Errors**:
  - `400`: missing image / not a food image
  - `404`: nutrition not found
  - `500`: prediction failure

### `POST /voice`
- **Input** (Flutter default):
  - `application/json`: `{ "text": "two rotis and a bowl of dal" }`
- **Alternative**:
  - `multipart/form-data` with `audio` (server-side Whisper)
- **Output (200)**:
```json
{
  "transcript": "two eggs and dal",
  "items": [
    { "food": "egg", "display": "2 eggs", "qty": 2, "calories": 210, "protein": 12, "carbs": 2, "fat": 14, "fibre": 0 },
    { "food": "dal", "display": "dal", "qty": 1, "calories": 95, "protein": 6, "carbs": 14, "fat": 2, "fibre": 4 }
  ],
  "total": { "calories": 305, "protein": 18, "carbs": 16, "fat": 16, "fibre": 4 }
}
```

---

## Setup — Backend (Flask)

### 1) Install dependencies
```bash
cd foodsense_backend
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

### 2) Place required files
- `foodsense_backend/data/Anuvaad_INDB_2024.11.xlsx`
- `foodsense_backend/model/model.tflite`
- `foodsense_backend/model/labels.txt` (101 lines, index-aligned to model output)

### 3) Run backend
```bash
python app.py
# http://localhost:5000
```

### Optional: USDA API key
Set either env var:
```bash
export USDA_API_KEY="your_key"
# or
export FDC_API_KEY="your_key"
```

### Test endpoints
```bash
python test_api.py
```

---

## Setup — Mobile (Flutter)

### 1) Install dependencies
```bash
cd foodsense_app
flutter pub get
```

### 2) Connect Flutter to backend
Default for Android emulator:
- `http://10.0.2.2:5000`

Override with ngrok or LAN IP:
```bash
flutter run --dart-define=FOODSENSE_BASE_URL=https://xxxx.ngrok-free.app
```

### 3) Local notifications
Meal reminder times are configured in **Profile → Meal Reminders**.

---

## Using ngrok (real phone testing)

```bash
# in one terminal
cd foodsense_backend
python app.py

# in another terminal
ngrok http 5000
```

Copy the HTTPS URL and run Flutter with:
```bash
flutter run --dart-define=FOODSENSE_BASE_URL=https://xxxx.ngrok-free.app
```

---

## ML Training (Food-101 → TFLite)

### 1) Install ML dependencies
```bash
cd foodsense_backend
pip install -r requirements_ml.txt
```

### 2) Download Food-101 (Kaggle) and place at:
```
foodsense_backend/data/food-101/
  images/
  meta/train.txt
  meta/test.txt
```

### 3) Run full pipeline
```bash
cd foodsense_backend
./bash_script.sh
```

Outputs:
- `foodsense_backend/model/model.h5`
- `foodsense_backend/model/model.tflite`
- `foodsense_backend/model/labels.txt`
- `foodsense_backend/model/confusion_matrix.png`
- `foodsense_backend/model/training_curves.png`

---

## Notes / Known Limitations
- Nutrition values are approximate (DB values are typically per-100g; serving size varies in real life).
- Voice parsing is best-effort (simple quantity extraction).
- Native OS splash screens are static; the app shows an **animated splash screen** immediately after launch for animation.

---

## License
Add your preferred license (MIT/Apache-2.0/etc.) before publishing.

---

## Credits
- Food-101 dataset
- MobileNetV2 (ImageNet pretraining)
- USDA FoodData Central
- Anuvaad Indian Nutrition Database (Excel)

