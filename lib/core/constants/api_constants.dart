class ApiConstants {
  ApiConstants._();

  // For Android emulator use 10.0.2.2
  // For physical device use your computer's local IP
  // For web/Windows use localhost
  static const String baseUrl = 'http://10.0.2.2:8000/api';

  static String get storageBaseUrl =>
      baseUrl.replaceAll(RegExp(r'/api$'), '/storage');

  static String? resolveImageUrl(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    final clean = path.startsWith('/') ? path.substring(1) : path;
    return '$storageBaseUrl/$clean';
  }

  // Timeout
  static const Duration timeout = Duration(seconds: 30);
}
