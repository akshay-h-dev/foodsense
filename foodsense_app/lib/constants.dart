/// App-wide constants.
/// Replace [kBaseUrl] with your deployed Flask backend URL.
class AppConstants {
  AppConstants._();

  /// Base URL of the Flask REST API.
  /// Override with:
  /// flutter run --dart-define=FOODSENSE_BASE_URL=https://<your-ngrok>.ngrok-free.app
  ///
  /// Defaults to Android emulator localhost bridge.
  static const String kBaseUrl = String.fromEnvironment(
    'FOODSENSE_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );

  /// POST /predict  — image → nutrition JSON
  static const String kPredictEndpoint = '$kBaseUrl/predict';

  /// POST /voice    — text description → nutrition JSON
  static const String kVoiceEndpoint = '$kBaseUrl/voice';

  /// Default daily calorie target (used before profile is saved)
  static const int kDefaultCalorieTarget = 2000;

  /// Firestore collection names
  static const String kUsersCollection = 'users';
  static const String kMealsCollection = 'meals';
}