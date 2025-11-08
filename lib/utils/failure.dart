class Failure implements Exception {
  final String message;
  final int? statusCode;
  Failure(this.message, {this.statusCode});

  @override
  String toString() => message;

  static Failure fromHttp(int code, String body) {
    final msg = _friendly(code, body);
    return Failure(msg, statusCode: code);
  }

  static String _friendly(int code, String body) {
    if (code >= 500) return 'Server error ($code). Please try again.';
    if (code == 404) return 'Not found (404).';
    if (code == 400) return 'Bad request (400).';
    return 'Request failed ($code). $body';
  }
}
