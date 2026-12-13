/// Konfigurasi alamat backend.
///
/// - Emulator Android  : http://10.0.2.2:5000
/// - HP fisik (WiFi sama dengan laptop): ganti ke IP LAN PC, mis. http://192.168.1.10:5000
/// - Server deploy (Render/Railway): https://nama-app.onrender.com
///
/// Bisa juga dioper saat build tanpa ubah kode:
///   flutter build apk --dart-define=API_BASE_URL=http://192.168.1.10:5000
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );
}
