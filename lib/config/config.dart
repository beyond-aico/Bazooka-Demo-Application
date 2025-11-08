/// Single source of truth for environment config.
/// Flip [useEmulator] to run against deployed Functions.
class AppConfig {
  static const bool useEmulator = true;

  // Your Firebase project id (must match emulator/deploy)
  static const String projectId = 'dummyapp-b2704';

  // Region of your HTTPS function
  static const String region = 'us-central1';

  // Local Functions emulator port
  static const int functionsPort = 5001;

  // Clear cart after successful order placement?
  static const bool clearCartAfterOrder = true;

  // Base URL for all REST calls.
  static String baseUrl({bool isAndroid = false, bool isWeb = false}) {
    if (!useEmulator) {
      // When deployed, uncomment and ensure your function is named "api"
      return 'https://$region-$projectId.cloudfunctions.net/api';
    }
    final host = isWeb
        ? 'localhost'
        : (isAndroid ? '172.20.10.4' : 'localhost'); //172.20.10.4 //192.168.1.5
    return 'http://$host:$functionsPort/$projectId/$region/api';
  }
}
