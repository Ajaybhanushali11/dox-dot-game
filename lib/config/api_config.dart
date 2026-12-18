import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Centralized configuration class that reads environment variables from the `.env` file.
class ApiConfig {
  /// The server IP address. Defaults to '127.0.0.1' if not set in `.env`.
  static String get serverIp {
    final value =
        dotenv.isInitialized ? dotenv.env['SERVER_IP']?.trim() : null;
    return (value != null && value.isNotEmpty) ? value : '127.0.0.1';
  }

  /// The server port. Defaults to '3000' if not set in `.env`.
  static String get serverPort {
    final value =
        dotenv.isInitialized ? dotenv.env['SERVER_PORT']?.trim() : null;
    return (value != null && value.isNotEmpty) ? value : '3000';
  }

  /// The full API base URL (e.g., http://127.0.0.1:3000).
  static String get baseUrl => 'http://$serverIp:$serverPort';

  /// The full Socket.IO server URL (e.g., http://127.0.0.1:3000).
  static String get socketUrl => 'http://$serverIp:$serverPort';
}
