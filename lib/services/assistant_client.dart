import 'dart:convert';
import 'package:http/http.dart' as http;

class AssistantClient {
  AssistantClient(this.baseUrl, {this.defaultUserId = 'dev-user'});
  final String baseUrl; // e.g. http://10.0.2.2:8088 or your functions URL
  final String defaultUserId;

  Future<Map<String, dynamic>> drive(String message, {String? userId}) async {
    final uri = Uri.parse('$baseUrl/assistant/drive');
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'message': message,
        'user': {'id': userId ?? defaultUserId}
      }),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return json.decode(res.body) as Map<String, dynamic>;
    }
    throw Exception('Assistant error ${res.statusCode}: ${res.body}');
  }
}
