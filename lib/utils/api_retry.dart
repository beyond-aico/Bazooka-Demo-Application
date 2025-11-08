// utils/api_retry.dart
Future<T> retryApiCall<T>(Future<T> Function() fn, {int retries = 3}) async {
  for (int i = 0; i < retries; i++) {
    try {
      return await fn();
    } catch (e) {
      if (i == retries - 1) rethrow;
      await Future.delayed(Duration(seconds: 1 * (i + 1)));
    }
  }
  throw Exception('Max retries exceeded');
}